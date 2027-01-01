extends Node3D
## Shared loader for approved runtime maps and the independent review viewer.

signal loading_progress(loaded: int, total: int)

var data: Dictionary
var transforms: Dictionary = {}
var materials: Dictionary = {}
var street_materials: Array[StandardMaterial3D] = []
var tree_bases: Dictionary[Node3D, Basis] = {}
var hidden_surfaces := 0
var water_materials: Array[ShaderMaterial] = []
var water_regions: Array[AABB] = []
var daylight_materials: Array[ShaderMaterial] = []
var lamps: Array[OmniLight3D] = []
var collision_shapes: Dictionary = {}
var bounds := AABB()
var _filtered_materials: Dictionary = {}
var _mipmapped_textures: Dictionary = {}


func _world_material(source: StandardMaterial3D) -> StandardMaterial3D:
	var key := source.get_rid()
	if _filtered_materials.has(key):
		return _filtered_materials[key]
	var result := source.duplicate() as StandardMaterial3D
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	var texture := source.albedo_texture
	if texture != null and not texture.has_mipmaps():
		var texture_key := texture.get_rid()
		if not _mipmapped_textures.has(texture_key):
			var image := texture.get_image()
			if image != null and not image.is_empty():
				if image.is_compressed():
					image.decompress()
				if image.generate_mipmaps() == OK:
					_mipmapped_textures[texture_key] = ImageTexture.create_from_image(image)
			if not _mipmapped_textures.has(texture_key):
				_mipmapped_textures[texture_key] = texture
		result.albedo_texture = _mipmapped_textures[texture_key]
	_filtered_materials[key] = result
	return result


func component_transform(index: int) -> Transform3D:
	if index <= 0:
		return Transform3D.IDENTITY
	if transforms.has(index):
		return transforms[index]
	var node: Dictionary = data.nodes[str(index)]
	var p: Dictionary = node.position
	var r: Dictionary = node.rotation
	var s: Dictionary = node.scale
	var pitch := deg_to_rad(float(r.get("Pitch", 0)))
	var yaw := deg_to_rad(float(r.get("Yaw", 0)))
	var roll := deg_to_rad(float(r.get("Roll", 0)))
	# UE Viewer swaps Y/Z and converts centimetres to metres in ExportGLTF.cpp.
	var basis := Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll)
	basis = basis * Basis.from_scale(Vector3(float(s.get("X", 1)), float(s.get("Z", 1)), float(s.get("Y", 1))))
	var local := Transform3D(basis, Vector3(float(p.get("X", 0)), float(p.get("Z", 0)), float(p.get("Y", 0))) * 0.01)
	var result := component_transform(int(node.parent)) * local
	transforms[index] = result
	return result


func load_map(manifest_path: String, create_collisions: bool = false,
		branches: Dictionary = {}, branch_transforms: Dictionary = {}) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not parsed is Dictionary or not parsed.has("models") or not parsed.has("nodes"):
		push_error("Invalid map manifest: " + manifest_path)
		return false
	data = parsed
	# Apply before resolving descendants so meshes and baked collisions share the same transform.
	for root: int in branch_transforms:
		transforms[root] = branch_transforms[root] * component_transform(root)
	for key: String in data.get("materials", {}):
		var spec: Dictionary = data.materials[key]
		if spec.has("resource"):
			var imported := load(str(spec.resource)) as ShaderMaterial
			if imported == null:
				push_error("Cannot load imported material: " + str(spec.resource))
				return false
			materials[key] = imported.duplicate()
			for parameter: String in spec.get("parameters", {}):
				materials[key].set_shader_parameter(parameter, spec.parameters[parameter])
			if spec.get("kind") == "water":
				water_materials.append(materials[key])
			if spec.get("kind") in ["water", "flame", "sunray"]:
				daylight_materials.append(materials[key])
			continue
		var material := StandardMaterial3D.new()
		if spec.has("texture"):
			material.albedo_texture = load(str(spec.texture))
		material.albedo_color = Color(str(spec.get("color", "ffffff")))
		if spec.get("unlit", false):
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.roughness = 0.9
		if spec.ground:
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * 0.25
		if spec.two_sided:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if "Masked" in spec.blend:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = float(spec.cutoff)
		elif "Translucent" in spec.blend:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[key] = material
	var first := true
	var loaded := 0
	var chunk_started := Time.get_ticks_usec()
	for entry: Dictionary in data.models:
		var scene := load(str(entry.model)) as PackedScene
		if scene == null:
			push_error("Cannot load map model: " + str(entry.model))
			return false
		var model := scene.instantiate() as Node3D
		# The manifest flattens attached props. Keep them with their room for visibility and physics.
		var parent: Node3D = self
		var ancestor := int(entry.node)
		while not branches.is_empty() and ancestor > 0:
			if branches.has(ancestor):
				parent = branches[ancestor]
				break
			ancestor = int(data.nodes[str(ancestor)].parent)
		parent.add_child(model)
		model.transform = component_transform(int(entry.node)) * model.transform
		model.set_meta("map_node", int(entry.node))
		if parent == self and "_Tree_" in entry.model:
			tree_bases[model] = model.basis
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if entry.has("spline"):
				mesh.mesh = preload("res://scripts/imported_water_spline.gd").deform(mesh.mesh, entry.spline, str(entry.axis), entry.up)
				if mesh.mesh == null:
					return false
			if entry.get("effect", false):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var collision_surfaces: Array[int] = []
			for surface in mesh.mesh.get_surface_count():
				var surface_visible := true
				var original := mesh.mesh.surface_get_material(surface)
				if original != null and entry.get("materials", {}).has(original.resource_name):
					mesh.set_surface_override_material(surface, materials[entry.materials[original.resource_name]])
				elif original is StandardMaterial3D and original.albedo_texture != null:
					var texture_path: String = original.albedo_texture.resource_path
					if "Dummy" in texture_path or "Placeholder" in texture_path or "BlankWhite" in texture_path or "Default_Material" in texture_path:
						var hidden := StandardMaterial3D.new()
						hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						hidden.albedo_color.a = 0.0
						mesh.set_surface_override_material(surface, hidden)
						hidden_surfaces += 1
						surface_visible = false
				if surface_visible:
					var current := mesh.get_active_material(surface)
					var water_surface := current is ShaderMaterial and current in water_materials
					if water_surface and not entry.has("spline"):
						water_regions.append(mesh.global_transform * mesh.get_aabb())
					if not entry.get("no_collision", false) and not water_surface:
						collision_surfaces.append(surface)
					var active := mesh.get_active_material(surface) as StandardMaterial3D
					if active != null:
						var filtered := _world_material(active)
						if "/Common/StaticMesh/EnvBdgMD_Anim_Door_" in entry.model:
							filtered.uv1_scale = Vector3(0.5, 0.5, 1)
						mesh.set_surface_override_material(surface, filtered)
						if parent == self and active.uv1_world_triplanar and filtered not in street_materials:
							street_materials.append(filtered)
			if create_collisions and not collision_surfaces.is_empty():
				# Bake mirrored/nonuniform scale into vertices; physics bodies stay unscaled.
				var local := global_transform.affine_inverse() * mesh.global_transform
				var key := [mesh.mesh.get_rid(), local.basis, collision_surfaces]
				if not collision_shapes.has(key):
					var collision_mesh: Mesh = mesh.mesh
					if collision_surfaces.size() != mesh.mesh.get_surface_count():
						var filtered := ArrayMesh.new()
						for surface in collision_surfaces:
							filtered.add_surface_from_arrays(mesh.mesh.surface_get_primitive_type(surface), mesh.mesh.surface_get_arrays(surface))
						collision_mesh = filtered
					var faces := Transform3D(local.basis, Vector3.ZERO) * collision_mesh.get_faces()
					if local.basis.determinant() < 0.0:
						for index in range(0, faces.size(), 3):
							var vertex := faces[index + 1]
							faces[index + 1] = faces[index + 2]
							faces[index + 2] = vertex
					var baked := ConcavePolygonShape3D.new()
					baked.set_faces(faces)
					collision_shapes[key] = baked
				var body := StaticBody3D.new()
				body.position = local.origin
				# Keep the source of a baked collider when furnishing other rooms.
				if parent != self:
					body.set_meta("model_path", model.scene_file_path)
				var shape := CollisionShape3D.new()
				shape.shape = collision_shapes[key]
				parent.add_child(body)
				body.add_child(shape)
			if entry.has("instances"):
				_add_foliage(model, mesh, entry.instances)
				continue
			if not entry.get("effect", false):
				var box := mesh.global_transform * mesh.get_aabb()
				bounds = box if first else bounds.merge(box)
				first = false
		loaded += 1
		# Texture conversion and collision baking vary greatly between models.
		# Yield by elapsed time rather than allowing 100 expensive models to block a frame.
		if Time.get_ticks_usec() - chunk_started >= 8000:
			loading_progress.emit(loaded, data.models.size())
			await get_tree().process_frame
			chunk_started = Time.get_ticks_usec()
	for spec: Dictionary in data.get("lights", []):
		var lamp := OmniLight3D.new()
		lamp.position = component_transform(int(spec.node)).origin
		lamp.light_color = Color(float(spec.color.R) / 255.0, float(spec.color.G) / 255.0, float(spec.color.B) / 255.0)
		lamp.light_energy = clampf(float(spec.intensity) / 1000.0, 0.1, 3.0)
		lamp.set_meta("night_energy", lamp.light_energy)
		lamp.omni_range = float(spec.radius) * 0.01
		add_child(lamp)
		lamps.append(lamp)
	if data.has("landscape_scene"):
		await get_tree().process_frame
		var packed := load(str(data.landscape_scene)) as PackedScene
		if packed == null:
			push_error("Cannot load landscape: " + str(data.landscape_scene))
			return false
		var landscape := packed.instantiate() as Node3D
		if not create_collisions:
			for body: StaticBody3D in landscape.find_children("*", "StaticBody3D", true, false):
				body.collision_layer = 0
		add_child(landscape)
		for mesh: MeshInstance3D in landscape.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.global_transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
	loading_progress.emit(loaded, data.models.size())
	for spec: Dictionary in data.get("blockers", []):
		for hull: Array in spec.hulls:
			var points := PackedVector3Array()
			var transform := component_transform(int(spec.node))
			for point: Dictionary in hull:
				points.append(transform * (Vector3(float(point.X), float(point.Z), float(point.Y)) * 0.01))
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			var body := StaticBody3D.new()
			body.set_meta("source_blocker", true)
			var collision := CollisionShape3D.new()
			collision.shape = shape
			body.add_child(collision)
			body.collision_layer = 1 if create_collisions else 0
			add_child(body)
	if data.has("decals"):
		await get_tree().process_frame
		var decals := preload("res://scripts/imported_decals.gd").new()
		add_child(decals)
		decals.build(self)
	if data.has("particles"):
		await get_tree().process_frame
		var particles := preload("res://scripts/imported_environment_particles.gd").new()
		add_child(particles)
		particles.build(self)
	return true


func _add_foliage(model: Node3D, source: MeshInstance3D, instances: Array) -> void:
	var mesh := source.mesh.duplicate() as ArrayMesh
	for surface in mesh.get_surface_count():
		mesh.surface_set_material(surface, source.get_active_material(surface))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = instances.size()
	var local := model.global_transform.affine_inverse() * source.global_transform
	var box := AABB()
	for index in instances.size():
		var m: Array = instances[index]
		# Unreal stores row-vector matrices in centimetres. UE Viewer swaps Y/Z.
		var basis := Basis(Vector3(m[0], m[2], m[1]), Vector3(m[8], m[10], m[9]), Vector3(m[4], m[6], m[5]))
		var placement := Transform3D(basis, Vector3(m[12], m[14], m[13]) * 0.01) * local
		multimesh.set_instance_transform(index, placement)
		var part := placement * mesh.get_aabb()
		box = part if index == 0 else box.merge(part)
	multimesh.custom_aabb = box
	var visual := MultiMeshInstance3D.new()
	visual.name = "Foliage"
	visual.multimesh = multimesh
	model.add_child(visual)
	source.hide()
	bounds = bounds.merge(model.global_transform * box)
