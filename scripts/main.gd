extends Node3D

const City = preload("res://scripts/city.gd")
const SourceCity = preload("res://scripts/octopath_city.gd")

@export var camera_bounds := Rect2(-4.5, -5.0, 9.0, 16.0)
@export_range(1.0, 20.0, 0.5) var camera_follow_speed: float = 8.0

@onready var player: CharacterBody3D = $Player
@onready var spawn_transform: Transform3D = player.transform
@onready var camera_rig: Node3D = $CameraRig
@onready var initial_view := camera_rig.position
@onready var altar_area: Area3D = $Room/Altar/InteractArea
@onready var beacon: MeshInstance3D = $Room/Altar/Beacon
@onready var beacon_light: OmniLight3D = $Room/Altar/BeaconLight
@onready var interaction_hint: Label = $Interface/HUD/InteractionHint
@onready var shamak: ColorRect = $Interface/Shamak
@onready var subtitle: Label = $Interface/HUD/TitlePanel/Labels/Subtitle
@onready var roll_status: Label = $Interface/HUD/RollStatus
@onready var roll_cooldown: Timer = $Player/RollCooldown
@onready var city_exit: Area3D = $CityExit
@onready var city_hint: Label = $Interface/HUD/CityHint

var altar_awakened: bool = false
var _entry: Dictionary
var _changing_scene: bool = false


func _ready() -> void:
	camera_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for bowl in $Room/Braziers.get_children():
		var fire: OmniLight3D = bowl.get_node("Firelight")
		fire.shadow_enabled = false
		fire.distance_fade_enabled = false
	for sage in [$Room/SageL, $Room/SageR]:
		var mesh: MeshInstance3D = sage.get_child(0)
		var stone := mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		stone.cull_mode = BaseMaterial3D.CULL_DISABLED
		stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mesh.material_override = stone
	player.get_global_transform_interpolated()
	if not GameMenu.pending_save.is_empty():
		SourceCity.temple_return_position = Vector3.INF
		altar_awakened = GameMenu.pending_save.altar
		GameMenu.pending_save = {}
		if altar_awakened:
			beacon.scale = Vector3.ONE * 1.5
			beacon.position.y = 2.05
			beacon_light.light_energy = 4.0
			beacon_light.omni_range = 8.0
		_update_objective()
	_entry = GameMenu.temple_entry
	GameMenu.temple_entry = {}
	if _entry.is_empty():
		_entry = GameMenu.Slots.capture(self, GameMenu, "New Delsta")
		_entry.spirit = player._spirit_active


func _process(delta: float) -> void:
	var follow := to_local(player.get_global_transform_interpolated().origin)
	var destination := Vector3(
		clampf(follow.x, camera_bounds.position.x, camera_bounds.end.x),
		initial_view.y,
		clampf(follow.z + initial_view.z - spawn_transform.origin.z, camera_bounds.position.y, camera_bounds.end.y)
	)
	camera_rig.position = camera_rig.position.lerp(destination, 1.0 - exp(-camera_follow_speed * delta))
	var remaining: float = player.shamak_left
	shamak.visible = remaining > 0.0 and player.is_physics_processing()
	if shamak.visible:
		var focus: Vector2 = player.camera.unproject_position(player.global_position + Vector3.UP * 0.8)
		shamak.material.set_shader_parameter("center", focus / get_viewport().get_visible_rect().size)
		shamak.material.set_shader_parameter("intensity", clampf(minf(3.0 - remaining, remaining) * 4.0, 0.0, 1.0))
	city_hint.visible = city_exit.overlaps_body(player)
	if player.get("is_rolling"):
		roll_status.text = "Ctrl · Đang lăn"
	elif not roll_cooldown.is_stopped():
		roll_status.text = "Ctrl · Hồi %.1f s" % roll_cooldown.time_left
	else:
		roll_status.text = "Ctrl · Lăn né sẵn sàng"


func _unhandled_input(event: InputEvent) -> void:
	if _changing_scene:
		return
	if player.get("is_dead") and not event.is_action_pressed("quit_game"):
		return
	if event.is_action_pressed("reset_player"):
		player.call("reset_movement")
		player.transform = spawn_transform
		player.reset_physics_interpolation()
		camera_rig.position = initial_view
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and city_exit.overlaps_body(player) and not _changing_scene:
		_changing_scene = true
		get_viewport().set_input_as_handled()
		_return_to_city.call_deferred()
	elif event.is_action_pressed("interact") and altar_area.overlaps_body(player) and not altar_awakened:
		altar_awakened = true
		interaction_hint.text = "Ngọn lửa đã được khơi lại"
		_update_objective()
		var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(beacon, "scale", Vector3.ONE * 1.5, 0.6)
		tween.tween_property(beacon, "position:y", 2.05, 0.6)
		tween.tween_property(beacon_light, "light_energy", 4.0, 0.6)
		tween.tween_property(beacon_light, "omni_range", 8.0, 0.6)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quit_game"):
		get_tree().quit()


func _on_altar_range_changed(body: Node3D, entered: bool) -> void:
	if body != player:
		return
	interaction_hint.visible = entered
	interaction_hint.text = "Ngọn lửa đã được khơi lại" if altar_awakened else "E · Khơi lại đài lửa"


func _on_enemy_died() -> void:
	$Enemies/AshWraith.remember_fight()
	player.shamak_left = 0.0
	_changing_scene = true
	GameMenu.rewinding = true
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	subtitle.text = "Return by Death"
	await get_tree().create_timer(1.3, false).timeout
	_return_to_city(true)


func _update_objective() -> void:
	if altar_awakened:
		subtitle.text = "Đền tro · Ngọn lửa đã thức"


func _return_to_city(rewound := false) -> void:
	if GameMenu.rewinding and not rewound:
		return
	var destination: String = "res://scenes/octopath_city.tscn" if SourceCity.temple_return_position.is_finite() else ProjectSettings.get_setting("application/run/main_scene")
	if destination == scene_file_path:
		destination = "res://scenes/octopath_city.tscn"
	if rewound:
		destination = _entry.get("city", "res://scenes/octopath_city.tscn")
	var error := get_tree().change_scene_to_file(destination)
	GameMenu.rewinding = false
	if error == OK:
		if rewound:
			_entry.rewound = true
			GameMenu.restore_journey(player, _entry)
		if destination == "res://scenes/octopath_city.tscn":
			SourceCity.temple_return_position = SourceCity.TEMPLE_DOORSTEP
		City.returning_from_temple = destination == "res://scenes/city.tscn"
	else:
		_changing_scene = false
		player.set_physics_process(true)
		player.set_process_unhandled_input(true)
		push_error("Không thể về thành phố: %s" % error_string(error))
