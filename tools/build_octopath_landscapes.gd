extends SceneTree
## Convert lossless packed UE heightmaps and painted layer weights to native Godot geometry.

const TERRAIN_SHADER = preload("res://assets/shaders/imported_landscape.gdshader")
var images: Dictionary[String, Image] = {}
var materials: Dictionary = {}


func _initialize() -> void:
	call_deferred("build")


func _image(path: String) -> Image:
	if not images.has(path):
		var image := Image.new()
		var error := image.load(ProjectSettings.globalize_path(path))
		if error != OK:
			push_error("Cannot read source height/weight PNG: " + path)
			return null
		images[path] = image
	return images[path]


func _height_pixel(quad: int, spec: Dictionary) -> int:
	# UE duplicates the shared row/column at subsection boundaries.
	return quad + mini(quad / int(spec.subsection_quads), int(spec.subsections) - 1)


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		push_error("Supply an environment-plan.json under art_source/proposals")
		quit(1)
		return
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var loader := preload("res://scripts/octopath_map.gd").new()
	loader.data = JSON.parse_string(FileAccess.get_file_as_string(plan.manifest))
	var terrain := Node3D.new()
	terrain.name = "Landscape"
	root.add_child(terrain)
	for spec: Dictionary in plan.terrain:
		var transform: Transform3D = loader.component_transform(int(spec.node))
		var component := _component(spec, transform)
		if component.is_empty():
			quit(1)
			return
		var visual := MeshInstance3D.new()
		visual.name = "Component%d" % spec.node
		visual.mesh = component.mesh
		terrain.add_child(visual)
		visual.owner = terrain
		var body := StaticBody3D.new()
		body.name = "Collision%d" % spec.node
		var spacing := transform.basis.x.length() * 0.01
		if not is_equal_approx(spacing, transform.basis.z.length() * 0.01):
			push_error("Landscape requires equal X/Z grid spacing")
			quit(1)
			return
		body.transform = Transform3D(transform.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * spacing),
			transform * Vector3(float(spec.quads) * 0.005, 0, float(spec.quads) * 0.005))
		terrain.add_child(body)
		body.owner = terrain
		var shape := CollisionShape3D.new()
		var heightmap := HeightMapShape3D.new()
		heightmap.map_width = int(spec.quads) + 1
		heightmap.map_depth = heightmap.map_width
		heightmap.map_data = component.heights
		shape.shape = heightmap
		body.add_child(shape)
		shape.owner = terrain
	var packed := PackedScene.new()
	if packed.pack(terrain) != OK:
		quit(1)
		return
	var output := args[0].get_base_dir().path_join("landscape.scn")
	var error := ResourceSaver.save(packed, output, ResourceSaver.FLAG_COMPRESS)
	print("LANDSCAPE_BUILT components=", plan.terrain.size(), " path=", output, " error=", error)
	loader.free()
	quit(0 if error == OK else 1)


func _component(spec: Dictionary, transform: Transform3D) -> Dictionary:
	var image := _image(spec.heightmap)
	if image == null:
		return {}
	var quads := int(spec.quads)
	var width := quads + 1
	var bias := Vector2i(roundi(float(spec.height_bias.Z) * image.get_width()),
		roundi(float(spec.height_bias.W) * image.get_height()))
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	vertices.resize(width * width)
	colors.resize(width * width)
	heights.resize(width * width)
	var minimum := INF
	var maximum := -INF
	for z in width:
		for x in width:
			var pixel := Vector2i(_height_pixel(x, spec), _height_pixel(z, spec))
			var encoded := image.get_pixelv(bias + pixel)
			var height := float(roundi(encoded.r * 255.0) * 256 + roundi(encoded.g * 255.0) - 32768) / 128.0
			minimum = minf(minimum, height)
			maximum = maxf(maximum, height)
			vertices[z * width + x] = transform * (Vector3(x, height, z) * 0.01)
			heights[z * width + x] = height * transform.basis.y.length() / transform.basis.x.length()
			var weights := Color(0, 0, 0, 0)
			for layer: Dictionary in spec.layers:
				var weightmap := _image(spec.weightmaps[int(layer.texture)])
				if weightmap == null:
					return {}
				var weight_pixel := pixel + Vector2i(
					floori(float(spec.weight_bias.Z) * weightmap.get_width()),
					floori(float(spec.weight_bias.W) * weightmap.get_height()))
				weights[int(layer.role)] = weightmap.get_pixelv(weight_pixel)[int(layer.channel)]
			weights.r = maxf(0.0, 1.0 - weights.g - weights.b - weights.a)
			colors[z * width + x] = weights
	if absf(minimum - float(spec.bounds.Min.Z)) > 0.02 or absf(maximum - float(spec.bounds.Max.Z)) > 0.02:
		push_error("Heightmap differs from source bounds at component %d: %s / %s" % [spec.node, minimum, maximum])
		return {}
	var indices := PackedInt32Array()
	for z in quads:
		for x in quads:
			var a := z * width + x
			indices.append_array(PackedInt32Array([a, a + 1, a + width, a + 1, a + width + 1, a + width]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := SurfaceTool.new()
	surface.create_from(mesh, 0)
	surface.generate_normals()
	surface.index()
	mesh = surface.commit()
	var key: String = JSON.stringify(spec.textures)
	if not materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = TERRAIN_SHADER
		var roles := ["grass_texture", "road_texture", "cliff_texture", "ground_texture"]
		for slot in roles.size():
			material.set_shader_parameter(roles[slot], load(spec.textures[slot]))
		materials[key] = material
	mesh.surface_set_material(0, materials[key])
	var imported := ImporterMesh.new()
	imported.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0), [], {}, materials[key])
	imported.generate_lods(60.0, 0.0, [])
	return {"mesh": imported.get_mesh(), "heights": heights}
