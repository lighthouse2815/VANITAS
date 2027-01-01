extends Node
## Hiệu ứng thực địa HD2D gắn trực tiếp vào Player (get_parent()):
## - Minimap trực tiếp hiển thị nhân vật, địch, điểm đến và mốc khu vực.
## - Dấu chân khi nền ướt, bùn ven suối hoặc vùng tuyết Silverwood (x từ 240 đến 280).
## - Camera điện ảnh khi gặp boss và trả camera mượt về góc gameplay.
## - Ánh sáng HD2D gọn nhẹ cho renderer GL Compatibility.

const SNOW_MIN_X := 240.0
const SNOW_MAX_X := 280.0

const MAX_PRINTS := 64
const PRINT_UPDATE_INTERVAL := 0.05
const ENEMY_SCAN_INTERVAL := 0.25
const MINIMAP_REDRAW_INTERVAL := 0.033

const MINIMAP_SIZE := Vector2(188.0, 188.0)
const MINIMAP_MARGIN := Vector2(24.0, 24.0)
const MINIMAP_OUTDOOR_RADIUS := 28.0
const MINIMAP_INDOOR_RADIUS := 16.0

const GOLD := Color("efce89")
const GOLD_BORDER := Color("bb955a")
const TEAL := Color("82e7ca")
const ENEMY_RED := Color(0.96, 0.28, 0.25, 0.96)
const BOSS_AMBER := Color(1.0, 0.45, 0.2, 1.0)
const DARK_BG := Color(0.055, 0.072, 0.098, 0.84)

const CINE_APPROACH_TIME := 0.85
const CINE_HOLD_TIME := 1.35
const CINE_RETURN_TIME := 0.85
const CINE_SKIP_RETURN_TIME := 0.28
const LETTERBOX_HEIGHT := 92.0

const FACING_SCREEN_ANGLES := {
	"right": 0.0,
	"down_right": PI * 0.25,
	"down": PI * 0.5,
	"down_left": PI * 0.75,
	"left": PI,
	"up_left": -PI * 0.75,
	"up": -PI * 0.5,
	"up_right": -PI * 0.25,
}

enum Surface { DRY, WET, SNOW, MUD }
enum CineState { NONE, APPROACH, HOLD, RETURN }

var _arrival := ColorRect.new()
var _ultimate_left := 0.0
var _arrival_left := 0.0
var _arrival_fov := 0.0
var _last_position := Vector3.INF
var _last_room := false
var _player: CharacterBody3D
var _scene: Node
var _camera: Camera3D
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _post_rect: ColorRect
var _ground_probe: RayCast3D
var _scene_kind := &""
var _scene_consts := {}
var _env_tuned := false
var _saved_env_values := {}
var _saved_sun_values := {}
var _saved_post_values := {}

# --- Minimap ---
var _minimap_layer: CanvasLayer
var _minimap_panel: Control
var _minimap_canvas: Control
var _minimap_title: Label
var _minimap_footer: Label
var _minimap_redraw_timer := 0.0
var _enemy_scan_timer := 0.0
var _tracked_enemies: Array[CharacterBody3D] = []
var _city_outline_cache := PackedVector2Array()
var _river_points_cache := PackedVector2Array()
var _map_cache_kind := &""
var _minimap_right_xz := Vector3.RIGHT
var _minimap_down_xz := Vector3.BACK
var _ui_time := 0.0

# --- Dấu chân (MultiMesh ring buffer + 1 CPUParticles3D tái sử dụng) ---
var _print_mmi: MultiMeshInstance3D
var _print_mm: MultiMesh
var _print_ages := PackedFloat32Array()
var _print_lifetimes := PackedFloat32Array()
var _print_colors: Array[Color] = []
var _print_cursor := 0
var _active_prints := 0
var _print_update_timer := 0.0
var _left_foot := false
var _splash_particles: CPUParticles3D
var _splash_mat: StandardMaterial3D

# --- Camera điện ảnh boss ---
var _cine_layer: CanvasLayer
var _letterbox_top: ColorRect
var _letterbox_bottom: ColorRect
var _boss_banner: Control
var _boss_label: Label
var _cine_state: CineState = CineState.NONE
var _cine_elapsed := 0.0
var _cine_duration := 0.0
var _cine_boss: CharacterBody3D
var _cine_skipping := false
var _seen_bosses := {}
var _frozen_nodes: Array[Node] = []
var _saved_local_transform := Transform3D.IDENTITY
var _saved_global_basis := Basis.IDENTITY
var _saved_fov := 24.0
var _saved_near := 0.1
var _saved_far := 100.0
var _shot_start := Transform3D.IDENTITY
var _shot_end := Transform3D.IDENTITY
var _shot_target := Vector3.ZERO
var _shot_fov := 20.0
var _return_start := Transform3D.IDENTITY
var _return_start_fov := 20.0
var _cam_uses_rig := false
var _cine_weight := 0.0

# --- Ánh sáng HD2D ---
var _rim_light: OmniLight3D
var _ambient_particles: CPUParticles3D
var _ambient_mat: StandardMaterial3D
var _ambient_mode := &""
var _hd2d_overlay_layer: CanvasLayer
var _hd2d_overlay_mat: ShaderMaterial


func _ready() -> void:
	name = "FieldFX"
	# Chạy sau _process của các scene để camera điện ảnh và hậu kỳ ghi đè sạch mỗi frame.
	process_priority = 200
	_player = get_parent() as CharacterBody3D
	if not is_instance_valid(_player):
		push_warning("FieldFX cần được gắn làm con của Player (CharacterBody3D).")
		set_process(false)
		return
	_ground_probe = _player.get_node_or_null("GroundProbe") as RayCast3D
	if _player.has_signal("footstep"):
		_player.connect("footstep", _on_footstep)

	_player.connect("ultimate_cast", func():
		if _cine_state == CineState.NONE and _arrival_left <= 0:
			_ultimate_left = 0.65)
	_player.connect("spell_impact", _on_spell_impact)
	_setup_footprints()
	_setup_hd2d_nodes()
	var curtain := CanvasLayer.new()
	curtain.layer = 10
	add_child(curtain)
	curtain.add_child(_arrival)
	_arrival.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arrival.color = Color("0a101a")
	_arrival.hide()
	_setup_minimap()
	_setup_boss_ui()
	_sync_scene_refs()
	call_deferred("_sync_scene_refs")


func _exit_tree() -> void:
	_unfreeze_actors()
	if _cine_state != CineState.NONE:
		_restore_camera_immediately()
	_restore_scene_tuning()


func _sync_scene_refs() -> void:
	var current := get_tree().current_scene
	if current != _scene:
		_restore_scene_tuning()
		_scene = current
		_env_tuned = false
		_map_cache_kind = &""
		_city_outline_cache.clear()
		_river_points_cache.clear()
		_tracked_enemies.clear()
		_seen_bosses.clear()
		_reset_footprints()
		_scene_kind = _detect_scene_kind()
		_scene_consts = _read_script_constants(_scene)
		_world_env = _find_world_environment()
		_sun = _find_sun()
		_post_rect = _find_post_rect()
		_setup_hd2d_overlay_if_needed()
		_tune_environment_once()
		_rebuild_static_map_cache()
		_refresh_enemies()
	elif not _env_tuned and is_instance_valid(_scene):
		if not is_instance_valid(_world_env):
			_world_env = _find_world_environment()
		if not is_instance_valid(_sun):
			_sun = _find_sun()
		if not is_instance_valid(_post_rect):
			_post_rect = _find_post_rect()
		_tune_environment_once()

	if is_instance_valid(_player):
		var pcam: Variant = _player.get("camera")
		if pcam is Camera3D and is_instance_valid(pcam):
			_camera = pcam
	if not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_3d()


func _detect_scene_kind() -> StringName:
	if not is_instance_valid(_scene):
		return &""
	if _scene.has_node("Outskirts"):
		return &"city_new"
	if _scene.has_node("Mouth"):
		return &"silverwood"
	if _scene.has_node("Room/Altar"):
		return &"temple"
	if _scene.has_node("TempleGate"):
		return &"city_old"
	return &"generic"


func _read_script_constants(node: Node) -> Dictionary:
	if not is_instance_valid(node):
		return {}
	var script_res := node.get_script() as Script
	if script_res == null:
		return {}
	return script_res.get_script_constant_map()


func _get_scene_value(member: String, fallback: Variant = null) -> Variant:
	if _scene_consts.has(member):
		return _scene_consts[member]
	if is_instance_valid(_scene) and member in _scene:
		return _scene.get(member)
	return fallback


func _find_world_environment() -> WorldEnvironment:
	if not is_instance_valid(_scene):
		return null
	var env_node := _scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node == null:
		env_node = _scene.get_node_or_null("Lighting/WorldEnvironment") as WorldEnvironment
	return env_node


func _find_sun() -> DirectionalLight3D:
	if not is_instance_valid(_scene):
		return null
	var sun := _scene.get_node_or_null("Sun") as DirectionalLight3D
	if sun == null:
		sun = _scene.get_node_or_null("Lighting/Sun") as DirectionalLight3D
	return sun


func _find_post_rect() -> ColorRect:
	if not is_instance_valid(_scene):
		return null
	var rect := _scene.get_node_or_null("Post/Focus") as ColorRect
	if rect == null:
		rect = _scene.get_node_or_null("HD2DPostLayer/PostRect") as ColorRect
	return rect


func _is_city_new() -> bool:
	return _scene_kind == &"city_new"


func _is_silverwood() -> bool:
	return _scene_kind == &"silverwood"


func _is_temple() -> bool:
	return _scene_kind == &"temple"


func _is_city_old() -> bool:
	return _scene_kind == &"city_old"


func _is_in_snow(pos: Vector3) -> bool:
	return _is_silverwood() and pos.x >= SNOW_MIN_X and pos.x <= SNOW_MAX_X


func _is_indoor() -> bool:
	if not is_instance_valid(_scene) or not is_instance_valid(_player):
		return false
	if _is_silverwood():
		# Vùng tuyết (x: 240..280) luôn là ngoài trời dù room_index() cũ trả >= 0.
		if _is_in_snow(_player.global_position):
			return false
		if _scene.has_method("room_index"):
			var idx := int(_scene.call("room_index"))
			var door_count := 3
			var doors_var: Variant = _scene.get("doors")
			if doors_var is Array:
				door_count = (doors_var as Array).size()
			return idx >= 0 and idx < door_count
		return false
	if _is_city_new():
		var indoor: Variant = _scene.get("indoor_id")
		return indoor != null and int(indoor) != 0
	return false


func _is_in_cave() -> bool:
	if not _is_silverwood() or not is_instance_valid(_player):
		return false
	if _is_in_snow(_player.global_position) or _is_indoor():
		return false
	var x := _player.global_position.x
	return x > 60.0 and x < 130.0


func _is_loading() -> bool:
	if not is_instance_valid(_scene):
		return false
	var loading := _scene.get_node_or_null("Interface/Loading") as CanvasItem
	return loading != null and loading.visible


func _get_wetness() -> float:
	if not is_instance_valid(_scene):
		return 0.0
	var wet_var: Variant = _scene.get("wetness")
	return clampf(float(wet_var), 0.0, 1.0) if wet_var != null else 0.0


func _update_arrival(delta: float) -> void:
	if not is_instance_valid(_camera):
		return
	var pos := _player.global_position
	var room := _is_indoor()
	# Doors in New Delsta can swap sets without moving the player far.
	if room != _last_room or pos.distance_squared_to(_last_position) > 64.0:
		if _cine_state != CineState.NONE:
			_finish_boss_cinematic()
		if _ultimate_left > 0:
			_ultimate_left = 0
			_camera.fov = _arrival_fov
		if _arrival_left <= 0.0:
			_arrival_fov = _camera.fov
		_arrival_left = 0.44
		_arrival.show()
	_last_position = pos
	_last_room = room
	if _arrival_left > 0.0:
		var weight := smoothstep(0.0, 0.44, _arrival_left)
		_arrival.modulate.a = weight
		_camera.fov = _arrival_fov * (1.0 - 0.08 * weight)
		_arrival_left = maxf(0.0, _arrival_left - minf(delta, 0.05))
		if _arrival_left == 0.0:
			_camera.fov = _arrival_fov
			_arrival.hide()


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_ui_time += delta
	if get_tree().current_scene != _scene or not is_instance_valid(_camera):
		_sync_scene_refs()
	if not _env_tuned and is_instance_valid(_world_env):
		_tune_environment_once()

	var loading := _is_loading()
	_update_footprints(delta)
	_update_hd2d_lighting(delta, loading)

	_enemy_scan_timer -= delta
	if _enemy_scan_timer <= 0.0:
		_enemy_scan_timer = ENEMY_SCAN_INTERVAL
		_refresh_enemies()

	if not loading:
		_update_arrival(delta)
		if _ultimate_left > 0:
			_ultimate_left = maxf(0, _ultimate_left - delta)
			_camera.fov = _arrival_fov * (1.0 - 0.12 * sin(PI * _ultimate_left / 0.65))
		elif _cine_state == CineState.NONE and _arrival_left == 0.0:
			_check_boss_encounter()
		elif _cine_state != CineState.NONE:
			_update_boss_cinematic(delta)
	_update_boss_ui()
	_update_boss_health()

	_minimap_redraw_timer -= delta
	var show_map := not loading and _cine_state == CineState.NONE and not GameMenu.visible
	if is_instance_valid(_minimap_layer):
		_minimap_layer.visible = show_map
	if show_map and _minimap_redraw_timer <= 0.0:
		_minimap_redraw_timer = MINIMAP_REDRAW_INTERVAL
		_update_minimap_labels()
		_minimap_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _cine_state == CineState.NONE or _cine_state == CineState.RETURN:
		return
	var skip := false
	if event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("interact"):
		skip = true
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			skip = true
	if skip:
		_skip_boss_cinematic()
		get_viewport().set_input_as_handled()


# ==============================================================================
# 1. MINIMAP TRỰC TIẾP
# ==============================================================================

func _setup_minimap() -> void:
	_minimap_layer = CanvasLayer.new()
	_minimap_layer.name = "MinimapLayer"
	_minimap_layer.layer = 6
	add_child(_minimap_layer)

	_minimap_panel = Control.new()
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.anchor_top = 1.0
	_minimap_panel.anchor_bottom = 1.0
	_minimap_panel.offset_left = -MINIMAP_SIZE.x - MINIMAP_MARGIN.x
	_minimap_panel.offset_right = -MINIMAP_MARGIN.x
	_minimap_panel.offset_top = -MINIMAP_SIZE.y - MINIMAP_MARGIN.y - 44.0
	_minimap_panel.offset_bottom = -MINIMAP_MARGIN.y
	_minimap_layer.add_child(_minimap_panel)

	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(0.0, 22.0)
	frame.size = MINIMAP_SIZE
	frame.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = DARK_BG
	style.border_color = GOLD_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", style)
	_minimap_panel.add_child(frame)

	_minimap_canvas = Control.new()
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_minimap_canvas.draw.connect(_draw_minimap)
	frame.add_child(_minimap_canvas)

	_minimap_title = Label.new()
	_minimap_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_title.position = Vector2(0.0, 0.0)
	_minimap_title.size = Vector2(MINIMAP_SIZE.x, 20.0)
	_minimap_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_title.add_theme_font_size_override("font_size", 14)
	_minimap_title.add_theme_color_override("font_color", GOLD)
	_minimap_title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.95))
	_minimap_title.add_theme_constant_override("outline_size", 4)
	_minimap_panel.add_child(_minimap_title)

	_minimap_footer = Label.new()
	_minimap_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_footer.position = Vector2(-24.0, 22.0 + MINIMAP_SIZE.y + 2.0)
	_minimap_footer.size = Vector2(MINIMAP_SIZE.x + 24.0, 20.0)
	_minimap_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_minimap_footer.add_theme_font_size_override("font_size", 13)
	_minimap_footer.add_theme_color_override("font_color", TEAL)
	_minimap_footer.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.95))
	_minimap_footer.add_theme_constant_override("outline_size", 4)
	_minimap_panel.add_child(_minimap_footer)


func _rebuild_static_map_cache() -> void:
	if _map_cache_kind == _scene_kind or not is_instance_valid(_scene):
		return
	_city_outline_cache.clear()
	_river_points_cache.clear()
	if _is_city_new():
		var edge: Variant = _get_scene_value("STREET_EDGE")
		if edge is Array:
			for corner in (edge as Array):
				if corner is Vector2:
					_city_outline_cache.append(corner)
	elif _is_silverwood():
		var has_bend := _scene.has_method("_bend")
		for i in range(-28, 22):
			var z := float(i)
			var bx := float(_scene.call("_bend", z)) if has_bend else 0.0
			_river_points_cache.append(Vector2(bx, z))
	_map_cache_kind = _scene_kind


func _refresh_enemies() -> void:
	_tracked_enemies.clear()
	if not is_instance_valid(_scene):
		return
	# Chỉ quét con trực tiếp của scene và node Enemies để tránh duyệt hàng nghìn mesh của thành phố.
	_collect_enemy_children(_scene)
	var enemies_group := _scene.get_node_or_null("Enemies")
	if enemies_group != null:
		_collect_enemy_children(enemies_group)


func _collect_enemy_children(parent_node: Node) -> void:
	for child in parent_node.get_children():
		if child == _player or not (child is CharacterBody3D):
			continue
		if not child.has_method("take_damage"):
			continue
		var hp_var: Variant = child.get("health")
		if hp_var != null and int(hp_var) <= 0:
			continue
		_tracked_enemies.append(child as CharacterBody3D)


func _update_minimap_axes() -> void:
	if _is_city_new():
		_minimap_right_xz = Vector3(0.0, 0.0, 1.0)
		_minimap_down_xz = Vector3(-1.0, 0.0, 0.0)
		return
	if is_instance_valid(_camera):
		var right := _camera.global_basis.x
		var down := _camera.global_basis.z
		right.y = 0.0
		down.y = 0.0
		if not right.is_zero_approx() and not down.is_zero_approx():
			_minimap_right_xz = right.normalized()
			_minimap_down_xz = down.normalized()
			return
	_minimap_right_xz = Vector3.RIGHT
	_minimap_down_xz = Vector3.BACK


func _world_to_minimap_delta(offset_xz: Vector2, scale_px: float) -> Vector2:
	var offset3 := Vector3(offset_xz.x, 0.0, offset_xz.y)
	return Vector2(offset3.dot(_minimap_right_xz), offset3.dot(_minimap_down_xz)) * scale_px


func _update_minimap_labels() -> void:
	var pos := _player.global_position
	var title := "Bản đồ"
	if _is_city_new():
		if _is_indoor():
			var indoor_id := int(_scene.get("indoor_id"))
			var names: Variant = _get_scene_value("ROOM_NAMES")
			if names is Dictionary and (names as Dictionary).has(indoor_id):
				title = str((names as Dictionary)[indoor_id])
			else:
				title = "Trong nhà"
		else:
			title = str(_scene.districts.SPECS[_scene.districts.current].title) if _scene.districts.current else "New Delsta"
	elif _is_silverwood():
		if pos.x >= 240:
			title = _scene.frontier.area()
		elif _is_indoor():
			var idx := int(_scene.call("room_index"))
			var shops: Variant = _get_scene_value("SHOPS")
			if shops is Array and idx >= 0 and idx < (shops as Array).size():
				title = str((shops as Array)[idx])
			else:
				title = "Trong nhà"
		elif _is_in_cave():
			title = "Hang Tro"
		elif pos.x < -3.0:
			title = "Rừng Bạc"
		elif pos.x < 3.0:
			title = "Suối Bạc"
		else:
			title = "Làng Đèn"
	elif _is_temple():
		title = "Đền Tro"
	elif _is_city_old():
		title = "Thành phố"
	_minimap_title.text = title

	if GameMenu.destination.is_empty():
		_minimap_footer.text = ""
	else:
		var player_xz := Vector2(pos.x, pos.z)
		var dist := player_xz.distance_to(GameMenu.target)
		_minimap_footer.text = "%s · %.0f m" % [GameMenu.destination, dist]


func _collect_minimap_landmarks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not is_instance_valid(_scene):
		return result
	var indoor := _is_indoor()
	var in_cave := _is_in_cave()
	var pos := _player.global_position
	var in_snow := _is_in_snow(pos)

	if _is_city_new():
		if indoor:
			var indoor_id := int(_scene.get("indoor_id"))
			var doors_var: Variant = _get_scene_value("DOORS")
			if doors_var is Dictionary and (doors_var as Dictionary).has(indoor_id):
				var door: Vector3 = (doors_var as Dictionary)[indoor_id]
				result.append({"pos": Vector2(door.x, door.z), "kind": &"exit"})
			return result
		if _scene.districts.current:
			var districts: Node3D = _scene.districts
			var exit_point: Vector3 = districts.arrival(districts.current)
			result.append({"pos": Vector2(exit_point.x, exit_point.z), "kind": &"portal"})
			for id: int in districts.SPECS[districts.current].doors:
				var point: Vector3 = districts.door_position(id)
				result.append({"pos": Vector2(point.x, point.z), "kind": &"door"})
			return result
		for spec: Dictionary in _scene.districts.SPECS.values():
			var point: Vector3 = spec.gate
			result.append({"pos": Vector2(point.x, point.z), "kind": &"portal"})
		var gate_var: Variant = _get_scene_value("TEMPLE_GATE")
		if gate_var is Rect2:
			result.append({"pos": (gate_var as Rect2).get_center(), "kind": &"portal"})
		var forest_var: Variant = _scene.get("forest_gate")
		if forest_var is Vector3:
			var fg := forest_var as Vector3
			result.append({"pos": Vector2(fg.x, fg.z), "kind": &"portal"})
		var doors_dict: Variant = _get_scene_value("DOORS")
		if doors_dict is Dictionary:
			for id: int in doors_dict:
				if id < 13:
					continue
				var door_val: Variant = doors_dict[id]
				if door_val is Vector3:
					var dv := door_val as Vector3
					result.append({"pos": Vector2(dv.x, dv.z), "kind": &"door"})
	elif _is_silverwood():
		if indoor:
			var idx := int(_scene.call("room_index"))
			var doors_arr: Variant = _scene.get("doors")
			if doors_arr is Array and idx >= 0 and idx < (doors_arr as Array).size():
				var exit_pt: Vector3 = (doors_arr as Array)[idx]
				result.append({"pos": Vector2(exit_pt.x, exit_pt.z), "kind": &"exit"})
			return result
		if pos.x >= 240:
			var region: String = _scene.frontier.area()
			for point: Vector3 in _scene.frontier.stops.get(region, {}).values():
				result.append({"pos": Vector2(point.x, point.z), "kind": &"portal"})
			return result
		if in_cave:
			var mouth := _scene.get_node_or_null("Mouth") as Node3D
			if mouth != null:
				result.append({"pos": Vector2(mouth.global_position.x, mouth.global_position.z), "kind": &"portal"})
			if not GameMenu.chest_open:
				var chest_var: Variant = _scene.get("chest")
				if chest_var is Node3D and is_instance_valid(chest_var):
					var cp := (chest_var as Node3D).global_position
					result.append({"pos": Vector2(cp.x, cp.z), "kind": &"objective"})
			return result
		for marker_name in ["CityExit", "Cave", "DaLam"]:
			var marker := _scene.get_node_or_null(marker_name) as Node3D
			if marker != null:
				var kind := &"npc" if marker_name == "DaLam" else &"portal"
				result.append({"pos": Vector2(marker.global_position.x, marker.global_position.z), "kind": kind})
		var guide_var: Variant = _scene.get("guide")
		if guide_var is Node3D and is_instance_valid(guide_var):
			var gp := (guide_var as Node3D).global_position
			result.append({"pos": Vector2(gp.x, gp.z), "kind": &"npc"})
		if not GameMenu.wolf_slain:
			var hunt_var: Variant = _get_scene_value("HUNT")
			if hunt_var is Vector3:
				var hp := hunt_var as Vector3
				result.append({"pos": Vector2(hp.x, hp.z), "kind": &"objective"})
		var road_stage := int(GameMenu.road_stage)
		if road_stage >= 1 and road_stage <= 3:
			var lamps_var: Variant = _scene.get("road_lamps")
			if lamps_var is Array and road_stage - 1 < (lamps_var as Array).size():
				var lamp: Variant = (lamps_var as Array)[road_stage - 1]
				if lamp is Node3D and is_instance_valid(lamp):
					var lp := (lamp as Node3D).global_position
					result.append({"pos": Vector2(lp.x, lp.z), "kind": &"objective"})
		var doors_list: Variant = _scene.get("doors")
		if doors_list is Array:
			for entry in (doors_list as Array):
				if entry is Vector3:
					var dv := entry as Vector3
					result.append({"pos": Vector2(dv.x, dv.z), "kind": &"door"})
	elif _is_temple():
		var altar := _scene.get_node_or_null("Room/Altar") as Node3D
		if altar != null:
			var awakened := bool(_scene.get("altar_awakened"))
			result.append({
				"pos": Vector2(altar.global_position.x, altar.global_position.z),
				"kind": &"door" if awakened else &"objective",
			})
		var exit_node := _scene.get_node_or_null("CityExit") as Node3D
		if exit_node != null:
			result.append({"pos": Vector2(exit_node.global_position.x, exit_node.global_position.z), "kind": &"portal"})
	elif _is_city_old():
		var gate := _scene.get_node_or_null("TempleGate") as Node3D
		if gate != null:
			result.append({"pos": Vector2(gate.global_position.x, gate.global_position.z), "kind": &"portal"})
		var fountain := _scene.get_node_or_null("Fountain") as Node3D
		if fountain != null:
			result.append({"pos": Vector2(fountain.global_position.x, fountain.global_position.z), "kind": &"door"})
	return result


func _draw_minimap() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_scene):
		return
	_update_minimap_axes()
	var size := _minimap_canvas.size
	var center := size * 0.5
	var pos := _player.global_position
	var here := Vector2(pos.x, pos.z)
	var indoor := _is_indoor()
	var in_cave := _is_in_cave()
	var in_snow := _is_in_snow(pos)
	var radius_m := MINIMAP_INDOOR_RADIUS if (indoor or in_cave or _is_temple()) else MINIMAP_OUTDOOR_RADIUS
	var scale_px := (minf(size.x, size.y) * 0.48) / radius_m
	var max_edge := size.x * 0.5 - 10.0

	# 1. Nền bản đồ theo từng khu vực
	if _is_city_new() and not indoor and _scene.districts.current:
		_minimap_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("343e49"))
		for shape: Dictionary in _scene.districts.map_shapes():
			var outline := PackedVector2Array()
			for point: Vector2 in shape.points:
				outline.append(center + _world_to_minimap_delta(point - here, scale_px))
			_minimap_canvas.draw_colored_polygon(outline, shape.color)
	elif _is_city_new() and not indoor and not _city_outline_cache.is_empty():
		var poly := PackedVector2Array()
		for corner in _city_outline_cache:
			poly.append(center + _world_to_minimap_delta(corner - here, scale_px))
		var wet := _get_wetness()
		var street_col := Color(0.20, 0.25, 0.30, 0.92).lerp(Color(0.14, 0.22, 0.29, 0.95), wet)
		_minimap_canvas.draw_colored_polygon(poly, street_col)
		for island in _get_scene_value("STREET_ISLANDS", []):
			var hole := PackedVector2Array()
			for point: Vector2 in island:
				hole.append(center + _world_to_minimap_delta(point - here, scale_px))
			_minimap_canvas.draw_colored_polygon(hole, Color("101923"))
		poly.append(poly[0])
		_minimap_canvas.draw_polyline(poly, Color(0.73, 0.58, 0.35, 0.72), 1.4, true)
	elif _is_silverwood():
		if pos.x >= 240:
			var cx: float = _scene.frontier.CENTERS.get(_scene.frontier.area(), pos.x)
			var bounds := Rect2(cx - 4, -5, 8, 10) if pos.x >= 520 else Rect2(cx - 16, -10, 32, 20)
			if pos.x >= 790:
				bounds = Rect2(cx - 11, -7, 22, 14)
			var snow_rect := _world_rect_to_poly(bounds, here, center, scale_px)
			_minimap_canvas.draw_colored_polygon(snow_rect, Color(0.56, 0.68, 0.78, 0.48))
			snow_rect.append(snow_rect[0])
			_minimap_canvas.draw_polyline(snow_rect, Color(0.84, 0.93, 1.0, 0.65), 1.4, true)
		elif in_cave:
			for room_rect in [Rect2(79.0, -9.0, 22.0, 18.0), Rect2(70.0, -0.5, 10.0, 6.0), Rect2(100.0, -0.5, 10.0, 6.0)]:
				var rp := _world_rect_to_poly(room_rect, here, center, scale_px)
				_minimap_canvas.draw_colored_polygon(rp, Color(0.19, 0.17, 0.22, 0.92))
				rp.append(rp[0])
				_minimap_canvas.draw_polyline(rp, Color(0.52, 0.44, 0.40, 0.75), 1.2, true)
		elif indoor:
			var rx := 150.0 + 40.0 * float(int(_scene.call("room_index")))
			var shop_poly := _world_rect_to_poly(Rect2(rx - 4.0, -5.0, 8.0, 10.0), here, center, scale_px)
			_minimap_canvas.draw_colored_polygon(shop_poly, Color(0.24, 0.21, 0.18, 0.92))
			shop_poly.append(shop_poly[0])
			_minimap_canvas.draw_polyline(shop_poly, Color(0.73, 0.58, 0.35, 0.7), 1.2, true)
		else:
			# Dải sông Suối Bạc + cầu gỗ
			if _river_points_cache.size() >= 2:
				var river := PackedVector2Array()
				for pt in _river_points_cache:
					river.append(center + _world_to_minimap_delta(pt - here, scale_px))
				_minimap_canvas.draw_polyline(river, Color(0.20, 0.54, 0.66, 0.85), maxf(4.0, 6.4 * scale_px), true)
			var bridge := _world_rect_to_poly(Rect2(-3.5, 1.5, 7.0, 3.0), here, center, scale_px)
			_minimap_canvas.draw_colored_polygon(bridge, Color(0.58, 0.43, 0.26, 0.95))
	elif _is_temple():
		for hall in [Rect2(-13.9, -11.4, 27.8, 23.15), Rect2(-8.0, 11.75, 16.0, 6.25)]:
			var hp := _world_rect_to_poly(hall, here, center, scale_px)
			_minimap_canvas.draw_colored_polygon(hp, Color(0.18, 0.20, 0.25, 0.92))
			hp.append(hp[0])
			_minimap_canvas.draw_polyline(hp, Color(0.62, 0.52, 0.38, 0.75), 1.2, true)

	# 2. Vòng radar và trục định hướng mờ
	_minimap_canvas.draw_arc(center, size.x * 0.24, 0.0, TAU, 32, Color(0.74, 0.62, 0.42, 0.14), 1.0, true)
	_minimap_canvas.draw_arc(center, size.x * 0.45, 0.0, TAU, 48, Color(0.74, 0.62, 0.42, 0.22), 1.0, true)
	_minimap_canvas.draw_string(ThemeDB.fallback_font, Vector2(0.0, 13.0), "B", HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.94, 0.81, 0.54, 0.72))

	# 3. Mốc địa danh / mục tiêu
	var pulse := 0.5 + 0.5 * sin(_ui_time * 4.2)
	for lm in _collect_minimap_landmarks():
		var lp: Vector2 = lm.pos
		var delta_px := _world_to_minimap_delta(lp - here, scale_px)
		if delta_px.length() > max_edge:
			if lm.kind == &"door":
				continue
			delta_px = delta_px.normalized() * max_edge
		var mp := center + delta_px
		match lm.kind:
			&"objective":
				_minimap_canvas.draw_arc(mp, 5.2 + pulse * 2.5, 0.0, TAU, 16, Color(GOLD, 0.45 + 0.4 * (1.0 - pulse)), 1.3, true)
				_minimap_canvas.draw_circle(mp, 3.6, GOLD)
			&"portal":
				_minimap_canvas.draw_colored_polygon(_diamond(mp, 4.2), Color(GOLD, 0.9))
			&"exit":
				_minimap_canvas.draw_circle(mp, 4.5, Color(TEAL, 0.9))
			&"npc":
				_minimap_canvas.draw_circle(mp, 2.7, Color(0.96, 0.89, 0.72, 0.8))
			_:
				_minimap_canvas.draw_circle(mp, 2.2, Color(0.84, 0.76, 0.58, 0.52))

	# 4. Địch trực tiếp
	for enemy in _tracked_enemies:
		if not is_instance_valid(enemy) or not enemy.is_visible_in_tree():
			continue
		var hp_val: Variant = enemy.get("health")
		if hp_val != null and int(hp_val) <= 0:
			continue
		var ep := enemy.global_position
		if not _same_zone(pos, ep):
			continue
		var is_boss := bool(enemy.get("boss"))
		var delta_px := _world_to_minimap_delta(Vector2(ep.x, ep.z) - here, scale_px)
		var limit := max_edge - 1.0
		if delta_px.length() > limit:
			if not is_boss or delta_px.length() > limit * 1.65:
				continue
			delta_px = delta_px.normalized() * limit
		var dot_pos := center + delta_px
		var state_val: Variant = enemy.get("state")
		var alert := state_val != null and int(state_val) in [1, 2, 3]
		if is_boss:
			var r := 5.6 + (1.0 if alert else 0.0)
			_minimap_canvas.draw_arc(dot_pos, r + 2.2 + pulse * 2.5, 0.0, TAU, 16, Color(BOSS_AMBER, 0.7 - 0.35 * pulse), 1.4, true)
			_minimap_canvas.draw_colored_polygon(_diamond(dot_pos, r + 1.2), Color(0.08, 0.03, 0.03, 0.95))
			_minimap_canvas.draw_colored_polygon(_diamond(dot_pos, r), BOSS_AMBER if alert else ENEMY_RED)
		else:
			var r := 3.6 + (0.8 * pulse if alert else 0.0)
			_minimap_canvas.draw_circle(dot_pos, r + 1.2, Color(0.08, 0.03, 0.03, 0.9))
			_minimap_canvas.draw_circle(dot_pos, r, Color(1.0, 0.42, 0.28, 1.0) if alert else ENEMY_RED)

	# 5. Điểm đến được ghim (GameMenu.M)
	if not GameMenu.destination.is_empty():
		var show_dest := true
		if _is_silverwood() and not indoor and not in_snow:
			var same_cave := (here.x > 60.0) == (GameMenu.target.x > 60.0)
			show_dest = same_cave
		if show_dest:
			var delta_px := _world_to_minimap_delta(GameMenu.target - here, scale_px)
			var clamped := delta_px.length() > max_edge
			if clamped:
				delta_px = delta_px.normalized() * max_edge
			var tp := center + delta_px
			_minimap_canvas.draw_arc(tp, 6.2 + pulse * 3.0, 0.0, TAU, 18, Color(TEAL, 0.75 - 0.45 * pulse), 1.6, true)
			if clamped:
				var dir := delta_px.normalized()
				var side := Vector2(-dir.y, dir.x)
				var arrow := PackedVector2Array([tp + dir * 6.0, tp - dir * 4.0 + side * 4.5, tp - dir * 4.0 - side * 4.5])
				_minimap_canvas.draw_colored_polygon(arrow, TEAL)
			else:
				_minimap_canvas.draw_colored_polygon(_diamond(tp, 5.2), Color(0.06, 0.13, 0.16, 0.95))
				_minimap_canvas.draw_colored_polygon(_diamond(tp, 3.8), TEAL)

	# 6. Nhân vật (mũi tên hướng nhìn)
	var facing_str := str(_player.get("facing"))
	var angle: float = FACING_SCREEN_ANGLES.get(facing_str, PI * 0.5)
	var fwd := Vector2(cos(angle), sin(angle))
	var perp := Vector2(-fwd.y, fwd.x)
	var p_outer := PackedVector2Array([
		center + fwd * 8.5,
		center - fwd * 5.8 + perp * 6.0,
		center - fwd * 2.8,
		center - fwd * 5.8 - perp * 6.0,
	])
	var p_inner := PackedVector2Array([
		center + fwd * 6.5,
		center - fwd * 4.2 + perp * 4.2,
		center - fwd * 1.8,
		center - fwd * 4.2 - perp * 4.2,
	])
	_minimap_canvas.draw_colored_polygon(p_outer, Color(0.06, 0.13, 0.16, 0.96))
	_minimap_canvas.draw_colored_polygon(p_inner, TEAL)


func _world_rect_to_poly(rect: Rect2, here: Vector2, center: Vector2, scale_px: float) -> PackedVector2Array:
	var corners := [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]
	var out := PackedVector2Array()
	for c: Vector2 in corners:
		out.append(center + _world_to_minimap_delta(c - here, scale_px))
	return out


func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])


func _same_zone(player_pos: Vector3, other_pos: Vector3) -> bool:
	if _is_indoor():
		return false
	if _is_silverwood():
		if player_pos.x >= 240 or other_pos.x >= 240:
			return absf(player_pos.x - other_pos.x) < 33
		var p_snow := player_pos.x >= SNOW_MIN_X and player_pos.x <= SNOW_MAX_X
		var o_snow := other_pos.x >= SNOW_MIN_X and other_pos.x <= SNOW_MAX_X
		if p_snow != o_snow:
			return false
		var p_cave := player_pos.x > 60.0 and player_pos.x < 130.0
		var o_cave := other_pos.x > 60.0 and other_pos.x < 130.0
		return p_cave == o_cave
	return absf(player_pos.y - other_pos.y) < 12.0


# ==============================================================================
# 2. DẤU CHÂN (ƯỚT / TUYẾT / BÙN)
# ==============================================================================

func _setup_footprints() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
varying vec4 v_color;

void vertex() {
	v_color = COLOR;
}

void fragment() {
	vec2 toe = (UV - vec2(0.5, 0.34)) / vec2(0.32, 0.27);
	vec2 heel = (UV - vec2(0.5, 0.78)) / vec2(0.24, 0.16);
	float shape = max(1.0 - smoothstep(0.58, 1.0, length(toe)), 1.0 - smoothstep(0.55, 1.0, length(heel)));
	float alpha = shape * v_color.a;
	if (alpha < 0.01) { discard; }
	ALBEDO = v_color.rgb;
	ROUGHNESS = 0.44;
	SPECULAR = 0.62;
	ALPHA = alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.22, 0.36)
	quad.material = mat

	_print_mm = MultiMesh.new()
	_print_mm.transform_format = MultiMesh.TRANSFORM_3D
	_print_mm.use_colors = true
	_print_mm.mesh = quad
	_print_mm.instance_count = MAX_PRINTS

	_print_ages.resize(MAX_PRINTS)
	_print_lifetimes.resize(MAX_PRINTS)
	_print_colors.resize(MAX_PRINTS)
	for i in MAX_PRINTS:
		_print_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_print_mm.set_instance_color(i, Color(0, 0, 0, 0))
		_print_ages[i] = 999.0
		_print_lifetimes[i] = 1.0
		_print_colors[i] = Color(0, 0, 0, 0)

	_print_mmi = MultiMeshInstance3D.new()
	_print_mmi.name = "FootprintPool"
	_print_mmi.multimesh = _print_mm
	_print_mmi.top_level = true
	_print_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_print_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_print_mmi.custom_aabb = AABB(Vector3(-420.0, -80.0, -420.0), Vector3(840.0, 160.0, 840.0))
	add_child(_print_mmi)

	# 1 CPUParticles3D tái sử dụng cho hạt bắn nhẹ khi giẫm nước / tuyết / bùn.
	_splash_mat = StandardMaterial3D.new()
	_splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_splash_mat.albedo_color = Color(0.8, 0.9, 1.0, 0.7)
	var puff := SphereMesh.new()
	puff.radius = 0.035
	puff.height = 0.06
	puff.radial_segments = 4
	puff.rings = 2
	puff.material = _splash_mat

	_splash_particles = CPUParticles3D.new()
	_splash_particles.name = "StepSplash"
	_splash_particles.top_level = true
	_splash_particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_splash_particles.emitting = false
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 1.0
	_splash_particles.amount = 8
	_splash_particles.lifetime = 0.28
	_splash_particles.direction = Vector3.UP
	_splash_particles.spread = 52.0
	_splash_particles.gravity = Vector3(0.0, -6.5, 0.0)
	_splash_particles.initial_velocity_min = 0.65
	_splash_particles.initial_velocity_max = 1.45
	_splash_particles.mesh = puff
	_splash_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_splash_particles)


func _reset_footprints() -> void:
	if _print_mm == null:
		return
	for i in MAX_PRINTS:
		_print_ages[i] = 999.0
		_print_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_print_mm.set_instance_color(i, Color(0, 0, 0, 0))
	_active_prints = 0
	_print_cursor = 0


func _sample_surface(pos: Vector3) -> Surface:
	if _is_indoor():
		return Surface.DRY
	if _is_silverwood():
		# Vùng tuyết do người dùng chỉ định ở silverwood khi x từ 240 đến 280.
		if pos.x >= SNOW_MIN_X and pos.x <= SNOW_MAX_X:
			return Surface.SNOW
		if pos.x < 60.0:
			var bend := float(_scene.call("_bend", pos.z)) if _scene.has_method("_bend") else 0.0
			var dist_river := absf(pos.x - bend)
			# Trên mặt cầu gỗ: vết chân ẩm nhẹ; ven bờ sông và dưới thác: bùn ẩm.
			if absf(pos.z - 3.0) < 1.65 and absf(pos.x) < 3.4:
				return Surface.WET
			if dist_river <= 8.5 or (dist_river <= 11.5 and pos.z < -5.0):
				return Surface.MUD
	if _get_wetness() > 0.14:
		return Surface.WET
	return Surface.DRY


func _on_spell_impact(element: StringName, point: Vector3) -> void:
	var surface := _sample_surface(point)
	var damp := surface != Surface.DRY
	var steam := element == &"fire" and damp
	var frost := element == &"ice"
	var arc := element == &"lightning"
	var bloom := element == &"heal"
	# One short burst per cast, independent of the number of enemies hit.
	var burst := _splash_particles.duplicate() as CPUParticles3D
	burst.emitting = false
	burst.mesh = _splash_particles.mesh.duplicate()
	var mat := _splash_mat.duplicate() as StandardMaterial3D
	burst.mesh.material = mat
	var reach := 1.45 if damp else 0.95
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	burst.emission_box_extents = Vector3(reach, 0.05, reach)
	burst.amount = 48 if damp else 26
	burst.explosiveness = 0.55
	burst.lifetime = 1.4
	burst.gravity = Vector3.UP * 0.25
	burst.direction = Vector3.UP
	burst.initial_velocity_min = 0.1
	burst.initial_velocity_max = 0.7
	if steam:
		mat.albedo_color = Color("e9f6ff58")
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 5.0
		burst.gravity = Vector3(0.3, 1.2, 0)
	elif frost:
		mat.albedo_color = Color("91edffce")
		burst.gravity = Vector3.ZERO
		burst.initial_velocity_max = 0.22
		burst.lifetime = 2.5 if damp else 1.6
	elif arc:
		mat.albedo_color = Color("cca8ff") if not damp else Color("6cffff")
		burst.initial_velocity_max = 5.5 if damp else 2.6
		burst.spread = 82
		burst.gravity = Vector3.DOWN * 4
		burst.lifetime = 0.55
	else:
		mat.albedo_color = Color("83ffad") if bloom else Color("ff8738")
		burst.gravity = Vector3(0.35, 0.65, 0)
	burst.local_coords = false
	add_child(burst)
	burst.global_position = point + Vector3.UP * 0.06
	burst.finished.connect(burst.queue_free)
	burst.restart()
	var fade := burst.create_tween()
	fade.tween_property(mat, "albedo_color:a", 0.0, burst.lifetime * 0.6).set_delay(burst.lifetime * 0.7)
	for plant: Node3D in get_tree().get_nodes_in_group("spell_plants"):
		if plant.global_position.distance_squared_to(point) > 12.25 or plant.has_meta("reacting"):
			continue
		plant.set_meta("reacting", true)
		var rest := plant.scale
		var height := 1.5 if bloom else (0.82 if frost else 0.42)
		var sway := plant.create_tween()
		sway.tween_property(plant, "scale:y", rest.y * height, 0.18)
		sway.tween_property(plant, "scale:y", rest.y, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sway.tween_callback(plant.remove_meta.bind("reacting"))


func _on_footstep() -> void:
	if not is_instance_valid(_player) or _player.get("is_dead") or _cine_state != CineState.NONE:
		return
	if _ground_probe == null:
		return
	_ground_probe.force_raycast_update()
	if not _ground_probe.is_colliding():
		return
	var hit_pos := _ground_probe.get_collision_point()
	var surface := _sample_surface(hit_pos)
	if surface == Surface.DRY:
		return
	var normal := _ground_probe.get_collision_normal()
	if normal.y < 0.35:
		normal = Vector3.UP
	var move_dir := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	if move_dir.length_squared() < 0.01:
		var last_dir: Variant = _player.get("_last_direction")
		move_dir = last_dir if last_dir is Vector3 else Vector3.BACK
	move_dir.y = 0.0
	if move_dir.is_zero_approx():
		move_dir = Vector3.BACK
	_place_print(hit_pos, normal, move_dir.normalized(), surface)


func _place_print(hit_pos: Vector3, normal: Vector3, dir: Vector3, surface: Surface) -> void:
	var up := normal.normalized()
	var fwd := dir.slide(up)
	if fwd.is_zero_approx():
		fwd = Vector3.BACK.slide(up)
	fwd = fwd.normalized()
	var right := fwd.cross(up).normalized()
	_left_foot = not _left_foot
	var side_sign := -1.0 if _left_foot else 1.0
	var foot_pos := hit_pos + right * (0.11 * side_sign) + up * 0.022
	# Cột Z = -fwd để mũi giày (UV.y = 0) trùng hướng di chuyển.
	var basis := Basis(right, up, -fwd)

	var color: Color
	var lifetime: float
	match surface:
		Surface.SNOW:
			color = Color(0.56, 0.67, 0.80, 0.72)
			lifetime = 16.0
			_splash_mat.albedo_color = Color(0.88, 0.94, 1.0, 0.72)
		Surface.MUD:
			color = Color(0.20, 0.13, 0.08, 0.74)
			lifetime = 12.0
			_splash_mat.albedo_color = Color(0.32, 0.22, 0.14, 0.72)
		_:
			var wet := maxf(_get_wetness(), 0.45)
			color = Color(0.06, 0.09, 0.13, 0.48 * wet)
			lifetime = 6.5
			_splash_mat.albedo_color = Color(0.72, 0.86, 0.98, 0.56)

	var idx := _print_cursor
	_print_cursor = (_print_cursor + 1) % MAX_PRINTS
	if _print_ages[idx] >= _print_lifetimes[idx]:
		_active_prints += 1
	_print_ages[idx] = 0.0
	_print_lifetimes[idx] = lifetime
	_print_colors[idx] = color
	_print_mm.set_instance_transform(idx, Transform3D(basis, foot_pos))
	_print_mm.set_instance_color(idx, color)

	_splash_particles.global_position = foot_pos + up * 0.03
	_splash_particles.restart()


func _update_footprints(delta: float) -> void:
	if _print_mmi == null:
		return
	_print_mmi.visible = not _is_indoor()
	if _active_prints <= 0:
		return
	_print_update_timer += delta
	if _print_update_timer < PRINT_UPDATE_INTERVAL:
		return
	var step := _print_update_timer
	_print_update_timer = 0.0
	var remaining := 0
	for i in MAX_PRINTS:
		var life := _print_lifetimes[i]
		var age := _print_ages[i]
		if age >= life:
			continue
		age += step
		_print_ages[i] = age
		if age >= life:
			_print_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			_print_mm.set_instance_color(i, Color(0, 0, 0, 0))
		else:
			var col := _print_colors[i]
			var fade := 1.0 - smoothstep(0.45, 1.0, age / life)
			col.a *= fade
			_print_mm.set_instance_color(i, col)
			remaining += 1
	_active_prints = remaining


# ==============================================================================
# 3. CAMERA ĐIỆN ẢNH LÚC GẶP BOSS & TRẢ CAMERA
# ==============================================================================

var _boss_panel := VBoxContainer.new()
var _boss_caption := Label.new()
var _boss_health := ProgressBar.new()
var _hud_boss: CharacterBody3D


func _update_boss_health() -> void:
	_boss_panel.hide()
	if not is_instance_valid(_hud_boss) or _player.is_dead or _hud_boss.health <= 0:
		return
	if not _hud_boss.is_visible_in_tree() or _player.global_position.distance_to(_hud_boss.global_position) > 16:
		_hud_boss = null
		return
	if _hud_boss.get("hide_health"):
		return
	_boss_caption.text = "%s     %d / %d" % [_hud_boss.title, _hud_boss.health, _hud_boss.max_health]
	_boss_health.max_value = _hud_boss.max_health
	_boss_health.value = _hud_boss.health
	_boss_health.self_modulate = Color("ff754d") if _boss_health.ratio <= 0.5 else Color("ce3a57")
	_boss_panel.show()


func _setup_boss_ui() -> void:
	_minimap_layer.add_child(_boss_panel)
	_boss_panel.anchor_left = 0.27
	_boss_panel.anchor_right = 0.73
	_boss_panel.offset_top = 20
	_boss_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_caption.add_theme_font_size_override("font_size", 25)
	_boss_caption.add_theme_constant_override("outline_size", 7)
	_boss_caption.modulate = GOLD
	_boss_panel.add_child(_boss_caption)
	_boss_health.show_percentage = false
	_boss_health.custom_minimum_size.y = 19
	var track := StyleBoxFlat.new()
	track.bg_color = Color("100d19ea")
	track.set_corner_radius_all(7)
	track.set_content_margin_all(3)
	_boss_health.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color.WHITE
	fill.set_corner_radius_all(5)
	_boss_health.add_theme_stylebox_override("fill", fill)
	_boss_panel.add_child(_boss_health)
	_boss_panel.hide()

	_cine_layer = CanvasLayer.new()
	_cine_layer.name = "BossCinematicLayer"
	_cine_layer.layer = 8
	_cine_layer.visible = false
	add_child(_cine_layer)

	_letterbox_top = ColorRect.new()
	_letterbox_top.color = Color(0.02, 0.025, 0.035, 1.0)
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_top.anchor_left = 0.0
	_letterbox_top.anchor_right = 1.0
	_letterbox_top.offset_top = 0.0
	_letterbox_top.offset_bottom = 0.0
	_cine_layer.add_child(_letterbox_top)

	_letterbox_bottom = ColorRect.new()
	_letterbox_bottom.color = Color(0.02, 0.025, 0.035, 1.0)
	_letterbox_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_bottom.anchor_left = 0.0
	_letterbox_bottom.anchor_right = 1.0
	_letterbox_bottom.anchor_top = 1.0
	_letterbox_bottom.anchor_bottom = 1.0
	_letterbox_bottom.offset_top = 0.0
	_letterbox_bottom.offset_bottom = 0.0
	_cine_layer.add_child(_letterbox_bottom)

	_boss_banner = Control.new()
	_boss_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_banner.anchor_left = 0.5
	_boss_banner.anchor_right = 0.5
	_boss_banner.anchor_top = 1.0
	_boss_banner.anchor_bottom = 1.0
	_boss_banner.offset_left = -280.0
	_boss_banner.offset_right = 280.0
	_boss_banner.offset_top = -170.0
	_boss_banner.offset_bottom = -108.0
	_cine_layer.add_child(_boss_banner)

	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(GOLD_BORDER, 0.85)
	line.position = Vector2(90.0, 44.0)
	line.size = Vector2(380.0, 2.0)
	_boss_banner.add_child(line)

	_boss_label = Label.new()
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 32)
	_boss_label.add_theme_color_override("font_color", GOLD)
	_boss_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	_boss_label.add_theme_constant_override("outline_size", 8)
	_boss_banner.add_child(_boss_label)


func _check_boss_encounter() -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_player):
		return
	if _player.get("is_dead") or _is_indoor():
		return
	var ppos := _player.global_position
	for enemy in _tracked_enemies:
		if not is_instance_valid(enemy) or not enemy.is_visible_in_tree():
			continue
		if not bool(enemy.get("boss")):
			continue
		var hp_val: Variant = enemy.get("health")
		if hp_val != null and int(hp_val) <= 0:
			continue
		var id := enemy.get_instance_id()
		var bpos := enemy.global_position
		if not _same_zone(ppos, bpos) or absf(ppos.y - bpos.y) > 4.5:
			continue
		var detect_var: Variant = enemy.get("detect_range")
		var trigger_dist := maxf((float(detect_var) if detect_var != null else 6.5) + 2.5, 8.5)
		var flat_dist := Vector2(ppos.x - bpos.x, ppos.z - bpos.z).length()
		if flat_dist <= trigger_dist:
			_hud_boss = enemy
			if not _seen_bosses.has(id):
				_start_boss_cinematic(enemy)
			return


func _start_boss_cinematic(boss: CharacterBody3D) -> void:
	_seen_bosses[boss.get_instance_id()] = true
	_cine_boss = boss
	_cine_skipping = false
	_cine_state = CineState.APPROACH
	_cine_elapsed = 0.0
	_cine_duration = CINE_APPROACH_TIME

	var parent_node := _camera.get_parent()
	_cam_uses_rig = parent_node is Node3D and parent_node.name == "CameraRig"
	_saved_local_transform = _camera.transform
	_saved_global_basis = _camera.global_basis
	_saved_fov = _camera.fov
	_saved_near = _camera.near
	_saved_far = _camera.far

	var base := _current_gameplay_camera_transform()
	_shot_target = boss.global_position + Vector3.UP * 1.15
	var cam_back := base.basis.z.normalized()
	var cam_right := base.basis.x.normalized()
	var desired_dir := (cam_back + cam_right * 0.24).normalized()
	var dist := 7.8
	var desired_pos := _shot_target + desired_dir * dist + Vector3.UP * 1.25
	# Tránh camera đâm vào tường hang/vách đá.
	var space := _player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(_shot_target, desired_pos, 1)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():
		var hit_dist := _shot_target.distance_to(hit.position)
		dist = maxf(3.8, hit_dist - 0.65)
		desired_pos = _shot_target + desired_dir * dist + Vector3.UP * 1.15

	var end_pos := _shot_target.lerp(desired_pos, 0.90)
	_shot_start = _look_transform(desired_pos, _shot_target)
	_shot_end = _look_transform(end_pos, _shot_target)
	_shot_fov = maxf(14.5, _saved_fov * 0.78)

	var title_var: Variant = boss.get("title")
	_boss_label.text = str(title_var) if title_var != null else "Boss"
	_freeze_actors_for_cinematic()
	_player.velocity = Vector3.ZERO


func _look_transform(from: Vector3, target: Vector3) -> Transform3D:
	var dir := target - from
	if dir.length_squared() < 0.001:
		return Transform3D(Basis.IDENTITY, from)
	return Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), from)


func _current_gameplay_camera_transform() -> Transform3D:
	if not is_instance_valid(_camera):
		return Transform3D.IDENTITY
	if _cam_uses_rig:
		var rig := _camera.get_parent() as Node3D
		return rig.global_transform * _saved_local_transform
	# Map như New Delsta ghi camera.global_position mỗi frame nhưng không ghi lại rotation.
	return Transform3D(_saved_global_basis, _camera.global_position)


func _freeze_actors_for_cinematic() -> void:
	_frozen_nodes.clear()
	var targets: Array[Node] = [_player]
	if is_instance_valid(_cine_boss):
		targets.append(_cine_boss)
	for enemy in _tracked_enemies:
		if is_instance_valid(enemy) and enemy != _cine_boss:
			if enemy.global_position.distance_to(_player.global_position) <= 13.0:
				targets.append(enemy)
	for node in targets:
		if is_instance_valid(node) and node.is_physics_processing():
			node.set_physics_process(false)
			_frozen_nodes.append(node)


func _unfreeze_actors() -> void:
	for node in _frozen_nodes:
		if is_instance_valid(node):
			node.set_physics_process(true)
	_frozen_nodes.clear()


func _skip_boss_cinematic() -> void:
	if _cine_state == CineState.NONE or _cine_state == CineState.RETURN:
		return
	_cine_skipping = true
	_return_start = _camera.global_transform
	_return_start_fov = _camera.fov
	_cine_state = CineState.RETURN
	_cine_elapsed = 0.0
	_cine_duration = CINE_SKIP_RETURN_TIME


func _update_boss_cinematic(delta: float) -> void:
	if not is_instance_valid(_camera):
		_finish_boss_cinematic()
		return
	if _player.get("is_dead"):
		_finish_boss_cinematic()
		return
	if _cine_state != CineState.RETURN and (not is_instance_valid(_cine_boss) or int(_cine_boss.get("health")) <= 0):
		_skip_boss_cinematic()

	var base := _current_gameplay_camera_transform()
	_cine_elapsed += delta
	var t := clampf(_cine_elapsed / maxf(_cine_duration, 0.001), 0.0, 1.0)
	var ease_t := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

	match _cine_state:
		CineState.APPROACH:
			_cine_weight = ease_t
			_camera.global_transform = base.interpolate_with(_shot_start, ease_t)
			_camera.fov = lerpf(_saved_fov, _shot_fov, ease_t * 0.6)
			_update_focus_target(_player.global_position.lerp(_shot_target, ease_t))
			if t >= 1.0:
				_cine_state = CineState.HOLD
				_cine_elapsed = 0.0
				_cine_duration = CINE_HOLD_TIME
		CineState.HOLD:
			_cine_weight = 1.0
			_camera.global_transform = _shot_start.interpolate_with(_shot_end, ease_t)
			_camera.fov = lerpf(lerpf(_saved_fov, _shot_fov, 0.6), _shot_fov, ease_t)
			_update_focus_target(_shot_target)
			if t >= 1.0:
				_return_start = _camera.global_transform
				_return_start_fov = _camera.fov
				_cine_state = CineState.RETURN
				_cine_elapsed = 0.0
				_cine_duration = CINE_RETURN_TIME
		CineState.RETURN:
			_cine_weight = 1.0 - ease_t
			_camera.global_transform = _return_start.interpolate_with(base, ease_t)
			_camera.fov = lerpf(_return_start_fov, _saved_fov, ease_t)
			_update_focus_target(_shot_target.lerp(_player.global_position, ease_t))
			if t >= 1.0:
				_finish_boss_cinematic()


func _update_focus_target(world_point: Vector3) -> void:
	if not is_instance_valid(_post_rect) or not (_post_rect.material is ShaderMaterial):
		return
	var mat := _post_rect.material as ShaderMaterial
	if _camera.is_position_behind(world_point):
		return
	var center := _camera.unproject_position(world_point) / get_viewport().get_visible_rect().size
	mat.set_shader_parameter("sharp_focus", Vector4(center.x, center.y, 0.09, 0.14))


func _restore_camera_immediately() -> void:
	if not is_instance_valid(_camera):
		return
	if _cam_uses_rig:
		_camera.transform = _saved_local_transform
	else:
		_camera.global_basis = _saved_global_basis
	_camera.fov = _saved_fov
	_camera.near = _saved_near
	_camera.far = _saved_far


func _finish_boss_cinematic() -> void:
	_restore_camera_immediately()
	_unfreeze_actors()
	_cine_boss = null
	_cine_state = CineState.NONE
	_cine_weight = 0.0
	_cine_skipping = false


func _update_boss_ui() -> void:
	if not is_instance_valid(_cine_layer):
		return
	_cine_layer.visible = _cine_state != CineState.NONE or _ultimate_left > 0
	if not _cine_layer.visible:
		return
	var bar_h := LETTERBOX_HEIGHT * maxf(_cine_weight, 0.6 * sin(PI * _ultimate_left / 0.65))
	_letterbox_top.offset_bottom = bar_h
	_letterbox_bottom.offset_top = -bar_h
	var banner_alpha := 0.0
	if _cine_state == CineState.HOLD:
		banner_alpha = 1.0
	elif _cine_state == CineState.APPROACH:
		banner_alpha = smoothstep(0.35, 0.95, _cine_weight)
	elif _cine_state == CineState.RETURN and not _cine_skipping:
		banner_alpha = smoothstep(0.25, 0.85, _cine_weight)
	_boss_banner.modulate.a = banner_alpha


# ==============================================================================
# 4. ÁNH SÁNG HD2D
# ==============================================================================

func _setup_hd2d_nodes() -> void:
	# 1 đèn viền / đèn lồng nhẹ chỉ chiếu layer 2 (sprite nhân vật), không đổ bóng.
	_rim_light = OmniLight3D.new()
	_rim_light.name = "HD2DRimLight"
	_rim_light.light_cull_mask = 2
	_rim_light.shadow_enabled = false
	_rim_light.omni_range = 4.2
	_rim_light.omni_attenuation = 1.15
	_rim_light.light_energy = 0.35
	_rim_light.top_level = true
	_rim_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_rim_light)

	# 1 hệ hạt nhỏ dùng chung cho đom đóm đêm / tro hang / bông tuyết.
	_ambient_mat = StandardMaterial3D.new()
	_ambient_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ambient_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ambient_mat.albedo_color = Color(1.0, 0.92, 0.65, 0.72)
	var mote := SphereMesh.new()
	mote.radius = 0.032
	mote.height = 0.064
	mote.radial_segments = 4
	mote.rings = 2
	mote.material = _ambient_mat

	_ambient_particles = CPUParticles3D.new()
	_ambient_particles.name = "HD2DMotes"
	_ambient_particles.top_level = true
	_ambient_particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ambient_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ambient_particles.emitting = false
	_ambient_particles.amount = 36
	_ambient_particles.lifetime = 3.2
	_ambient_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ambient_particles.emission_box_extents = Vector3(8.5, 2.8, 7.5)
	_ambient_particles.spread = 35.0
	_ambient_particles.initial_velocity_min = 0.15
	_ambient_particles.initial_velocity_max = 0.45
	_ambient_particles.mesh = mote
	add_child(_ambient_particles)


func _setup_hd2d_overlay_if_needed() -> void:
	if is_instance_valid(_hd2d_overlay_layer):
		_hd2d_overlay_layer.queue_free()
		_hd2d_overlay_layer = null
		_hd2d_overlay_mat = null
	# Không thêm overlay trùng lên scene đã có hd2d_post.gdshader.
	if is_instance_valid(_post_rect):
		return
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec4 tint_color : source_color = vec4(1.0, 0.88, 0.72, 1.0);
uniform float tint_strength = 0.05;
uniform float vignette_strength = 0.16;
uniform float leak_strength = 0.08;

void fragment() {
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.45, 0.98, length(centered * vec2(1.05, 1.24)));
	float leak = pow(clamp(1.0 - distance(SCREEN_UV, vec2(0.88, 0.08)) * 1.15, 0.0, 1.0), 2.0);
	vec3 col = mix(vec3(0.03, 0.04, 0.07), tint_color.rgb, clamp(leak * 1.4, 0.0, 1.0));
	float alpha = clamp(vig * vignette_strength + leak * leak_strength + tint_strength * 0.35, 0.0, 0.34);
	COLOR = vec4(col, alpha);
}
"""
	_hd2d_overlay_mat = ShaderMaterial.new()
	_hd2d_overlay_mat.shader = shader
	_hd2d_overlay_layer = CanvasLayer.new()
	_hd2d_overlay_layer.name = "HD2DAtmosphereLayer"
	# Ở main.tscn, Interface nằm ở layer 1 nên đặt overlay dưới layer 1.
	_hd2d_overlay_layer.layer = 0 if _is_temple() else 1
	add_child(_hd2d_overlay_layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.material = _hd2d_overlay_mat
	_hd2d_overlay_layer.add_child(rect)


func _tune_environment_once() -> void:
	if _env_tuned or not is_instance_valid(_world_env) or _world_env.environment == null:
		return
	_env_tuned = true
	# city.tscn và main.tscn đã có cấu hình ánh sáng/hậu kỳ hoàn chỉnh, giữ nguyên để tránh xung đột.
	if _is_city_old() or _is_temple():
		return
	var env := _world_env.environment
	_saved_env_values = {
		"tonemap_mode": env.tonemap_mode,
		"tonemap_exposure": env.tonemap_exposure,
		"glow_enabled": env.glow_enabled,
		"glow_intensity": env.glow_intensity,
		"glow_bloom": env.glow_bloom,
		"glow_hdr_threshold": env.glow_hdr_threshold,
		"adjustment_enabled": env.adjustment_enabled,
		"adjustment_contrast": env.adjustment_contrast,
		"adjustment_saturation": env.adjustment_saturation,
	}
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.96
	env.glow_enabled = true
	env.glow_intensity = 0.44
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.05

	if is_instance_valid(_sun):
		_saved_sun_values = {
			"directional_shadow_mode": _sun.directional_shadow_mode,
			"directional_shadow_split_1": _sun.directional_shadow_split_1,
			"shadow_blur": _sun.shadow_blur,
			"shadow_opacity": _sun.shadow_opacity,
		}
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_split_1 = 0.45
		_sun.shadow_blur = 1.8
		_sun.shadow_opacity = 0.82


func _restore_scene_tuning() -> void:
	if is_instance_valid(_world_env) and _world_env.environment != null and not _saved_env_values.is_empty():
		var env := _world_env.environment
		for key: String in _saved_env_values:
			env.set(key, _saved_env_values[key])
	_saved_env_values.clear()
	if is_instance_valid(_sun) and not _saved_sun_values.is_empty():
		for key: String in _saved_sun_values:
			_sun.set(key, _saved_sun_values[key])
	_saved_sun_values.clear()
	if is_instance_valid(_post_rect) and _post_rect.material is ShaderMaterial and not _saved_post_values.is_empty():
		var mat := _post_rect.material as ShaderMaterial
		for key: String in _saved_post_values:
			mat.set_shader_parameter(key, _saved_post_values[key])
	_saved_post_values.clear()


func _update_hd2d_lighting(_delta: float, loading: bool) -> void:
	var pos := _player.get_global_transform_interpolated().origin
	var hour := WorldClock.hour
	var elevation := sin((hour - 6.0) * PI / 12.0)
	var daylight := smoothstep(-0.15, 0.28, elevation)
	var golden := clampf(1.0 - absf(elevation - 0.12) / 0.28, 0.0, 1.0)
	var in_snow := _is_in_snow(pos)
	var in_cave := _is_in_cave()
	var indoor := _is_indoor() or (_is_silverwood() and pos.x >= 520)

	# 1. Cập nhật đèn viền nhân vật (chỉ layer 2).
	var rim_back := Vector3(0.45, 1.9, -1.15)
	if is_instance_valid(_camera):
		rim_back = -_camera.global_basis.z.normalized() * 1.15 + _camera.global_basis.x.normalized() * 0.45 + Vector3.UP * 1.75
	_rim_light.global_position = pos + rim_back
	var flicker := 1.0 + 0.06 * sin(_ui_time * 3.1)
	if in_snow:
		_rim_light.light_color = Color(0.76, 0.90, 1.0)
		_rim_light.light_energy = 0.50
	elif in_cave or _is_temple():
		_rim_light.light_color = Color(1.0, 0.64, 0.34)
		_rim_light.light_energy = 0.42 * flicker
	elif indoor:
		_rim_light.light_color = Color(1.0, 0.78, 0.50)
		_rim_light.light_energy = 0.34 * flicker
	else:
		var warm := Color(1.0, 0.80, 0.52).lerp(Color(1.0, 0.62, 0.34), golden)
		var night_lantern := Color(1.0, 0.68, 0.38)
		_rim_light.light_color = night_lantern.lerp(warm, daylight)
		_rim_light.light_energy = lerpf(0.48 * flicker, 0.36 + golden * 0.14, daylight)
	if _is_city_old() or _is_temple():
		_rim_light.light_energy *= 0.65

	# 2. Hạt không khí HD2D (tuyết / tro hang / than hồng / đom đóm đêm).
	var next_mode := &"off"
	var dust := false
	var ruins := false
	if _is_silverwood() and not indoor:
		var region: String = _scene.frontier.area()
		dust = region == _scene.frontier.SANDS
		ruins = region == _scene.frontier.RUINS
	if not loading:
		if in_snow:
			next_mode = &"snow"
		elif dust:
			next_mode = &"sand"
		elif ruins:
			next_mode = &"mist"
		elif _is_silverwood() and daylight > 0.35 and pos.x < -3.0:
			next_mode = &"pollen"
		elif in_cave:
			next_mode = &"cave"
		elif _is_temple():
			next_mode = &"ember"
		elif not indoor and daylight < 0.35 and _get_wetness() < 0.35 and not _is_city_new():
			next_mode = &"firefly"
		elif _is_city_new() and not indoor and daylight < 0.25 and _get_wetness() < 0.2:
			next_mode = &"firefly"
	if next_mode != _ambient_mode:
		_apply_ambient_mode(next_mode)
	if dust:
		var gust := 0.5 + 0.5 * sin(_ui_time * 0.8)
		_ambient_particles.gravity.x = 1.0 + gust * 4.0
	_ambient_particles.global_position = pos + Vector3(0.0, 3.0 if next_mode == &"snow" else 1.35, 0.0)

	# 3. Overlay màu nhẹ hoặc điều chỉnh sắc vùng tuyết cho Post/Focus có sẵn.
	if is_instance_valid(_hd2d_overlay_mat):
		var tint := Color(0.55, 0.70, 0.96).lerp(Color(1.0, 0.92, 0.74).lerp(Color(1.0, 0.68, 0.42), golden), daylight)
		if _is_temple():
			tint = Color(1.0, 0.60, 0.32)
		var boss_boost := 0.08 * _cine_weight
		_hd2d_overlay_mat.set_shader_parameter("tint_color", tint)
		_hd2d_overlay_mat.set_shader_parameter("tint_strength", 0.05 if not indoor else 0.03)
		_hd2d_overlay_mat.set_shader_parameter("vignette_strength", (0.15 if not indoor else 0.20) + boss_boost)
		_hd2d_overlay_mat.set_shader_parameter("leak_strength", (0.04 + golden * 0.08 + daylight * 0.04) if not indoor else 0.02)
	elif _is_silverwood() and is_instance_valid(_post_rect) and _post_rect.material is ShaderMaterial:
		var mat := _post_rect.material as ShaderMaterial
		if _saved_post_values.is_empty():
			var st: Variant = mat.get_shader_parameter("shadow_tint")
			var ht: Variant = mat.get_shader_parameter("highlight_tint")
			var vs: Variant = mat.get_shader_parameter("vignette_strength")
			var bs: Variant = mat.get_shader_parameter("bloom_strength")
			_saved_post_values = {
				"shadow_tint": st if st != null else Vector3(0.10, 0.12, 0.22),
				"highlight_tint": ht if ht != null else Vector3(1.04, 0.96, 0.84),
				"vignette_strength": vs if vs != null else 0.22,
				"bloom_strength": bs if bs != null else 0.18,
			}
		if in_snow:
			mat.set_shader_parameter("shadow_tint", Vector3(0.10, 0.17, 0.28))
			mat.set_shader_parameter("highlight_tint", Vector3(0.95, 1.0, 1.08))
		elif in_cave:
			mat.set_shader_parameter("shadow_tint", Vector3(0.08, 0.07, 0.14))
			mat.set_shader_parameter("highlight_tint", Vector3(1.08, 0.90, 0.72))
		else:
			mat.set_shader_parameter("shadow_tint", Vector3(0.08, 0.11, 0.20))
			mat.set_shader_parameter("highlight_tint", Vector3(1.04 + golden * 0.05, 0.96, 0.84 - golden * 0.05))
		mat.set_shader_parameter("vignette_strength", 0.22 + 0.10 * _cine_weight)
		mat.set_shader_parameter("bloom_strength", lerpf(0.24, 0.16, daylight) if not in_snow else 0.20)


func _apply_ambient_mode(mode: StringName) -> void:
	_ambient_mode = mode
	_ambient_particles.visible = mode != &"off"
	if mode == &"off":
		_ambient_particles.emitting = false
		return
	_ambient_particles.amount = 150 if mode == &"sand" else (95 if mode == &"snow" else 36)
	_ambient_particles.spread = 9 if mode == &"sand" else 35
	match mode:
		&"sand":
			_ambient_mat.albedo_color = Color("ffc17eae")
			_ambient_particles.emission_box_extents = Vector3(14, 1.3, 8)
			_ambient_particles.direction = Vector3(1, 0.04, 0.15)
			_ambient_particles.gravity = Vector3(2, -0.12, 0)
			_ambient_particles.initial_velocity_min = 3
			_ambient_particles.initial_velocity_max = 6
			_ambient_particles.lifetime = 2.3
		&"mist", &"pollen":
			_ambient_mat.albedo_color = Color("bbcaff9a") if mode == &"mist" else Color("ffe3a1b0")
			_ambient_particles.emission_box_extents = Vector3(10, 2, 8)
			_ambient_particles.direction = Vector3(-1, 0.4, 0.2)
			_ambient_particles.gravity = Vector3(-0.15, 0.04, 0)
			_ambient_particles.initial_velocity_min = 0.25
			_ambient_particles.initial_velocity_max = 0.65
			_ambient_particles.lifetime = 4
		&"snow":
			_ambient_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.85)
			_ambient_particles.emission_box_extents = Vector3(11.0, 2.2, 9.0)
			_ambient_particles.direction = Vector3(-0.35, -1.0, 0.15)
			_ambient_particles.gravity = Vector3(-0.2, -1.1, 0.0)
			_ambient_particles.initial_velocity_min = 0.85
			_ambient_particles.initial_velocity_max = 1.65
			_ambient_particles.lifetime = 3.8
		&"cave":
			_ambient_mat.albedo_color = Color(0.55, 0.84, 1.0, 0.62)
			_ambient_particles.emission_box_extents = Vector3(8.5, 2.4, 7.0)
			_ambient_particles.direction = Vector3(0.0, 1.0, 0.0)
			_ambient_particles.gravity = Vector3(0.0, 0.08, 0.0)
			_ambient_particles.initial_velocity_min = 0.12
			_ambient_particles.initial_velocity_max = 0.35
			_ambient_particles.lifetime = 3.4
		&"ember":
			_ambient_mat.albedo_color = Color(1.0, 0.56, 0.24, 0.78)
			_ambient_particles.emission_box_extents = Vector3(7.5, 1.6, 7.5)
			_ambient_particles.direction = Vector3(0.0, 1.0, 0.0)
			_ambient_particles.gravity = Vector3(0.0, 0.35, 0.0)
			_ambient_particles.initial_velocity_min = 0.25
			_ambient_particles.initial_velocity_max = 0.75
			_ambient_particles.lifetime = 2.6
		&"firefly":
			_ambient_mat.albedo_color = Color(1.0, 0.88, 0.45, 0.74)
			_ambient_particles.emission_box_extents = Vector3(9.0, 1.8, 7.5)
			_ambient_particles.direction = Vector3(0.2, 0.3, 0.1)
			_ambient_particles.gravity = Vector3(0.0, 0.04, 0.0)
			_ambient_particles.initial_velocity_min = 0.15
			_ambient_particles.initial_velocity_max = 0.42
			_ambient_particles.lifetime = 3.2
	_ambient_particles.restart()
	_ambient_particles.emitting = true
