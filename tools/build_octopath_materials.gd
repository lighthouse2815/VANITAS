extends SceneTree
## Build material adaptations and scene wrappers in a review proposal.
## godot --headless --path . --script tools/build_octopath_materials.gd -- res://art_source/proposals/octopath-materials-v1/plan.json

var output: String
var material_paths: Dictionary = {}
var material_kinds: Dictionary = {}


func _initialize() -> void:
	call_deferred("build")


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		push_error("Provide a proposal plan.json path under res://art_source/proposals/")
		quit(1)
		return
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	output = args[0].get_base_dir()
	# Native ImageTexture resources load from ignored proposal directories and
	# remain ordinary export dependencies, independent of editor import caches.
	for entry: Dictionary in plan.get("normal_imports", []):
		var imported := load(entry.imported) as Texture2D
		if imported == null:
			quit(1)
			return
		var image := imported.get_image()
		if image == null or image.is_empty():
			push_error("Cannot decode imported normal: " + str(entry.imported))
			quit(1)
			return
		var texture := ImageTexture.create_from_image(image)
		if ResourceSaver.save(texture, entry.texture, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Cannot save native normal texture: " + str(entry.texture))
			quit(1)
			return
	DirAccess.make_dir_recursive_absolute(output.path_join("materials"))
	DirAccess.make_dir_recursive_absolute(output.path_join("shaders"))
	for filename in ["ground.gdshader", "foliage.gdshader", "mesh_fx.gdshader"]:
		var code := FileAccess.get_file_as_string("res://tools/octopath_material_templates/" + filename)
		var file := FileAccess.open(output.path_join("shaders/" + filename), FileAccess.WRITE)
		file.store_string(code)
		file.close()
	for key: String in plan.materials:
		var material := make_material(plan.materials[key])
		if material == null:
			quit(1)
			return
		material.resource_name = key
		var path := output.path_join("materials/" + key.validate_filename() + ".tres")
		if ResourceSaver.save(material, path) != OK:
			push_error("Cannot save material: " + path)
			quit(1)
			return
		material_paths[key] = path
		material_kinds[key] = str(plan.materials[key].kind)
	var built: Array[Dictionary] = []
	for model: Dictionary in plan.models:
		var packed := load(model.model) as PackedScene
		if packed == null:
			quit(1)
			return
		var instance := packed.instantiate()
		var mapped: Array[Dictionary] = []
		for binding: Dictionary in model.bindings:
			var mesh := find_mesh(instance, binding)
			if mesh == null:
				push_error("Ambiguous mesh/surface mapping: " + model.source)
				instance.free()
				quit(1)
				return
			var existing := mesh.mesh.surface_get_material(int(binding.surface))
			var is_normal_upgrade: bool = plan.materials[binding.material].kind == "normal"
			var allowed_existing := false
			if is_normal_upgrade and existing is StandardMaterial3D:
				var spec: Dictionary = plan.materials[binding.material]
				allowed_existing = existing.resource_name == binding.get("imported_material", binding.source_material) and existing.albedo_texture != null and existing.albedo_texture.resource_path == spec.albedo and not existing.normal_enabled
			if mesh.material_override != null or mesh.get_surface_override_material(int(binding.surface)) != null or (is_normal_upgrade and not allowed_existing) or (not is_normal_upgrade and existing != null and existing.resource_name not in ["", "DefaultMaterial"]):
				push_error("Refusing to overwrite an existing source material: " + model.source)
				instance.free()
				quit(1)
				return
			var relative := str(instance.get_path_to(mesh))
			mapped.append({"path": "Model" if relative == "." else "Model/" + relative, "name": str(mesh.name), "index": mesh.get_index(), "surface": int(binding.surface), "expected_surfaces": int(binding.expected_surfaces), "material": binding.material})
		var path := output.path_join("models/" + str(model.source).get_basename() + ".tscn")
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		write_wrapper(path, model.model, mapped)
		instance.free()
		var adapted := load(path) as PackedScene
		if adapted == null:
			quit(1)
			return
		var reloaded := adapted.instantiate()
		for binding in mapped:
			var mesh := reloaded.get_node_or_null(NodePath(binding.path)) as MeshInstance3D
			if mesh == null or mesh.get_surface_override_material(binding.surface) == null or mesh.get_surface_override_material(binding.surface).resource_path != material_paths[binding.material]:
				push_error("Material override did not survive scene reload: " + path)
				reloaded.free()
				quit(1)
				return
			if str(plan.materials[binding.material].kind) == "normal":
				var material := mesh.get_surface_override_material(binding.surface) as StandardMaterial3D
				var spec: Dictionary = plan.materials[binding.material]
				if material == null or not material.normal_enabled or material.normal_texture == null or material.normal_texture.resource_path != spec.normal or not is_equal_approx(material.normal_scale, float(spec.normal_scale)):
					push_error("Normal parameters did not survive scene reload: " + path)
					reloaded.free()
					quit(1)
					return
		reloaded.free()
		built.append({"source": model.source, "scene": path, "bindings": mapped, "unresolved": model.unresolved})
	var gallery_models: Array[Dictionary] = []
	for index in range(mini(built.size(), int(plan.get("gallery_limit", built.size())))):
		gallery_models.append(built[index])
	if not build_gallery(gallery_models, "gallery.tscn", 7):
		quit(1)
		return
	var examples: Array[Dictionary] = []
	for filename in plan.get("examples", ["EnvObjMD_Fountain_A.gltf", "EnvObjMD_Pail_A_Barrel.gltf", "EnvMdrMD_Mansion_C_Window_500W.gltf", "EnvObjMD_Invention_Showcase_A_200W300H.gltf", "EnvMdrMD_Mansion_C_Wall_Deco_Mirror.gltf", "EnvMdrMD_Mansion_B_Exterior_Stairs_A.gltf", "EnvLscMD_Rock_C.gltf", "FxMD_Bush_A.gltf", "FxMD_Env_waterfall_A.gltf"]):
		for model in built:
			if str(model.source).get_file() == filename:
				examples.append(model)
				break
	if examples.is_empty():
		examples.assign(gallery_models.slice(0, 9))
	if not build_gallery(examples, "closeup.tscn", 3):
		quit(1)
		return
	if plan.get("compare_original", false):
		var comparison: Array[Dictionary] = []
		for model in examples:
			var original := model.duplicate()
			for entry: Dictionary in plan.models:
				if entry.source == model.source:
					original.scene = entry.model
					break
			original.bindings = []
			original.label = "Màu cơ bản"
			comparison.append(original)
			var upgraded := model.duplicate()
			upgraded.label = "Thêm normal"
			comparison.append(upgraded)
		if not build_gallery(comparison, "comparison.tscn", 6):
			quit(1)
			return
	var report := {"status": "CHỜ NGƯỜI DÙNG DUYỆT", "scenes_built": built.size(), "material_count": material_paths.size(), "bindings_checked": true, "models": built, "pending": plan.pending}
	var file := FileAccess.open(output.path_join("build-report.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t") + "\n")
	print("Built and reloaded ", built.size(), " adapted scenes, ", material_paths.size(), " materials")
	quit(0)


func make_material(spec: Dictionary) -> Material:
	match str(spec.kind):
		"mesh_fx":
			var material := ShaderMaterial.new()
			if spec.get("blend", "mix") == "add":
				var path := output.path_join("shaders/mesh_fx_add.gdshader")
				var code := FileAccess.get_file_as_string(output.path_join("shaders/mesh_fx.gdshader"))
				var file := FileAccess.open(path, FileAccess.WRITE)
				file.store_string(code.replace("blend_mix", "blend_add"))
				file.close()
				material.shader = load(path)
			else:
				material.shader = load(output.path_join("shaders/mesh_fx.gdshader"))
			material.set_shader_parameter("base_texture", load(spec.base))
			material.set_shader_parameter("opacity_texture", load(spec.opacity))
			for key in ["tile", "scroll", "mask_tile", "mask_scroll"]:
				material.set_shader_parameter(key, Vector2(float(spec[key][0]), float(spec[key][1])))
			material.set_shader_parameter("mask_turns", float(spec.mask_turns))
			material.set_shader_parameter("opacity_power", float(spec.opacity_power))
			material.set_shader_parameter("base_turns", float(spec.get("base_turns", 0.0)))
			material.set_shader_parameter("use_opacity_texture", bool(spec.get("use_opacity_texture", true)))
			return material
		"normal":
			var scene := load(spec.base_scene) as PackedScene
			if scene == null:
				return null
			var instance := scene.instantiate()
			var mesh := find_mesh(instance, spec.binding)
			if mesh == null:
				instance.free()
				return null
			var base := mesh.mesh.surface_get_material(int(spec.binding.surface)) as StandardMaterial3D
			if base == null or base.resource_name != spec.binding.get("imported_material", spec.binding.source_material) or base.albedo_texture == null or base.albedo_texture.resource_path != spec.albedo or base.normal_enabled:
				push_error("Normal upgrade requires the expected unmodified source material: " + str(spec.base_scene))
				instance.free()
				return null
			var material := base.duplicate() as StandardMaterial3D
			instance.free()
			material.normal_texture = load(spec.normal) as Texture2D
			if material.normal_texture == null:
				return null
			material.normal_enabled = true
			material.normal_scale = float(spec.normal_scale)
			return material
		"water":
			var water := ShaderMaterial.new()
			water.shader = load("res://assets/shaders/natural_stream.gdshader")
			water.set_shader_parameter("fade_uv_edges", false)
			water.set_shader_parameter("opacity", 0.88)
			return water
		"waterfall":
			return load("res://assets/materials/natural_map/waterfall.tres").duplicate() as Material
		"rock":
			return load("res://assets/materials/natural_map/rock.tres").duplicate() as Material
		"glass", "mirror":
			var material := StandardMaterial3D.new()
			material.roughness = 0.08
			material.metallic_specular = 0.7
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			if spec.kind == "glass":
				material.albedo_color = Color(0.72, 0.88, 0.94, 0.22)
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			else:
				material.albedo_color = Color(0.78, 0.82, 0.86)
				material.metallic = 1.0
			return material
		"ground":
			var material := ShaderMaterial.new()
			material.shader = load(output.path_join("shaders/ground.gdshader"))
			material.set_shader_parameter("primary_texture", load(spec.primary))
			material.set_shader_parameter("secondary_texture", load(spec.secondary))
			return material
		"foliage":
			var material := ShaderMaterial.new()
			material.shader = load(output.path_join("shaders/foliage.gdshader"))
			material.set_shader_parameter("albedo_texture", load(spec.albedo))
			material.set_shader_parameter("opacity_texture", load(spec.mask))
			return material
	push_error("Unsupported material family: " + str(spec.kind))
	return null


func find_mesh(instance: Node, binding: Dictionary) -> MeshInstance3D:
	var meshes: Array[MeshInstance3D] = []
	if instance is MeshInstance3D:
		meshes.append(instance as MeshInstance3D)
	for child in instance.find_children("*", "MeshInstance3D", true, false):
		meshes.append(child as MeshInstance3D)
	var matches: Array[MeshInstance3D] = []
	for mesh in meshes:
		if mesh.mesh != null and (str(mesh.name) == binding.mesh or mesh.mesh.resource_name == binding.mesh):
			matches.append(mesh)
	if matches.is_empty() and meshes.size() == 1:
		matches.append(meshes[0])
	if matches.size() == 1 and matches[0].mesh != null and matches[0].mesh.get_surface_count() == int(binding.expected_surfaces) and int(binding.surface) >= 0 and int(binding.surface) < matches[0].mesh.get_surface_count():
		return matches[0]
	return null


func write_wrapper(path: String, model_path: String, bindings: Array[Dictionary]) -> void:
	var keys: Array[String] = []
	var grouped: Dictionary = {}
	for binding in bindings:
		if not keys.has(binding.material):
			keys.append(binding.material)
		if not grouped.has(binding.path):
			grouped[binding.path] = []
		grouped[binding.path].append(binding)
	var no_shadow: Array[String] = []
	for node_path: String in grouped:
		var surfaces: Dictionary = {}
		var all_transparent := true
		for binding: Dictionary in grouped[node_path]:
			surfaces[binding.surface] = true
			if material_kinds[binding.material] not in ["water", "waterfall", "glass", "mesh_fx"]:
				all_transparent = false
		if all_transparent and surfaces.size() == int(grouped[node_path][0].expected_surfaces):
			no_shadow.append(node_path)
	var lines: Array[String] = ["[gd_scene load_steps=%d format=3]" % (keys.size() + 2), "[ext_resource type=\"PackedScene\" path=%s id=\"model\"]" % JSON.stringify(model_path)]
	for index in range(keys.size()):
		lines.append("[ext_resource type=\"Material\" path=%s id=\"m%d\"]" % [JSON.stringify(material_paths[keys[index]]), index])
	lines.append("[node name=\"AdaptedModel\" type=\"Node3D\"]")
	lines.append("[node name=\"Model\" parent=\".\" instance=ExtResource(\"model\")]")
	if no_shadow.has("Model"):
		lines.append("cast_shadow = 0")
	for binding in bindings:
		if binding.path == "Model":
			lines.append("surface_material_override/%d = ExtResource(\"m%d\")" % [binding.surface, keys.find(binding.material)])
	var paths: Array[String] = []
	for binding in bindings:
		if binding.path != "Model" and not paths.has(binding.path):
			paths.append(binding.path)
	for node_path in paths:
		var first: Dictionary = {}
		for binding in bindings:
			if binding.path == node_path:
				first = binding
				break
		lines.append("[node name=%s parent=%s index=\"%d\"]" % [JSON.stringify(first.name), JSON.stringify(node_path.get_base_dir()), first.index])
		if no_shadow.has(node_path):
			lines.append("cast_shadow = 0")
		for binding in bindings:
			if binding.path == node_path:
				lines.append("surface_material_override/%d = ExtResource(\"m%d\")" % [binding.surface, keys.find(binding.material)])
	lines.append("[editable path=\"Model\"]")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n\n".join(lines) + "\n")


func build_gallery(models: Array[Dictionary], filename: String, columns: int) -> bool:
	var gallery := Node3D.new()
	gallery.name = "MaterialPreview"
	var rows := ceili(float(models.size()) / columns)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8
	world.environment = environment
	gallery.add_child(world)
	world.owner = gallery
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_energy = 1.3
	light.shadow_enabled = true
	gallery.add_child(light)
	light.owner = gallery
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(columns * 5.3 + 3, rows * 5.3 + 4)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.16, 0.19, 0.23)
	floor_mesh.material = floor_material
	var floor_node := MeshInstance3D.new()
	floor_node.name = "Floor"
	floor_node.mesh = floor_mesh
	floor_node.position.y = -0.02
	gallery.add_child(floor_node)
	floor_node.owner = gallery
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(columns * 5.8, rows * 4.3)
	camera.position = Vector3(0, 24, 33)
	camera.rotation_degrees.x = -36
	camera.current = true
	gallery.add_child(camera)
	camera.owner = gallery
	for index in range(models.size()):
		var model := load(models[index].scene).instantiate() as Node3D
		model.name = "Sample%d" % index
		var bounds := AABB()
		var first := true
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var transform := Transform3D.IDENTITY
			var cursor: Node = mesh
			while cursor != model:
				if cursor is Node3D:
					transform = (cursor as Node3D).transform * transform
				cursor = cursor.get_parent()
			var box: AABB = transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		# Face glass/mirror/flow surfaces toward the preview camera using their
		# actual normals, rather than guessing from the frame's bounding box.
		var facing := Vector3.ZERO
		for binding: Dictionary in models[index].bindings:
			if material_kinds[binding.material] not in ["glass", "mirror", "waterfall"]:
				continue
			var mesh := model.get_node(NodePath(binding.path)) as MeshInstance3D
			var arrays := mesh.mesh.surface_get_arrays(binding.surface)
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
				facing += normal
		facing.y = 0
		if facing.length_squared() > 0.01:
			var yaw := -atan2(facing.x, facing.z)
			model.rotation.y = yaw
			bounds = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * bounds
		var factor := 3.2 / maxf(0.01, bounds.size[bounds.size.max_axis_index()])
		var x := (float(index % columns) - (columns - 1) * 0.5) * 5.3
		var z := (float(index / columns) - (rows - 1) * 0.5) * 5.3
		model.scale = Vector3.ONE * factor
		model.position = Vector3(x - bounds.get_center().x * factor, -bounds.position.y * factor, z - bounds.get_center().z * factor)
		gallery.add_child(model)
		model.owner = gallery
		var label := Label3D.new()
		label.name = "Label%d" % index
		var kinds: Array[String] = []
		for binding: Dictionary in models[index].bindings:
			var kind: String = material_kinds[binding.material]
			if not kinds.has(kind):
				kinds.append(kind)
		label.text = "%02d · %s" % [index + 1, str(models[index].get("label", ", ".join(kinds)))]
		label.font_size = 32
		label.pixel_size = 0.014
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = Vector3(x, 0.12, z + 2.1)
		gallery.add_child(label)
		label.owner = gallery
	var packed := PackedScene.new()
	if packed.pack(gallery) != OK or ResourceSaver.save(packed, output.path_join(filename)) != OK:
		push_error("Cannot save material preview: " + filename)
		gallery.free()
		return false
	gallery.free()
	return true
