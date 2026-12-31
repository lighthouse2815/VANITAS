extends Node3D
## Main city, using the approved source layout and VANITAS controls.

const EXPLORATION_CAMERA = preload("res://scripts/game_camera.gd")
const PLAYER_SCENE = preload("res://scenes/player.tscn")
const Resident = preload("res://scripts/city_resident.gd")
const CAMERA_YAW := -PI * 0.5
# X/Z outline of the supported streets. Roofs and distant scenery extend past it.
const STREET_EDGE := [
	Vector2(-54.5, -5), Vector2(-30.3, -5), Vector2(-30.3, 7), Vector2(-33, 7),
	Vector2(-33, 15), Vector2(-25, 15), Vector2(-25, 13), Vector2(15, 13),
	Vector2(15, 2), Vector2(21, 2), Vector2(21, 11), Vector2(30, 11),
	Vector2(30, 23.5), Vector2(32.5, 23.5), Vector2(32.5, 21.5), Vector2(44, 21.5),
	Vector2(44, 34), Vector2(32.5, 34), Vector2(32.5, 32), Vector2(30, 32),
	Vector2(30, 48), Vector2(24, 48), Vector2(24, 72), Vector2(16, 72),
	Vector2(16, 96), Vector2(-8, 96), Vector2(-8, 70), Vector2(-20, 70),
	Vector2(-20, 73), Vector2(-31.5, 73), Vector2(-31.5, 70), Vector2(-42, 70),
	Vector2(-42, 71), Vector2(-44, 71), Vector2(-44, 70), Vector2(-55, 70),
	Vector2(-55, 67.5), Vector2(-56, 67.5), Vector2(-56, 31.5), Vector2(-63, 31.5),
	Vector2(-63, 18), Vector2(-54.5, 18),
]
# VANITAS destinations use the walkable side of each gate.
const TEMPLE_GATE := Rect2(37.0, 26.0, 7.0, 3.5)
const CLOSED_ROADS := [
	Rect2(-56, 52, 3, 12), Rect2(-39, -5, 6, 3), Rect2(-25, 13, 5, 3),
	Rect2(15, 2, 6, 3), Rect2(21, 58, 3, 5),
]
static var temple_return_position := Vector3.INF

@onready var map: Node3D = $Map
@onready var camera: Camera3D = $Camera3D
@onready var loading: Control = $Interface/Loading
@onready var loading_label: Label = $Interface/Loading/Message
@onready var hud: Control = $Interface/HUD
@onready var status: Label = $Interface/HUD/Content/Status

var residents: Array[Resident] = []
var speaker: Resident
var line_index := 0
@onready var dialogue: Label = $Interface/Dialogue/Line

var player: CharacterBody3D
var _player_model: Node3D
var spawn_position := Vector3.ZERO
var _safe_position := Vector3.ZERO
var _footprints: Array[Vector3] = []
var _floor_height := 0.0
var _previous_floor_height := 0.0
var _safe_elapsed := 0.0
var _changing_scene := false


func _ready() -> void:
	# Read floor state after movement; the camera follows the rendered player in _process.
	process_physics_priority = 100
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var yaw := Basis(Vector3.UP, CAMERA_YAW)
	camera.basis = yaw * Basis(Vector3.RIGHT, deg_to_rad(EXPLORATION_CAMERA.PITCH_DEGREES))
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(EXPLORATION_CAMERA.HORIZONTAL_FOV) * 0.5) / EXPLORATION_CAMERA.ASPECT_RATIO))
	map.loading_progress.connect(_show_loading_progress)
	if not await map.load_map("res://assets/data/octopath_city.json", true):
		loading_label.text = "Không thể tải thành phố.\nEsc · Thoát"
		return
	if not map.data.has("spawn"):
		loading_label.text = "Không tìm thấy điểm xuất phát.\nEsc · Thoát"
		return
	_build_street_edge()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var start: Vector3 = map.component_transform(int(map.data.spawn)).origin
	var floor_hit := _find_floor(start)
	if floor_hit.is_empty():
		loading_label.text = "Không tìm thấy sàn tại điểm xuất phát.\nEsc · Thoát"
		return
	spawn_position = floor_hit.position + Vector3.UP * 0.1
	_safe_position = spawn_position
	if temple_return_position.is_finite():
		var return_hit := _find_floor(temple_return_position)
		if not return_hit.is_empty():
			_safe_position = return_hit.position + Vector3.UP * 0.1
		temple_return_position = Vector3.INF
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.camera = camera
	player.max_step_height = 0.35
	player.floor_snap_length = player.max_step_height
	player.position = _safe_position
	_footprints.append(_safe_position)
	var health: Control = player.get_node("HealthHUD/Health")
	health.anchor_top = 1.0
	health.anchor_bottom = 1.0
	health.offset_top = -90.0
	health.offset_bottom = -38.0
	_populate_streets()
	add_child(player)
	_player_model = player.get_node("Model")
	player.get_global_transform_interpolated()
	_floor_height = player.position.y
	_snap_camera()
	loading.hide()
	hud.show()
	print("CITY_READY models=", map.data.models.size(), " spawn=", player.position)


func _populate_streets() -> void:
	_add_resident("2210_CtyYf001_Fml", Vector3(-23, 2.8, 23.5), "Mira · Người bán hoa", [
		"Hôm nay cô cũng mang hoa lên Đền Tro à?",
		"Lạ thật. Sáng nào tôi cũng thấy một bó hoa mới trước cổng, dù đền đã đóng cửa cả năm."])
	_add_resident("2200_CtyYm001_Mle", Vector3(-27, 2.8, 28), "Tân · Người đưa thư", [
		"Tôi có một lá thư gửi cho người giữ đền. Cô có gặp ông ấy thì nhắn ông ghé qua nhé."], 5, 1.5)
	_add_resident("6008_Cat_A", Vector3(-23.5, 2.8, 22.5), "Mèo mướp", ["Meo…", "Nó dụi đầu vào vỏ kiếm rồi lại ngáp dài."])
	_add_resident("2240_CtySm001_Mle", Vector3(-21, 2.8, 29), "Ông thợ đồng hồ", [
		"Đồng hồ nhà tôi cứ đến nửa đêm là ngừng chạy. Cả ba chiếc cùng một lúc."])
	_add_resident("2260_CtyCm001_Cld", Vector3(-19, 2.8, 26), "Sóc", [
		"Chị thấy con mèo của em đâu không? Nó thích ngủ cạnh cô bán hoa lắm!"], 3, 1.8)
	_add_resident("2250_CtySf001_Fml", Vector3(13, 4, 25), "Bà bán trà", [
		"Ngồi nghỉ một chút đi, con. Qua mấy bậc thang này ai cũng thở dốc."], 2, 0.65)
	_add_resident("2840_KenKuSoldier_Mle", Vector3(20, 4, 28), "Lính tuần thành", [
		"Cứ theo trục giữa quảng trường là tới Đền Tro.",
		"Nếu nghe tiếng chuông sau lưng, cứ đi tiếp. Đừng quay lại."], 4, 1.15)


func _add_resident(folder: String, point: Vector3, title: String, lines: PackedStringArray,
		radius := 0.0, speed := 0.0) -> void:
	var hit := _find_floor(point)
	if hit.is_empty():
		push_warning("Không tìm thấy mặt đường cho " + title)
		return
	var resident := Resident.new()
	resident.position = hit.position
	resident.title = title
	resident.lines = lines
	resident.setup(folder, radius, speed)
	add_child(resident)
	residents.append(resident)


func _nearby() -> Resident:
	var closest: Resident
	var distance := 2.0
	for resident in residents:
		var gap := player.position.distance_to(resident.position)
		if gap < distance:
			closest = resident
			distance = gap
	return closest


func _end_dialogue() -> void:
	if speaker:
		speaker.talking = false
		speaker = null
		dialogue.get_parent().hide()


func _interact() -> void:
	if speaker:
		line_index += 1
		if line_index >= speaker.lines.size():
			_end_dialogue()
			return
	else:
		speaker = _nearby()
		if not speaker:
			_travel_to_temple()
			return
		speaker.talking = true
		line_index = 0
	dialogue.text = speaker.title + "\n" + speaker.lines[line_index]
	dialogue.get_parent().show()


func _build_street_edge() -> void:
	var walls := StaticBody3D.new()
	walls.name = "StreetEdge"
	add_child(walls)
	for i in STREET_EDGE.size():
		var a: Vector2 = STREET_EDGE[i - 1]
		var b: Vector2 = STREET_EDGE[i]
		var center := (a + b) * 0.5
		var size := (b - a).abs()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x + 0.4, 40.0, size.y + 0.4)
		var collider := CollisionShape3D.new()
		collider.shape = box
		collider.position = Vector3(center.x, 5.0, center.y)
		walls.add_child(collider)


func _show_loading_progress(loaded: int, total: int) -> void:
	loading_label.text = "Đang tải thành phố… %d%%" % roundi(100.0 * loaded / maxi(total, 1))


func _find_floor(point: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point - Vector3.UP * 30.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y < cos(player.floor_max_angle if is_instance_valid(player) else PI / 4.0):
		return {}
	return hit


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if player.global_position.y < map.bounds.position.y - 4.0:
		_restore_player(_safe_position)
		return
	_previous_floor_height = _floor_height
	var point := Vector2(player.position.x, player.position.z)
	if TEMPLE_GATE.has_point(point) and point.x >= 40.0 and _can_travel():
		_travel_to_temple()
		return
	if player.is_on_floor():
		if not player.get("is_jumping"):
			# Ground detail must not become a sequence of hard jumps in the camera target.
			_floor_height = lerpf(_floor_height, _player_model.global_position.y, 1.0 - exp(-6.0 * delta))
		_safe_elapsed += delta
		if _safe_elapsed >= 0.5 and not player.get("is_jumping") and not player.get("is_rolling"):
			var ground: RayCast3D = player.get_node("GroundProbe")
			if ground.is_colliding() and ground.get_collision_normal().y >= cos(player.floor_max_angle):
				_safe_position = player.global_position + Vector3.UP * 0.05
				if _footprints.is_empty() or _footprints.back().distance_to(_safe_position) >= 2.0:
					_footprints.append(_safe_position)
					if _footprints.size() > 12:
						_footprints.pop_front()
			_safe_elapsed = 0.0
	else:
		_safe_elapsed = 0.0


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var follow := player.get_global_transform_interpolated().origin
	follow.y = lerpf(_previous_floor_height, _floor_height, Engine.get_physics_interpolation_fraction())
	camera.global_position = _camera_position(follow)
	if speaker and (not _can_travel() or player.position.distance_to(speaker.position) > 2.5):
		_end_dialogue()
	if speaker:
		status.text = "E · Tiếp tục" if line_index + 1 < speaker.lines.size() else "E · Kết thúc"
		return
	var nearby := _nearby()
	if nearby and _can_travel():
		status.text = "E · Trò chuyện với " + nearby.title
		return
	var point := Vector2(follow.x, follow.z)
	if TEMPLE_GATE.has_point(point):
		status.text = "Đi tiếp qua cổng để vào Đền Tro"
		return
	for road: Rect2 in CLOSED_ROADS:
		if road.has_point(point):
			status.text = "Lối này chưa mở"
			return
	var cooldown: Timer = player.get_node("RollCooldown")
	status.text = "Đang lăn" if player.get("is_rolling") else (
		"Lăn · hồi %.1f s" % cooldown.time_left if not cooldown.is_stopped() else "Lăn · sẵn sàng")


func _camera_position(follow: Vector3) -> Vector3:
	# Stop tracking before the player reaches the outermost visible paving.
	var left := minf(19.0, follow.z + 8.0)
	var right := maxf(61.0, follow.z - 9.0)
	follow.x = clampf(follow.x, -56.0, 35.0)
	follow.z = clampf(follow.z, left, right)
	return follow + Basis(Vector3.UP, CAMERA_YAW) * EXPLORATION_CAMERA.FOLLOW_OFFSET


func _snap_camera() -> void:
	_previous_floor_height = _floor_height
	camera.global_position = _camera_position(Vector3(player.global_position.x, _floor_height, player.global_position.z))
	camera.reset_physics_interpolation()


func _restore_player(point: Vector3) -> void:
	_end_dialogue()
	player.call("reset_movement")
	player.global_position = point
	player.reset_physics_interpolation()
	_floor_height = point.y
	_safe_elapsed = 0.0
	_snap_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit_game"):
		get_tree().quit()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(player) and not player.get("is_dead"):
		if event.is_action_pressed("reset_player"):
			_safe_position = spawn_position
			if event is InputEventKey and event.shift_pressed:
				# Skip recent points in the same tight corner, even after standing still.
				while not _footprints.is_empty():
					var point: Vector3 = _footprints.pop_back()
					if point.distance_to(player.global_position) >= 3.0:
						_safe_position = point
						break
			else:
				_footprints.clear()
			_restore_player(_safe_position)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") and _can_travel():
			_interact()
			get_viewport().set_input_as_handled()


func _can_travel() -> bool:
	return not _changing_scene and player.is_on_floor() and not player.get("is_dead") \
		and not player.get("is_rolling") and not player.get_node("AttackAnimation").is_playing()


func _travel_to_temple() -> void:
	_changing_scene = true
	var point := player.global_position
	if TEMPLE_GATE.has_point(Vector2(point.x, point.z)):
		point = Vector3(36.0, point.y, 27.5)
	var floor_hit := _find_floor(point)
	temple_return_position = floor_hit.position + Vector3.UP * 0.1 if not floor_hit.is_empty() else _safe_position
	_enter_temple.call_deferred()


func _enter_temple() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		_changing_scene = false
		temple_return_position = Vector3.INF
		status.text = "Không thể đến Đền Tro"
		push_error("Không thể vào đền: " + error_string(error))
