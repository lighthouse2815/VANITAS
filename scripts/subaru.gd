extends "res://scripts/enemy.gd"

signal sound_played(clip: AudioStream)
signal phase_changed(index: int)
signal impact(at: Vector3)
signal rage_started
signal spoke(line: String, priority: bool)

const Authority := preload("res://scripts/subaru_authority.gd")
var _authority: Authority
var _next_skill := 0
var _authority_wait := 0.0
var history: Array[String] = []
var phase := 0
var _introduced := false
var _last_words_spoken := false
var _greet_return := not GameMenu.subaru_memory.is_empty()
var _sheath_answered := false
var _evade_start := Vector3.ZERO

@onready var barrier: MeshInstance3D = $Barrier
@onready var minya: MeshInstance3D = $Minya

@onready var mark: MeshInstance3D = $TargetMark

const SPELL := preload("res://assets/characters/subaru_spell.png")
const MAGIC := preload("res://assets/characters/subaru_magic.png")
const POWER := preload("res://assets/characters/subaru_power.png")
enum Magic { SHAMAK, MINYA, EMM, GRIP }
enum Power { PROVIDENCE, BLOOD, DESPAIR, RETURN }

var _stance_fx: Sprite3D
var _rage_pose_pending := false
var _echo_left := 0.0
var _crystal: Sprite3D
var _grip_fx: Sprite3D

var _grabbing := false
var _still_time := 0.0
var _grip_cooldown := 0.0
var _flee_time := 0.0
var _despair_cooldown := 0.0
var _feint_cooldown := 0.0
var _feinting := false
var _riposte := false
var _attacks := {}
var _rolls := {}
var _rolling := false
var _range_bias := 0.0
var _drank := false
var _potion_window := 0.0
var _last_attack: StringName
var _repeats := 0
var _adapt_pending := false
var _counter_pending := false
var _adapt_cooldown := 0.0
var _minya_cooldown := 0.0
var _casting_minya := false
var _bolt_velocity := Vector3.ZERO
var _shamak_cooldown := 0.0
var _emm_damage := 0
var _emm_left := 0.0
var _emm_cooldown := 0.0


func _effect(host: Node3D, at: Vector3, sheet: Texture2D, row: int, size: float) -> Sprite3D:
	var fx := Sprite3D.new()
	fx.texture = sheet
	fx.hframes = 12 if sheet == POWER else 4
	fx.vframes = 3 if sheet == SPELL else 4
	fx.frame = row * fx.hframes
	fx.pixel_size = size / (float(sheet.get_height()) / fx.vframes)
	fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.render_priority = 2
	host.add_child(fx)
	fx.global_position = at
	return fx


func _ready() -> void:
	super()
	_stance_fx = _effect(self, global_position, SPELL, 0, 4.0)
	_stance_fx.render_priority = -1
	_stance_fx.texture_filter = sprite.texture_filter
	_stance_fx.hide()
	sprite.play(&"pockets")


func _process(_delta: float) -> void:
	# Dùng cùng khung với nhân vật để hiệu ứng cũng dừng khi bị ngắt chiêu.
	match sprite.animation:
		&"evade":
			var right := _evade_velocity.x > 0.0
			sprite.flip_h = right
			_stance_fx.flip_h = right
			_stance_fx.frame = sprite.frame
			_stance_fx.position = Vector3(-0.9 if right else 0.9, 0.93, 0)
		&"invoke":
			_stance_fx.flip_h = sprite.flip_h
			_stance_fx.frame = 4 + mini(sprite.frame, 2)
			_stance_fx.position = Vector3(-1.55 if sprite.flip_h else 1.55, 1.46, 0)
		&"attack" when _casting_providence:
			_stance_fx.frame = 7
		_:
			_stance_fx.hide()
			return
	_stance_fx.show()


func _ignite() -> void:
	var fire := _effect(self, global_position + Vector3.UP * 1.46, SPELL, 2, 4.0)
	fire.render_priority = -1
	fire.texture_filter = sprite.texture_filter
	var flare := fire.create_tween()
	var fps := sprite.sprite_frames.get_animation_speed(&"last_stand")
	for i in 4:
		flare.tween_callback(fire.set_frame.bind(8 + i))
		flare.tween_interval(sprite.sprite_frames.get_frame_duration(&"last_stand", i) / fps)
	flare.tween_callback(fire.queue_free)


func _echo() -> void:
	var echo := Sprite3D.new()
	echo.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	echo.flip_h = sprite.flip_h
	echo.offset = sprite.offset
	echo.pixel_size = sprite.pixel_size
	echo.billboard = sprite.billboard
	echo.texture_filter = sprite.texture_filter
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo.modulate = Color("ff477e99" if _enraged else "956cff99")
	get_parent().add_child(echo)
	echo.global_transform = sprite.global_transform
	var fade := echo.create_tween()
	fade.tween_property(echo, "modulate:a", 0.0, 0.24)
	fade.tween_callback(echo.queue_free)


func _burst(at: Vector3, tint: Color, radius: float, reverse := false) -> void:
	var player := _get_living_player()
	if not player:
		return
	# Gắn vào phòng để sóng vẫn tan hết sau khi Subaru biến mất.
	var fx := Node3D.new()
	get_parent().add_child(fx)
	fx.global_position = at
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.96
	hoop.outer_radius = 1.0
	var glow: StandardMaterial3D = player._glow_material(tint, true)
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hoop.material = glow
	ring.mesh = hoop
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)
	var wide := Vector3(radius, 1.0, radius)
	var small := Vector3(0.18, 1.0, 0.18)
	ring.scale = wide if reverse else small
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 2.8
	light.omni_range = radius + 2.0
	light.position.y = 0.5
	fx.add_child(light)
	var sparks := CPUParticles3D.new()
	var shard := PrismMesh.new()
	shard.size = Vector3(0.055, 0.32, 0.055)
	shard.material = glow
	sparks.mesh = shard
	sparks.one_shot = true
	sparks.amount = int(10 + radius * 6)
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 95.0
	sparks.particle_flag_align_y = true
	sparks.initial_velocity_min = 2.5
	sparks.initial_velocity_max = 4.0 + radius
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(sparks)
	sparks.restart()
	var duration := 0.85 if reverse else 0.42
	var pulse := fx.create_tween().set_parallel()
	pulse.tween_property(ring, "scale", small if reverse else wide, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if reverse else Tween.EASE_OUT)
	pulse.tween_property(glow, "albedo_color:a", 0.0, duration * 0.6).set_delay(duration * 0.4)
	pulse.tween_property(light, "light_energy", 0.0, duration)
	pulse.chain().tween_callback(fx.queue_free)
	if radius >= 2.0:
		player._shake_camera(minf(radius * 0.025, 0.12))


func _power(row: Power, at: Vector3) -> void:
	# Hiệu ứng tua ngược phải tồn tại sau khi sprite chết bị giải phóng.
	var host := self if row == Power.BLOOD else get_parent()
	var fx := _effect(host, at, POWER, row, 3.6)
	if row == Power.PROVIDENCE:
		fx.offset.x = -98
	if row == Power.BLOOD:
		fx.modulate.a = 0.38
	var anim := fx.create_tween()
	for i in range(5 if row == Power.PROVIDENCE else 0, 12):
		anim.tween_callback(fx.set_frame.bind(row * 12 + i))
		anim.tween_interval(0.09 if row == Power.RETURN else 0.065)
	anim.tween_callback(fx.queue_free)


func _magic(host: Node3D, at: Vector3, row: Magic, size: float, hold: float) -> void:
	var fx := _effect(host, at, MAGIC, row, size)
	var anim := fx.create_tween()
	for i in 4:
		anim.tween_callback(fx.set_frame.bind(row * 4 + i))
		anim.tween_interval([0.12, 0.14, hold, 0.15][i])
	anim.tween_callback(fx.queue_free)


func _regenerate() -> void:
	super()
	_power(Power.BLOOD, global_position + Vector3.UP)


func _on_weapon_sheathed() -> void:
	if not _sheath_answered and state not in [State.IDLE, State.RETURN, State.DEAD]:
		_sheath_answered = true
		spoke.emit("...Tại sao lại dừng tay?", false)


func remember_fight() -> void:
	_greet_return = true
	_sheath_answered = false
	if _attacks.is_empty() and _rolls.is_empty() and not _drank and is_zero_approx(_range_bias):
		return
	var memory := GameMenu.subaru_memory
	if not _attacks.is_empty():
		memory.attack = String(_attacks.find_key(_attacks.values().max()))
	elif not memory.has("attack"):
		memory.attack = ""
	if not _rolls.is_empty():
		memory.roll = _rolls.find_key(_rolls.values().max())
	elif not memory.has("roll"):
		memory.roll = Vector3.ZERO
	memory.close = _range_bias > 0.0
	memory.potion = _drank
	if not history.is_empty():
		memory.timeline = history.duplicate()
	_attacks.clear()
	_rolls.clear()
	_range_bias = 0.0
	_drank = false
	_repeats = 0


func _observe(player: CharacterBody3D, delta: float) -> void:
	var close := _horizontal_distance(global_position, player.global_position) <= 3.0
	_range_bias += delta if close else -delta
	if player.is_rolling and not _rolling:
		var direction: Vector3 = player.roll_direction.snapped(Vector3.ONE * 0.1)
		_rolls[direction] = _rolls.get(direction, 0) + 1
	_rolling = player.is_rolling


func _on_potion_used() -> void:
	if state not in [State.DEAD, State.IDLE, State.RETURN]:
		_drank = true
		if GameMenu.subaru_memory.get("potion", false):
			_potion_window = 1.5


func _repeat_limit() -> int:
	return 3 if GameMenu.subaru_memory.get("attack", "") == String(_last_attack) else 4


func _on_attack_started(kind: StringName) -> void:
	if state in [State.DEAD, State.RETURN, State.IDLE]:
		return
	_attacks[kind] = _attacks.get(kind, 0) + 1
	_repeats = _repeats + 1 if kind == _last_attack else 1
	_last_attack = kind
	_adapt_pending = _repeats >= _repeat_limit() and _adapt_cooldown <= 0.0
	if _repeats in [1, _repeat_limit() - 1]:
		_update_health_label()


func _begin_authority(target: Node3D) -> void:
	var stage := get_node("../../Stage")
	var skill := _next_skill
	var available := [0, 1, 3, 4]
	_next_skill = (_next_skill + 1) % available[phase]
	_authority = Authority.new()
	stage.add_child(_authority)
	_locked_direction = (target.global_position - global_position).slide(Vector3.UP).normalized()
	_authority.begin(self, target, skill)
	_set_state(State.WINDUP)
	_state_timer = _authority.duration
	_play_timed_animation(&"authority", 1.0)
	_authority_wait = _state_timer + (7.5 if phase == 3 else 10.0)


func _physics_process(delta: float) -> void:
	_authority_wait = maxf(0.0, _authority_wait - delta)
	if _authority:
		_authority.advance(_authority.duration - _state_timer)
		if state == State.DEAD:
			return
	if state == State.EVADE:
		_echo_left -= delta
		if _echo_left <= 0.0:
			_echo()
			_echo_left = 0.05
	if _grabbing and mark.visible and _state_timer <= 0.14:
		_grip_fx.frame = 13
	_adapt_cooldown = maxf(0.0, _adapt_cooldown - delta)
	_feint_cooldown = maxf(0.0, _feint_cooldown - delta)
	if _feinting:
		var bait := _get_living_player()
		if _state_timer <= 1.0 and _can_detect(bait) and _horizontal_distance(global_position, bait.global_position) <= hit_reach:
			_feinting = false
			_riposte = true
			_locked_direction = (bait.global_position - global_position).slide(Vector3.UP).normalized()
			_set_state(State.WINDUP)
			_state_timer = 0.35
			_play_timed_animation(&"windup", _state_timer)
	if _adapt_pending and not mark.visible and not _authority:
		_adapt_pending = false
		var target := _get_living_player()
		var can_step := state == State.CHASE or (state == State.WINDUP and _state_timer > windup_duration * 0.5)
		if can_step and not _feinting and not _riposte and not _casting_minya and not _casting_providence and _can_detect(target) and _bolt_velocity.is_zero_approx():
			var away := (global_position - target.global_position).slide(Vector3.UP).normalized()
			if not away.is_zero_approx():
				_evade_step(away, true)
				if state == State.EVADE:
					_evade_start = global_position
					_counter_pending = true
					_adapt_cooldown = 8.0
					_repeats = 0
					_update_health_label()
	_emm_cooldown = maxf(0.0, _emm_cooldown - delta)
	if _emm_left > 0.0:
		_emm_left = maxf(0.0, _emm_left - delta)
		if _emm_left == 0.0:
			sound_played.emit(preload("res://assets/audio/subaru/break.ogg"))
			barrier.hide()
			_burst(barrier.global_position, Color("67edff"), 1.9)
			_update_health_label()
	_shamak_cooldown = maxf(0.0, _shamak_cooldown - delta)
	_minya_cooldown = maxf(0.0, _minya_cooldown - delta)
	if not _bolt_velocity.is_zero_approx():
		_move_minya(delta)
	_potion_window = maxf(0.0, _potion_window - delta)
	_grip_cooldown = maxf(0.0, _grip_cooldown - delta)
	_despair_cooldown = maxf(0.0, _despair_cooldown - delta)
	var player := _get_living_player() as CharacterBody3D
	var running := Vector3.ZERO
	var stationary := false
	if player and state not in [State.DEAD, State.IDLE, State.RETURN]:
		running = player.velocity.slide(Vector3.UP)
		stationary = running.length() < 0.15 and player.is_on_floor()
		var away := (player.global_position - global_position).slide(Vector3.UP).normalized()
		if running.dot(away) < 2.0 or player.is_rolling:
			running = Vector3.ZERO
	_still_time = _still_time + delta if stationary else 0.0
	if player and state not in [State.DEAD, State.IDLE, State.RETURN]:
		_observe(player, delta)
	_flee_time = 0.0 if running.is_zero_approx() else _flee_time + delta
	if state == State.CHASE:
		if not _can_detect(player):
			super(delta)
			return
		var offset := (player.global_position - global_position).slide(Vector3.UP)
		var distance := offset.length()
		if phase > 0 and _authority_wait <= 0.0 and _bolt_velocity.is_zero_approx():
			_begin_authority(player)
		elif _counter_pending:
			_counter_pending = false
			if _horizontal_distance(_evade_start, global_position) > 0.5:
				spoke.emit("Tao đã thấy chiêu này quá nhiều lần rồi.", false)
			_start_minya(offset)
			_play_timed_animation(&"smirk", _state_timer)
		elif (_still_time >= 2.0 or _potion_window > 0.0) and _grip_cooldown <= 0.0 and distance >= 1.5 and _bolt_velocity.is_zero_approx():
			_grabbing = true
			_grip_cooldown = 10.0
			_start_mark(global_position + offset, 0.8)
		elif _despair_cooldown <= 0.0 and _flee_time >= 0.55 and distance >= 3.0 and _bolt_velocity.is_zero_approx():
			var destination := global_position + offset + running.normalized() * (running.length() * 0.5 + 1.6)
			if _can_intercept(destination, player):
				_despair_cooldown = 12.0
				_start_mark(destination, 0.5)
		elif health < max_health * 0.5 and _feint_cooldown <= 0.0 and distance <= 4.0 and _emm_left <= 0.0 and _bolt_velocity.is_zero_approx():
			_feinting = true
			_feint_cooldown = 14.0
			_set_state(State.WINDUP)
			_state_timer = 1.4
			_play_timed_animation(&"last_stand", _state_timer)
			_rage_pose_pending = false
		elif _shamak_cooldown <= 0.0 and distance <= (3.0 if GameMenu.subaru_memory.get("close", false) else 2.5):
			player.shamak_left = 3.0
			sound_played.emit(preload("res://assets/audio/subaru/shamak.ogg"))
			_magic(player, player.global_position + Vector3.UP * 1.4, Magic.SHAMAK, 2.5, 0.45)
			player._notice("Shamak · Mù và lệch hướng", 1.2)
			_shamak_cooldown = 15.0
		elif _minya_cooldown <= 0.0 and distance >= 3.0 and (_providence_cooldown > 0.0 or distance > _providence.scale.z):
			_start_minya(offset)
	super(delta)


func _can_intercept(destination: Vector3, player: Node3D) -> bool:
	if not _is_within_leash(destination) or _horizontal_distance(destination, player.global_position) < 1.0:
		return false
	if not _has_clear_world_path(global_position, destination):
		return false
	var floor_ray := PhysicsRayQueryParameters3D.create(
		destination + Vector3.UP * 0.2, destination - Vector3.UP * 0.3, 1
	)
	return not get_world_3d().direct_space_state.intersect_ray(floor_ray).is_empty()


func _start_mark(point: Vector3, duration: float) -> void:
	_locked_direction = (point - global_position).slide(Vector3.UP).normalized()
	mark.global_position = point + Vector3.UP * 0.06
	mark.show()
	if _grabbing:
		_grip_fx = _effect(mark, point + Vector3.UP, MAGIC, Magic.GRIP, 2.3)
	_set_state(State.WINDUP)
	_state_timer = duration
	_play_timed_animation(&"windup", duration)


func _resolve_mark() -> void:
	var player := _get_living_player()
	var destination := mark.global_position - Vector3.UP * 0.06
	if _grabbing:
		_burst(destination + Vector3.UP * 0.12, Color("bd4bff"), 1.1)
		sound_played.emit(preload("res://assets/audio/subaru/grip.ogg"))
		_grip_fx.reparent(get_parent())
		_grip_fx.frame = 14
		var release := _grip_fx.create_tween()
		release.tween_interval(0.2)
		release.tween_callback(_grip_fx.set_frame.bind(15))
		release.tween_interval(0.15)
		release.tween_callback(_grip_fx.queue_free)
		if player and _horizontal_distance(player.global_position, destination) <= 1.0 and _has_line_of_sight(player):
			if player.global_position.y - destination.y < 1.0 and not player.defend_hit(self):
				player.pull_to(global_position)
	elif player and _can_intercept(destination, player):
		_echo()
		_power(Power.DESPAIR, global_position + Vector3.UP)
		global_position = destination
		sound_played.emit(preload("res://assets/audio/subaru/despair.ogg"))
		_power(Power.DESPAIR, destination + Vector3.UP)
		reset_physics_interpolation()


func _start_minya(offset: Vector3) -> void:
	var roll: Vector3 = GameMenu.subaru_memory.get("roll", Vector3.ZERO)
	_locked_direction = (offset + roll.normalized() * minf(0.85, offset.length() * 0.2)).normalized()
	_casting_minya = true
	_minya_cooldown = 5.0
	minya.top_level = false
	minya.position = Vector3.UP * 1.45
	minya.rotation = Vector3.ZERO
	minya.show()
	_crystal = _effect(minya, minya.global_position, MAGIC, Magic.MINYA, 1.6)
	_crystal.create_tween().tween_property(_crystal, "frame", 5, 0.24)
	_set_state(State.WINDUP)


func _clear_minya() -> void:
	minya.hide()
	if is_instance_valid(_crystal):
		_crystal.queue_free()
		_crystal = null


func _try_evade(player: Node3D) -> void:
	if not _authority and not mark.visible and not _feinting and not _riposte and not _casting_minya:
		super(player)


func _set_state(next_state: State, stagger := false) -> void:
	if _authority and next_state != State.WINDUP:
		_authority.cancel()
		_authority = null
		if next_state == State.ATTACK:
			next_state = State.RECOVER
	elif next_state == State.ATTACK:
		var action := "punch"
		if _casting_providence:
			action = "hand"
		elif _casting_minya:
			action = "minya"
		elif _grabbing:
			action = "grip"
		if _grabbing or (not mark.visible and not _feinting):
			history.erase(action)
			history.push_front(action)
	if mark.visible and next_state != State.WINDUP:
		mark.hide()
		if next_state == State.ATTACK:
			_resolve_mark()
			if state == State.DEAD:
				return
			next_state = State.RECOVER
		elif _grabbing:
			_grip_fx.queue_free()
		_grip_fx = null
		_grabbing = false
		_adapt_pending = false
	if _feinting and next_state == State.ATTACK:
		next_state = State.RECOVER
	if next_state != State.WINDUP:
		_feinting = false
		_riposte = false
	if next_state not in [State.EVADE, State.CHASE]:
		_counter_pending = false
	if next_state == State.DEAD:
		_burst(global_position + Vector3.UP * 0.32, Color("ff3476"), 6.5, true)
		barrier.hide()
	if next_state in [State.RETURN, State.DEAD]:
		_repeats = 0
		_bolt_velocity = Vector3.ZERO
		_clear_minya()
	if _casting_minya and next_state not in [State.WINDUP, State.ATTACK]:
		_casting_minya = false
		if _bolt_velocity.is_zero_approx():
			_clear_minya()
	if next_state == State.WINDUP and _casting_providence:
		sound_played.emit(preload("res://assets/audio/subaru/charge.ogg"))
	if next_state == State.EVADE:
		sound_played.emit(preload("res://assets/audio/subaru/dodge.ogg"))
		_echo_left = 0.0
	elif next_state == State.ATTACK and _casting_providence:
		_burst(global_position + Vector3.UP * 0.2, Color("ac51ff"), 1.7)
	super(next_state, stagger)
	if next_state == State.DEAD:
		sprite.flip_h = false
		_play_timed_animation(&"farewell", 0.9)
		set_physics_process(false)
	elif next_state == State.EVADE:
		_play_timed_animation(&"evade", _state_timer)
	elif next_state == State.WINDUP and _casting_providence:
		_play_timed_animation(&"invoke", _state_timer)
	elif next_state == State.RECOVER and not stagger and _rage_pose_pending:
		_rage_pose_pending = false
		_play_timed_animation(&"rise", _state_timer)
	if next_state == State.IDLE:
		sprite.play(&"pockets")
	if next_state == State.CHASE and not _introduced:
		_introduced = true
		phase_changed.emit(phase)
	if next_state == State.CHASE and _greet_return:
		_greet_return = false
		spoke.emit("Lần này... mày định làm gì khác?", false)


func _try_apply_attack_hit() -> void:
	if not _casting_minya:
		var victim := _get_living_player() if not _did_hit_this_attack else null
		super()
		if victim and _did_hit_this_attack:
			var contact := victim.global_position + Vector3.UP
			if _casting_providence:
				sound_played.emit(preload("res://assets/audio/subaru/impact.ogg"))
				if not victim.is_rolling:
					impact.emit(contact)
				_power(Power.PROVIDENCE, contact)
				_burst(contact, Color("d886ff"), 2.5)
			else:
				sound_played.emit(preload("res://assets/audio/subaru/punch.ogg"))
				_burst(contact, Color("ffad50"), 1.1)
	elif not _did_hit_this_attack:
		_did_hit_this_attack = true
		sound_played.emit(preload("res://assets/audio/subaru/minya.ogg"))
		_bolt_velocity = _locked_direction * 9.0
		minya.top_level = true
		minya.global_position = global_position + Vector3.UP * 0.9
		minya.look_at(minya.global_position + _locked_direction)
		minya.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_crystal.frame = 6
		var camera := get_viewport().get_camera_3d()
		if camera:
			var dir := camera.global_basis.inverse() * _locked_direction
			_crystal.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			_crystal.global_basis = camera.global_basis * Basis(Vector3.BACK, atan2(dir.y, dir.x))


func _move_minya(delta: float) -> void:
	var start := minya.global_position
	var end := start + _bolt_velocity * delta
	var query := PhysicsRayQueryParameters3D.create(start, end, 3, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and _horizontal_distance(end, global_position) <= detect_range + 1.0:
		minya.global_position = end
		return
	if not hit.is_empty():
		sound_played.emit(preload("res://assets/audio/subaru/shatter.ogg"))
		_burst(hit.position, Color("b283ff"), 2.1)
		var burst := _effect(get_parent(), hit.position, MAGIC, Magic.MINYA, 1.9)
		burst.frame = 7
		var fade := burst.create_tween()
		fade.tween_property(burst, "modulate:a", 0.0, 0.28)
		fade.tween_callback(burst.queue_free)
	var target := hit.get("collider") as Node3D
	if target and target.is_in_group("players") and not target.defend_hit(self):
		target.hit_by_minya(_bolt_velocity.normalized(), minya.mesh)
	_bolt_velocity = Vector3.ZERO
	_clear_minya()


func take_damage(amount: int, direction: Vector3, stagger: bool = true, tint: Color = Color(1, 0.84, 0.55, 1)) -> void:
	if _emm_left > 0.0:
		return
	var before := health
	# Phát trước tín hiệu died nếu đòn cuối vượt qua mốc 1 HP.
	if not _last_words_spoken and health > 0 and amount > 0 and health - amount <= 1:
		amount = health
		_last_words_spoken = true
		spoke.emit("Mày thực sự nghĩ giết tao là kết thúc sao?", true)
	var hands_before := _unlocked_hands
	var was_enraged := _enraged
	super(amount, direction, stagger, tint)
	if health <= 0:
		return
	var next_phase := 3 if health <= 200 else (2 if health <= 500 else (1 if health <= 750 else 0))
	if next_phase > phase:
		phase = next_phase
		_next_skill = [0, Authority.Skill.HANDS, Authority.Skill.EMBRACE, Authority.Skill.EXECUTION][phase]
		_authority_wait = 1.6
		_introduced = true
		phase_changed.emit(phase)
		if state == State.RECOVER:
			_play_timed_animation(&"wipe" if phase == 1 else &"anguish", _state_timer)
	if before - health >= 30:
		impact.emit(global_position + Vector3.UP)
	if _enraged and not was_enraged:
		sound_played.emit(preload("res://assets/audio/subaru/thunder.ogg"))
		rage_started.emit()
		_rage_pose_pending = true
		_ignite()
		_burst(global_position + Vector3.UP * 0.18, Color("ff275a"), 5.5)
		_power(Power.BLOOD, global_position + Vector3.UP)
	elif _unlocked_hands > hands_before:
		sound_played.emit(preload("res://assets/audio/subaru/awaken.ogg"))
		_burst(global_position + Vector3.UP * 0.4, Color("bc4aff"), 2.3)
	if _emm_cooldown > 0.0:
		return
	_emm_damage += before - health
	if _emm_damage >= 250:
		_emm_damage = 0
		_emm_left = 1.5
		_emm_cooldown = 12.0
		sound_played.emit(preload("res://assets/audio/subaru/barrier.ogg"))
		barrier.show()
		_magic(self, barrier.global_position, Magic.EMM, 3.1, _emm_left - 0.26)
		_update_health_label()


func _update_health_label() -> void:
	super()
	if _authority:
		health_label.text = title + "\n" + Authority.NAMES[_authority.skill]
		return
	if mark.visible:
		health_label.text = health_label.text.get_slice("\n", 0) + ("\nUnseen Grip" if _grabbing else "\nDespair")
	elif _feinting:
		health_label.text = health_label.text.get_slice("\n", 0) + "\nChoáng…"
		health_label.modulate = Color("cba1ec")
	elif _riposte:
		health_label.text = health_label.text.get_slice("\n", 0) + "\nFalse Opening!"
	elif _casting_minya and state == State.WINDUP:
		health_label.text = health_label.text.get_slice("\n", 0) + "\nMinya"
	if _counter_pending:
		health_label.text += " · Deadly Adaptation"
	elif _repeats >= _repeat_limit() - 1 and _adapt_cooldown <= 0.0:
		health_label.text += " · Đã đọc chiêu"
	if _emm_left > 0.0:
		health_label.text += " · E.M.M"
