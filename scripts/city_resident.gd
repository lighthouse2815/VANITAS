extends AnimatedSprite3D
## Patrol a stretch of street parallel to the screen, stopping at each end.

const LIBRARY := "res://assets/octopath/animations/Character/Resource/"
var title: String
var lines: PackedStringArray
var talking := false
var _idle: SpriteFrames
var _walk: SpriteFrames
var _ends: Vector2
var _heading := 1
var _pause := 0.0
var _speed := 0.0


func setup(folder: String, radius: float, speed: float) -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_size = 0.019
	if folder == "6008_Cat_A":
		_idle = preload("res://assets/octopath/animations/Character/Resource/Animal/6008_Cat_A/ChrAnimTX_Cat_A_Nidl.tres")
	else:
		var prefix := "ChrEvcTX" if folder.begins_with("2840_") else "ChrNpcTX"
		var base := LIBRARY + "NPC/%s/%s_%s_" % [folder, prefix, folder.substr(5)]
		_idle = load(base + "Nidl_FR.tres")
		if radius > 0:
			_walk = load(base + "Nwlk_LS.tres")
	_ends = Vector2(position.z - radius, position.z + radius)
	_speed = speed
	_pause = randf_range(0.2, 2.0)
	_show_clip(_idle)
	set_physics_process(radius > 0)


func _show_clip(clip: SpriteFrames) -> void:
	if sprite_frames == clip:
		return
	sprite_frames = clip
	offset.y = clip.get_frame_texture(&"default", 0).get_height() * 0.5
	play()


func _physics_process(delta: float) -> void:
	if talking or _pause > 0:
		_pause -= delta
		_show_clip(_idle)
		return
	var target := _ends.y if _heading > 0 else _ends.x
	var next := global_position
	next.z = move_toward(next.z, target, delta * _speed)
	var ray := PhysicsRayQueryParameters3D.create(next + Vector3.UP * 0.3, next + Vector3.DOWN * 0.3, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.8 or is_equal_approx(next.z, target):
		_heading *= -1
		_pause = randf_range(1.5, 3.5)
		_show_clip(_idle)
		return
	global_position = hit.position
	flip_h = _heading > 0
	_show_clip(_walk)
