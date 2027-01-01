extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var camera_rig: Node3D = $CameraRig
@onready var gate: Area3D = $TempleGate
@onready var gate_hint: Label = $Interface/HUD/GateHint
@onready var clock_label: Label = $Interface/HUD/Clock
@onready var roll_status: Label = $Interface/HUD/RollStatus
@onready var roll_cooldown: Timer = $Player/RollCooldown

static var returning_from_temple: bool = false

var _changing_scene: bool = false
var _camera_floor_height: float = 0.0


func _ready() -> void:
	camera_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.get_global_transform_interpolated()
	if returning_from_temple:
		returning_from_temple = false
		GameMenu.pending_save = {}
		player.global_position = $TempleReturn.global_position
		player.reset_physics_interpolation()
		_camera_floor_height = player.position.y
		camera_rig.position = player.position + Vector3.UP * 0.8


func _process(delta: float) -> void:
	if player.position.y < -5.0:
		_reset_player()
	var follow := to_local(player.get_global_transform_interpolated().origin)
	if player.is_on_floor():
		_camera_floor_height = follow.y
	var destination := Vector3(clampf(follow.x, -105.0, 105.0), 0.8 + _camera_floor_height, clampf(follow.z, -110.0, 105.0))
	camera_rig.position = camera_rig.position.lerp(destination, 1.0 - exp(-8.0 * delta))
	gate_hint.visible = gate.overlaps_body(player)
	var minute := int(WorldClock.hour * 60.0)
	clock_label.text = "%02d:%02d · %s" % [minute / 60, minute % 60, "Dừng giờ" if WorldClock.paused else "Ngày / đêm"]
	roll_status.text = "Ctrl · Đang lăn" if player.get("is_rolling") else (
		"Ctrl · Hồi %.1f s" % roll_cooldown.time_left if not roll_cooldown.is_stopped() else "Ctrl · Lăn né sẵn sàng"
	)


func _unhandled_input(event: InputEvent) -> void:
	if player.get("is_dead") and not event.is_action_pressed("quit_game"):
		return
	if event.is_action_pressed("interact") and gate.overlaps_body(player) and not _changing_scene:
		_changing_scene = true
		get_viewport().set_input_as_handled()
		_enter_temple.call_deferred()
	elif event.is_action_pressed("reset_player"):
		_reset_player()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quit_game"):
		get_tree().quit()


func _reset_player() -> void:
	player.call("reset_movement")
	player.position = Vector3(0, 0.05, 7)
	player.reset_physics_interpolation()
	_camera_floor_height = 0.0
	camera_rig.position = Vector3(0, 0.8, 7)


func _enter_temple() -> void:
	GameMenu.remember_temple_entry(self)
	var error := GameMenu.travel_to_area("Đền Tro", GameMenu.temple_entry.health)
	if error != OK:
		GameMenu.temple_entry.clear()
		_changing_scene = false
		push_error("Không thể vào đền: %s" % error_string(error))
