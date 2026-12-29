extends AnimatedSprite3D

@export var source_sprite_path: NodePath

var _source: AnimatedSprite3D
var _dir_lights: Array[DirectionalLight3D] = []
var _omni_lights: Array[OmniLight3D] = []
var _lights_cached: bool = false


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	billboard = BaseMaterial3D.BILLBOARD_DISABLED
	double_sided = true
	shaded = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	_source = get_node_or_null(source_sprite_path) as AnimatedSprite3D
	if _source != null:
		sprite_frames = _source.sprite_frames
		pixel_size = _source.pixel_size
		centered = _source.centered
		offset = _source.offset
		alpha_scissor_threshold = maxf(_source.alpha_scissor_threshold, 0.35)
		_sync_from_source()
	call_deferred("_cache_lights")


func _cache_lights() -> void:
	_dir_lights.clear()
	_omni_lights.clear()
	var root := get_tree().current_scene
	if root == null:
		root = get_tree().root
	for node in root.find_children("*", "Light3D", true, false):
		if node is DirectionalLight3D:
			_dir_lights.append(node as DirectionalLight3D)
		elif node is OmniLight3D:
			var omni := node as OmniLight3D
			# Skip character readability fill lights (cull mask 2 only)
			if omni.light_cull_mask != 2:
				_omni_lights.append(omni)
	_lights_cached = true


func _process(_delta: float) -> void:
	if _source == null or not is_instance_valid(_source):
		visible = false
		return
	if not _lights_cached:
		_cache_lights()
	_sync_from_source()
	_orient_toward_primary_light()


func _sync_from_source() -> void:
	visible = _source.visible
	if not visible:
		return
	position = _source.position
	scale = _source.scale
	offset = _source.offset
	flip_h = _source.flip_h
	flip_v = _source.flip_v
	if animation != _source.animation:
		animation = _source.animation
		pause()
	if frame != _source.frame or not is_equal_approx(frame_progress, _source.frame_progress):
		pause()
		set_frame_and_progress(_source.frame, _source.frame_progress)


func _orient_toward_primary_light() -> void:
	var best_score := 0.0
	var to_light := Vector3.ZERO

	for dlight in _dir_lights:
		if not is_instance_valid(dlight) or not dlight.visible or not dlight.shadow_enabled:
			continue
		if dlight.light_energy > best_score:
			best_score = dlight.light_energy
			to_light = dlight.global_basis.z

	for olight in _omni_lights:
		if not is_instance_valid(olight) or not olight.visible or not olight.shadow_enabled:
			continue
		var delta_vec := olight.global_position - global_position
		var dist_sq := delta_vec.length_squared()
		if dist_sq > olight.omni_range * olight.omni_range or dist_sq < 0.0001:
			continue
		var score := olight.light_energy / maxf(1.0, dist_sq * 0.35)
		if score > best_score:
			best_score = score
			to_light = delta_vec

	var horizontal := to_light.slide(Vector3.UP)
	if horizontal.length_squared() < 0.0001:
		horizontal = Vector3.BACK
	look_at(global_position + horizontal.normalized(), Vector3.UP)
