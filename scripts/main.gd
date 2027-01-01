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
@onready var boss_line: Label = $Interface/HUD/BossLine
@onready var subtitle: Label = $Interface/HUD/TitlePanel/Labels/Subtitle
@onready var roll_status: Label = $Interface/HUD/RollStatus
@onready var roll_cooldown: Timer = $Player/RollCooldown
@onready var city_exit: Area3D = $CityExit
@onready var city_hint: Label = $Interface/HUD/CityHint

var altar_awakened: bool = false
var _entry: Dictionary
var _frames: Array[PackedByteArray] = []
var _capture_interval := 0.125
var _capture_left := 0.5
var _playing_back := false
var _line_left := 0.0
var _priority_line := false
var _changing_scene: bool = false
var _dodge_key := "Ctrl"
var _fps_label: Label
var _web_capture_pending := false
var _web_capture_left := 0.4
var _web_capture_interval := 0.25


func _ready() -> void:
	$Enemies/AshWraith.rage_started.connect(_start_rage_music)
	$Enemies/AshWraith.sound_played.connect(_play_sound)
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
	if GameMenu.pending_save.has("altar"):
		SourceCity.temple_return_position = Vector3.INF
		altar_awakened = GameMenu.pending_save.altar
		if altar_awakened:
			beacon.scale = Vector3.ONE * 1.5
			beacon.position.y = 2.05
			beacon_light.light_energy = 4.0
			beacon_light.omni_range = 8.0
		_update_objective()
	GameMenu.pending_save = {}
	_entry = GameMenu.temple_entry
	GameMenu.temple_entry = {}
	if _entry.is_empty():
		_entry = GameMenu.Slots.capture(self, GameMenu, "New Delsta")
	if _entry.has("door_frame"):
		if not _entry.door_frame.is_empty():
			_frames.append(_entry.door_frame)
		_entry.erase("door_frame")
	if OS.has_feature("web"):
		city_hint.text = "E · Đánh lại Đền Tro"
		_setup_web_overrides()


func _setup_web_overrides() -> void:
	# Tối ưu tối đa FPS trên WebGL2 (tắt MSAA/glow, giảm tải shader 3D, khóa 60 FPS).
	_dodge_key = "Space"
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 0.5
	Engine.max_fps = 60
	if has_node("WorldEnvironment") and $WorldEnvironment.environment:
		$WorldEnvironment.environment.glow_enabled = false
	# Đảm bảo lăn né dùng Space và nhảy dùng V trên web (bỏ hẳn Ctrl tránh Ctrl+W đóng tab).
	InputMap.action_erase_events("dodge")
	var roll_key := InputEventKey.new()
	roll_key.physical_keycode = KEY_SPACE
	InputMap.action_add_event("dodge", roll_key)
	InputMap.action_erase_events("jump")
	var jump_key := InputEventKey.new()
	jump_key.physical_keycode = KEY_V
	InputMap.action_add_event("jump", jump_key)
	roll_status.text = "Space · Lăn né sẵn sàng"
	if has_node("Interface/HUD/Controls/Hint"):
		$Interface/HUD/Controls/Hint.text = "WASD: đi · Shift: chạy · F: rút/tra kiếm · V: nhảy · Space: lăn\nChuột trái: chém · E: tương tác · R: về đầu · Esc: menu"
	_fps_label = Label.new()
	_fps_label.position = Vector2(18, 92)
	_fps_label.add_theme_font_size_override("font_size", 14)
	_fps_label.modulate = Color(0.9, 0.85, 0.7, 0.78)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Interface/HUD.add_child(_fps_label)
	JavaScriptBridge.eval("window.__vanitasRewind?.reset()")
	if not RenderingServer.frame_post_draw.is_connected(_on_web_post_draw):
		RenderingServer.frame_post_draw.connect(_on_web_post_draw)


func _exit_tree() -> void:
	if OS.has_feature("web") and RenderingServer.frame_post_draw.is_connected(_on_web_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_web_post_draw)


func _on_web_post_draw() -> void:
	if not _web_capture_pending or _playing_back:
		return
	_web_capture_pending = false
	var raw: Variant = JavaScriptBridge.eval("window.__vanitasRewind ? window.__vanitasRewind.capture() : 0")
	var next_interval := float(raw) if raw != null else 0.0
	if next_interval > 0.0:
		_web_capture_interval = next_interval


func _process(delta: float) -> void:
	if _playing_back or $Stage.ending:
		return
	if _line_left > 0.0:
		_line_left = maxf(0.0, _line_left - delta)
		boss_line.visible = _line_left > 0.0
	if OS.has_feature("web"):
		_web_capture_left -= delta
		if _web_capture_left <= 0.0 and not _changing_scene:
			_web_capture_pending = true
			_web_capture_left = _web_capture_interval
	else:
		_capture_left -= delta
		if _capture_left <= 0.0:
			_capture_frame()
			_capture_left = _capture_interval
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
		roll_status.text = "%s · Đang lăn" % _dodge_key
	elif not roll_cooldown.is_stopped():
		roll_status.text = "%s · Hồi %.1f s" % [_dodge_key, roll_cooldown.time_left]
	else:
		roll_status.text = "%s · Lăn né sẵn sàng" % _dodge_key
	if _fps_label:
		_fps_label.text = "%d FPS · Space: lăn" % Engine.get_frames_per_second()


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


func _show_boss_line(line: String, priority: bool) -> void:
	if _priority_line and _line_left > 0.0:
		return
	_priority_line = priority
	boss_line.text = "Subaru  ·  " + line
	boss_line.show()
	_line_left = 3.2


func _play_sound(clip: AudioStream) -> void:
	var sound := AudioStreamPlayer.new()
	add_child(sound)
	sound.stream = clip
	sound.finished.connect(sound.queue_free)
	sound.play()


func _start_rage_music() -> void:
	$RageMusic.play()
	var fade := create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property($DuelMusic, "volume_linear", 0.0, 0.55)
	fade.tween_property($RageMusic, "volume_linear", 1.0, 0.45)
	fade.chain().tween_callback($DuelMusic.stop)


func _on_enemy_died() -> void:
	$Enemies/AshWraith.remember_fight()
	player.shamak_left = 0.0
	_changing_scene = true
	GameMenu.rewinding = true
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	subtitle.text = "Return by Death"
	shamak.hide()
	$Interface/HUD/Controls.hide()
	roll_status.hide()
	city_hint.hide()
	interaction_hint.hide()
	await $Stage.finale()
	if OS.has_feature("web"):
		_web_capture_pending = true
		await RenderingServer.frame_post_draw
		_playing_back = true
		_play_sound(preload("res://assets/audio/subaru/rewind.ogg"))
		var raw: Variant = JavaScriptBridge.eval("window.__vanitasRewind ? window.__vanitasRewind.play() : 0")
		var sec := float(raw) if raw != null else 0.0
		if sec > 0.0:
			await get_tree().create_timer(sec + 0.35, false).timeout
		JavaScriptBridge.eval("window.__vanitasRewind?.reset()")
		_playing_back = false
	else:
		_capture_frame()
		if not _frames.is_empty():
			await _rewind()
	_return_to_city(true)


func _capture_frame() -> void:
	var frame := GameMenu.capture_temple_frame()
	if frame.is_empty():
		return
	# Giữ khung đầu và toàn bộ khoảng thời gian, giảm mật độ khi trận kéo dài.
	if _frames.size() >= 240:
		_frames = _frames.slice(0, _frames.size(), 2)
		_capture_interval *= 2.0
	_frames.append(frame)


func _rewind() -> void:
	_playing_back = true
	_play_sound(preload("res://assets/audio/subaru/rewind.ogg"))
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	add_child(overlay)
	var screen := TextureRect.new()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.modulate = Color(0.85, 0.8, 1.0)
	overlay.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := Label.new()
	caption.text = "◀◀   RETURN BY DEATH"
	caption.add_theme_font_size_override("font_size", 36)
	caption.add_theme_constant_override("outline_size", 8)
	overlay.add_child(caption)
	caption.position = Vector2(56, 48)
	var image := Image.new()
	var texture: ImageTexture
	var duration := clampf(_frames.size() / 28.0, 1.0, 6.0)
	var elapsed := 0.0
	var previous := -1
	while true:
		var index := roundi((_frames.size() - 1) * (1.0 - minf(elapsed / duration, 1.0)))
		if index != previous and image.load_jpg_from_buffer(_frames[index]) == OK:
			if texture == null:
				texture = ImageTexture.create_from_image(image)
				screen.texture = texture
			else:
				texture.update(image)
			previous = index
		if index == 0:
			break
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	await get_tree().create_timer(0.35, false).timeout
	_frames.clear()
	overlay.queue_free()
	_playing_back = false


func _update_objective() -> void:
	if altar_awakened:
		subtitle.text = "Đền tro · Ngọn lửa đã thức"


func _return_to_city(rewound := false) -> void:
	if GameMenu.rewinding and not rewound:
		return
	if OS.has_feature("web"):
		var web_error := get_tree().change_scene_to_file("res://scenes/main.tscn")
		GameMenu.rewinding = false
		if web_error == OK:
			if rewound:
				_entry.rewound = true
				GameMenu.restore_journey(player, _entry)
			else:
				GameMenu.pending_save = {"health": player.health}
		else:
			_changing_scene = false
			player.set_physics_process(true)
			player.set_process_unhandled_input(true)
			push_error("Không thể tải lại Đền Tro: %s" % error_string(web_error))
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
		else:
			GameMenu.pending_save = {"health": player.health}
		if destination == "res://scenes/octopath_city.tscn":
			SourceCity.temple_return_position = SourceCity.TEMPLE_DOORSTEP
		City.returning_from_temple = destination == "res://scenes/city.tscn"
	else:
		_changing_scene = false
		player.set_physics_process(true)
		player.set_process_unhandled_input(true)
		push_error("Không thể về thành phố: %s" % error_string(error))
