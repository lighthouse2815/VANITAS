extends SceneTree
## Review a local map manifest with an independent free camera.

var world := Node3D.new()
var camera := Camera3D.new()
var data: Dictionary
var transforms: Dictionary = {}
var speed := 12.0
var overview := Transform3D.IDENTITY
var street := Transform3D.IDENTITY
var at_street := false
var capture_path := ""
var materials: Dictionary = {}
var hidden_surfaces := 0
var reference_camera := false
var walk_mode := false
var player: CharacterBody3D
var spawn_position := Vector3.ZERO
var collision_shapes: Dictionary = {}
const EXPLORATION_CAMERA = preload("res://scripts/game_camera.gd")


class MapInput extends Node:
	var viewer: SceneTree

	func _input(event: InputEvent) -> void:
		viewer.handle_input(event)


func _initialize() -> void:
	call_deferred("open_map")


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


func open_map() -> void:
	var args := OS.get_cmdline_user_args()
	if "--walk" in args:
		walk_mode = true
		reference_camera = true
		args.remove_at(args.find("--walk"))
	if "--reference-camera" in args:
		reference_camera = true
		args.remove_at(args.find("--reference-camera"))
	if args.is_empty():
		push_error("Supply a proposal map.json after --")
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary or not parsed.has("models"):
		push_error("Invalid map manifest")
		quit(1)
		return
	data = parsed
	if args.size() == 2:
		capture_path = args[1]
	root.add_child(world)
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	if reference_camera:
		root.size = Vector2i(1280, 720)
		root.content_scale_size = Vector2i(1920, 1080)
	var input := MapInput.new()
	input.viewer = self
	root.add_child(input)
	var bounds := AABB()
	for key: String in data.get("materials", {}):
		var spec: Dictionary = data.materials[key]
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(str(spec.texture))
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
	for entry: Dictionary in data.models:
		var scene := load(str(entry.model)) as PackedScene
		if scene == null:
			push_error("Cannot load map model: " + str(entry.model))
			quit(1)
			return
		var model := scene.instantiate() as Node3D
		world.add_child(model)
		model.transform = component_transform(int(entry.node)) * model.transform
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var hidden_before := hidden_surfaces
			for surface in mesh.mesh.get_surface_count():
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
			if walk_mode and hidden_surfaces == hidden_before:
				# Reuse Godot's mesh collision builder; this is not Unreal collision data.
				var key := mesh.mesh.get_rid()
				if not collision_shapes.has(key):
					collision_shapes[key] = mesh.mesh.create_trimesh_shape()
				var body := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				shape.shape = collision_shapes[key]
				mesh.add_child(body)
				body.add_child(shape)
			var box := mesh.global_transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		loaded += 1
		if loaded % 100 == 0:
			print("Map loading: ", loaded, "/", data.models.size())
			await process_frame
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("718699")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("d9e6f5")
	environment.environment.ambient_light_energy = 0.8
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = reference_camera
	sun.directional_shadow_max_distance = 110.0
	world.add_child(sun)
	world.add_child(camera)
	camera.far = 3000.0
	camera.fov = 60.0
	var center := bounds.get_center()
	var extent := maxf(bounds.size.x, bounds.size.z)
	camera.position = center + Vector3(0, extent * 0.55, extent * 0.72)
	camera.look_at(center)
	overview = camera.transform
	street = overview
	# Use the map's player start when present; otherwise remain above its center.
	if data.has("spawn"):
		street.origin = component_transform(int(data.spawn)).origin + Vector3(0, 2.0, 0)
	else:
		street.origin = center + Vector3(0, 5, extent * 0.15)
	street.basis = Basis.from_euler(Vector3(-0.15, 0, 0))
	if reference_camera:
		# The source camera looks along UE +X, unlike the VANITAS street axis.
		var source_yaw := Basis(Vector3.UP, -PI * 0.5)
		var focus := component_transform(int(data.spawn)).origin if data.has("spawn") else center
		street.origin = focus + source_yaw * EXPLORATION_CAMERA.FOLLOW_OFFSET
		street.basis = source_yaw * Basis(Vector3.RIGHT, deg_to_rad(EXPLORATION_CAMERA.PITCH_DEGREES))
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(EXPLORATION_CAMERA.HORIZONTAL_FOV) * 0.5) / EXPLORATION_CAMERA.ASPECT_RATIO))
		camera.transform = street
		at_street = true
	if walk_mode:
		if not data.has("spawn"):
			push_error("Walk mode requires a source player start; no replacement floor/spawn is generated")
			quit(1)
			return
		spawn_position = component_transform(int(data.spawn)).origin
		await physics_frame
		await physics_frame
		var query := PhysicsRayQueryParameters3D.create(spawn_position + Vector3.UP * 0.5, spawn_position - Vector3.UP * 30.0, 1)
		var floor_hit := world.get_world_3d().direct_space_state.intersect_ray(query)
		if floor_hit.is_empty():
			push_error("No imported floor at the source player start; walk mode cannot start")
			quit(1)
			return
		spawn_position = floor_hit.position + Vector3.UP * 0.1
		print("WALK_SPAWN ", spawn_position, " collision_meshes=", collision_shapes.size())
		player = load("res://scenes/player.tscn").instantiate() as CharacterBody3D
		player.camera = camera
		player.position = spawn_position
		world.add_child(player)
		camera.position = spawn_position + Basis(Vector3.UP, -PI * 0.5) * EXPLORATION_CAMERA.FOLLOW_OFFSET
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	layer.add_child(panel)
	var label := Label.new()
	label.text = "  %s | %d mô hình từ bố cục gốc  \n  Chuột phải: nhìn · WASD: bay · Q/E: xuống/lên · Shift: nhanh  \n  Cuộn chuột: tốc độ · F: tổng quan/đường phố · R: về đầu · Esc: thoát  \n  Chưa có đủ địa hình, hiệu ứng, gameplay; ẩn %d bề mặt chưa đọc được shader.  " % [data.map, loaded, hidden_surfaces]
	if reference_camera:
		label.text = "  %s | %d mô hình · camera khám phá Blueprint 16:9  \n  WASD: dời góc xem · Q/E: xuống/lên · Shift: nhanh · R: về điểm đầu · Esc: thoát  \n  Bản xem hình học; ánh sáng/vật liệu chưa khớp Unreal, chưa có gameplay.  " % [data.map, loaded]
	if walk_mode:
		label.text = "  %s · bố cục gốc · bản duyệt đi bộ  \n  WASD: đi · Shift: chạy · Space: nhảy · Ctrl: lăn · R: về đầu · Esc: thoát  \n  Va chạm dựng từ mesh; ánh sáng/vật liệu chưa khớp Unreal.  " % data.map
	panel.add_child(label)
	root.title = "Octopath II — " + str(data.map) + " — Xem map gốc"
	print("MAP_READY ", data.map, " models=", loaded, " hidden_surfaces=", hidden_surfaces, " bounds=", bounds)
	if not capture_path.is_empty():
		for frame in range(45):
			await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(capture_path)
		print("Preview saved: ", capture_path, " error=", error)
		quit(0 if error == OK else 1)


func _process(delta: float) -> bool:
	if walk_mode:
		if is_instance_valid(player):
			var follow := player.get_global_transform_interpolated().origin
			var offset := Basis(Vector3.UP, -PI * 0.5) * EXPLORATION_CAMERA.FOLLOW_OFFSET
			camera.position = camera.position.lerp(follow + offset, 1.0 - exp(-8.0 * delta))
		return false
	if camera.is_inside_tree():
		var direction := Vector3(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		camera.position += camera.basis * direction.normalized() * speed * delta * (4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	return false


func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and not reference_camera:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			speed = minf(200.0, speed * 1.25)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			speed = maxf(0.5, speed / 1.25)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not reference_camera:
		camera.rotation.y -= event.relative.x * 0.003
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			quit()
		elif event.physical_keycode == KEY_R:
			camera.transform = street if reference_camera else overview
			if is_instance_valid(player):
				player.call("reset_movement")
				player.position = spawn_position
				player.reset_physics_interpolation()
		elif event.physical_keycode == KEY_F and not reference_camera:
			at_street = not at_street
			camera.transform = street if at_street else overview
