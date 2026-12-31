extends AnimatedSprite3D
## Patrol a stretch of street parallel to the screen, stopping at each end.

const LIBRARY := "res://assets/octopath/animations/Character/Resource/"
var title: String
var lines: PackedStringArray
var talking := false
var bubble: Label3D
var chat_time := 0.0
var replies := false
var _idle: SpriteFrames
var _side: SpriteFrames
var _back: SpriteFrames
var _player: CharacterBody3D
var _walk: SpriteFrames
var _ends: Vector2
var _heading := 1
var _pause := 0.0
var _speed := 0.0


func setup(player: CharacterBody3D, folder: String, radius: float, speed: float, seated := false) -> void:
	_player = player
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_size = 0.019 if folder == "6008_Cat_A" else 0.0215
	if folder == "6008_Cat_A":
		_idle = preload("res://assets/octopath/animations/Character/Resource/Animal/6008_Cat_A/ChrAnimTX_Cat_A_Nidl.tres")
	else:
		var prefix := "ChrEvcTX" if folder.begins_with("2840_") else "ChrNpcTX"
		var base := LIBRARY + "NPC/%s/%s_%s_" % [folder, prefix, folder.substr(5)]
		if seated:
			_show_clip(load(base + "Esit_LS.tres"))
			return
		_idle = load(base + "Nidl_FR.tres")
		_side = load(base + "Nidl_LS.tres")
		_back = load(base + "Nidl_BK.tres")
		if radius > 0:
			_walk = load(base + "Nwlk_LS.tres")
	_ends = Vector2(position.z - radius, position.z + radius)
	_speed = speed
	_pause = randf_range(0.2, 2.0)
	_show_clip(_idle)


func _ready() -> void:
	set_physics_process(_side != null)


func _show_clip(clip: SpriteFrames) -> void:
	if sprite_frames == clip:
		return
	sprite_frames = clip
	offset.y = clip.get_frame_texture(&"default", 0).get_height() * 0.5
	play()


func chat(target: Vector3, line: String, reply: bool) -> void:
	if not bubble:
		bubble = Label3D.new()
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.position.y = 2.25
		bubble.pixel_size = 0.008
		bubble.font_size = 30
		bubble.outline_size = 8
		add_child(bubble)
	bubble.text = line
	bubble.visible = not reply
	replies = reply
	chat_time = 5.0
	if _side:
		flip_h = target.z > position.z
		_show_clip(_side)
	set_physics_process(true)


func stop_chat() -> void:
	chat_time = 0.0
	if bubble:
		bubble.hide()
	set_physics_process(_side != null)


func _physics_process(delta: float) -> void:
	if chat_time > 0:
		chat_time -= delta
		bubble.visible = replies == (chat_time < 2.5)
		if chat_time <= 0:
			stop_chat()
		return
	var toward := _player.global_position - global_position
	if talking or toward.length_squared() < 1.5 * 1.5:
		if absf(toward.z) > absf(toward.x):
			flip_h = toward.z > 0
			_show_clip(_side)
		else:
			flip_h = false
			_show_clip(_back if toward.x > 0 else _idle)
		return
	_pause = maxf(0, _pause - delta)
	if not _walk or _pause > 0:
		flip_h = false
		_show_clip(_idle)
		return
	var target := _ends.y if _heading > 0 else _ends.x
	var next := global_position
	next.z = move_toward(next.z, target, delta * _speed)
	var ray := PhysicsRayQueryParameters3D.create(next + Vector3.UP * 0.3, next + Vector3.DOWN * 0.3, 1)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	# Look ahead at waist height so a clear pavement under a stall isn't a path.
	var waist := next + Vector3.UP * 0.65
	var ahead := PhysicsRayQueryParameters3D.create(waist, waist + Vector3.BACK * _heading * 0.42, 1)
	if hit.is_empty() or hit.normal.y < 0.8 or is_equal_approx(next.z, target) or not space.intersect_ray(ahead).is_empty():
		_heading *= -1
		_pause = randf_range(1.5, 3.5)
		_show_clip(_idle)
		return
	global_position = hit.position
	flip_h = _heading > 0
	_show_clip(_walk)
