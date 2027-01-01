extends CharacterBody3D

signal died

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER, RETURN, DEAD, EVADE }

const RETURN_WAYPOINT_SPACING: float = 0.75
const RETURN_WAYPOINT_REACH: float = 0.05
const RETURN_SPAWN_REACH: float = 0.25
const MAX_RETURN_WAYPOINTS: int = 64
const EVADE_DISTANCE := 2.4
const EVADE_DURATION := 0.2

@export_range(1, 1000, 1) var max_health: int = 60
@export_range(1, 1000, 1) var attack_damage: int = 20
@export var title := "Quỷ tro"
@export var boss := false
@export var counts_for_guild := true
@export var regen_per_second := 0
@export var hide_health := false
@export var directional_sprite := false
@export var detect_range: float = 8.0
@export var chase_speed: float = 2.6
@export var leash_range: float = 12.0
@export var attack_range: float = 1.65
@export var hit_reach: float = 1.9
@export var windup_duration: float = 0.65
@export var attack_duration: float = 0.18
@export var recover_duration: float = 0.85
@export var hit_recover_duration: float = 0.25

@onready var model: Node3D = $Model
@onready var sprite: AnimatedSprite3D = $Model/Sprite
@onready var health_label: Label3D = $HealthLabel
@onready var damage_label: Label3D = $DamageLabel
@onready var body_collision: CollisionShape3D = $CollisionShape3D

@onready var _providence := get_node_or_null("InvisibleProvidence") as MeshInstance3D

var patrol_radius := 0.0
var patrol_side := 1
var health: int
var _regen_elapsed := 0.0
var _enraged := false
var state: State = State.IDLE
var _spawn_position: Vector3
var _return_path: Array[Vector3] = []
var _posture := 0
var _posture_timeout := 0.0
var _state_timer: float = 0.0
var _evade_cooldown := 0.0
var _evade_velocity := Vector3.ZERO
var _evade_side := 1
var _providence_cooldown := 0.0
var _unlocked_hands := 1
var _hands: Array[MeshInstance3D] = []
var _casting_providence := false
var _locked_direction := Vector3.FORWARD
var _did_hit_this_attack: bool = false
var _recover_with_return_margin: bool = false
var _recoil_velocity := Vector3.ZERO
var _burn_left: float = 0.0
var _burn_tick: float = 0.0
var _burn_damage: int = 0
var _slow_left: float = 0.0
var _shock_left: float = 0.0
var _hit_tween: Tween
var _popup_lane := 0


func equip_creature(idle: SpriteFrames, attack: SpriteFrames, height: float) -> void:
	var frames := SpriteFrames.new()
	for clip in [&"idle", &"move", &"windup", &"attack"]:
		var source := attack if clip == &"attack" else idle
		frames.add_animation(clip)
		frames.set_animation_loop(clip, clip in [&"idle", &"move"])
		frames.set_animation_speed(clip, source.get_animation_speed(&"default"))
		for i in source.get_frame_count(&"default"):
			frames.add_frame(clip, source.get_frame_texture(&"default", i), source.get_frame_duration(&"default", i))
	$Model/Sprite.sprite_frames = frames
	$Model/Sprite.pixel_size = height / idle.get_frame_texture(&"default", 0).get_height()
	$Model/Sprite.offset.y = (height * 0.5 - 1.0) / $Model/Sprite.pixel_size
	$HealthLabel.position.y = height + 0.3


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	_return_path.clear()
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.play(&"idle")
	_update_health_label()


func _regenerate() -> void:
	health = mini(max_health, health + regen_per_second)
	_update_health_label()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if _posture_timeout > 0.0:
		_posture_timeout = maxf(0.0, _posture_timeout - delta)
		if _posture_timeout == 0.0:
			_posture = 0
			_update_health_label()
	if _tick_statuses(delta):
		return
	if regen_per_second > 0 and health < max_health:
		_regen_elapsed += delta
		if _regen_elapsed >= 1.0:
			_regen_elapsed -= 1.0
			_regenerate()
	var speed_scale := 0.45 if _slow_left > 0.0 else 1.0
	var action_delta := delta * (0.7 if _slow_left > 0.0 else 1.0)
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
	if _evade_cooldown > 0.0:
		_evade_cooldown = maxf(0.0, _evade_cooldown - delta)
	if _providence_cooldown > 0.0:
		_providence_cooldown = maxf(0.0, _providence_cooldown - delta)
	var player := _get_living_player()
	if state in [State.CHASE, State.WINDUP, State.ATTACK, State.EVADE]:
		if (
			player == null
			or not _is_within_leash(global_position)
			or not _is_within_leash(player.global_position)
		):
			_set_state(State.RETURN)
	if state == State.CHASE and not _can_detect(player):
		_set_state(State.RETURN)
	if _providence and _evade_cooldown <= 0.0 and state in [State.CHASE, State.WINDUP]:
		_try_evade(player)
	match state:
		State.EVADE:
			var step := _evade_velocity * speed_scale * minf(1.0, _state_timer / delta)
			velocity.x = step.x
			velocity.z = step.z
			_state_timer -= delta
			if _state_timer <= 0.0:
				_set_state(State.CHASE)
		State.IDLE:
			if _can_detect(player):
				_set_state(State.CHASE)
			elif patrol_radius > 0:
				var target_x := _spawn_position.x + patrol_side * patrol_radius
				if absf(global_position.x - target_x) < 0.1 or is_on_wall():
					patrol_side *= -1
				velocity.x = patrol_side * chase_speed * 0.38 * speed_scale
				sprite.play(&"move")
		State.CHASE:
			var offset := (player.global_position - global_position).slide(Vector3.UP)
			var distance := offset.length()
			# CHASE đã kiểm tra tầm nhìn. Khóa cả vệt lẫn vùng đánh trước khi lấy đà.
			if _providence and _providence_cooldown <= 0.0 and distance >= 3.0 and distance <= _providence.scale.z:
				_locked_direction = offset.normalized()
				_prepare_providence()
				_set_state(State.WINDUP)
			elif distance <= attack_range:
				_locked_direction = offset.normalized() if not offset.is_zero_approx() else Vector3.FORWARD
				_set_state(State.WINDUP)
			else:
				var direction := offset.normalized()
				velocity.x = direction.x * chase_speed * speed_scale
				velocity.z = direction.z * chase_speed * speed_scale
		State.WINDUP:
			_state_timer -= action_delta
			if _state_timer <= 0.0:
				_set_state(State.ATTACK)
		State.ATTACK:
			_state_timer -= action_delta
			if _state_timer <= 0.0:
				_set_state(State.RECOVER)
		State.RECOVER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				var margin: float = attack_range if _recover_with_return_margin else 0.0
				_set_state(State.CHASE if _can_detect(player, margin) else State.RETURN)
		State.RETURN:
			# Chỉ bắt lại mục tiêu đã vào sâu trong lãnh địa, tránh lặp đuổi ở biên.
			if _can_detect(player, attack_range):
				_set_state(State.CHASE)
			elif _horizontal_distance(global_position, _spawn_position) <= RETURN_SPAWN_REACH:
				_return_path.clear()
				_set_state(State.IDLE)
			else:
				while (
					not _return_path.is_empty()
					and _horizontal_distance(global_position, _return_path.back()) <= RETURN_WAYPOINT_REACH
				):
					_return_path.pop_back()
				var target: Vector3 = _spawn_position if _return_path.is_empty() else _return_path.back()
				var offset := (target - global_position).slide(Vector3.UP)
				var movement := offset.normalized() * minf(chase_speed * 0.75 * speed_scale, offset.length() / delta)
				velocity.x = movement.x
				velocity.z = movement.z
	if (patrol_radius > 0 or directional_sprite) and absf(velocity.x) > 0.05:
		sprite.flip_h = velocity.x < 0
	_recoil_velocity = _recoil_velocity.move_toward(Vector3.ZERO, 18.0 * delta)
	velocity.x += _recoil_velocity.x
	velocity.z += _recoil_velocity.z
	move_and_slide()
	if state != State.RETURN:
		_record_return_waypoint()
	if state == State.ATTACK:
		_try_apply_attack_hit()


func _try_evade(player: Node3D) -> void:
	# Không hủy chiêu đã báo trên sàn hoặc nửa sau của đòn đấm.
	if _casting_providence or (state == State.WINDUP and _state_timer <= windup_duration * 0.5):
		return
	var away := (global_position - player.global_position).slide(Vector3.UP)
	var distance := away.length()
	if distance > 2.8 or away.is_zero_approx():
		return
	away /= distance
	var slash := player.get("attack_animation") as AnimationPlayer
	var threatened := (
		slash != null and slash.current_animation == &"slash"
		and slash.current_animation_position < 0.09
		and away.dot(player.get("attack_direction")) > 0.4
	)
	var retreat := state == State.CHASE and _providence_cooldown <= EVADE_DURATION
	if not threatened and not retreat:
		return
	_evade_step(away, threatened)


func _evade_step(away: Vector3, threatened: bool) -> void:
	var side := away.cross(Vector3.UP) * _evade_side
	var left := (side + away * 0.5).normalized()
	var right := (-side + away * 0.5).normalized()
	var options := [left, right, away] if threatened else [away, left, right]
	for direction: Vector3 in options:
		var target := global_position + direction * EVADE_DISTANCE
		if not _is_within_leash(target) or not _has_clear_world_path(global_position, target):
			continue
		_evade_side *= -1
		_evade_cooldown = 1.9 if _enraged else 2.6
		_evade_velocity = direction * (EVADE_DISTANCE / EVADE_DURATION)
		_set_state(State.EVADE)
		return


func _prepare_providence() -> void:
	# Chỉ thêm tay trước khi báo đòn, giữ nguyên vùng đánh đến hết lần tung chiêu.
	if _hands.is_empty():
		_hands.append(_providence)
	while _hands.size() < _unlocked_hands:
		var extra := _providence.duplicate() as MeshInstance3D
		add_child(extra)
		_hands.append(extra)
	for i in _hands.size():
		var hand := _hands[i]
		# Tay đầu nhắm thẳng, các tay tiếp theo lần lượt mở sang hai bên.
		var side := 1 if i % 2 == 1 else -1
		var angle := deg_to_rad(20.0) * side * ceilf(i * 0.5)
		var direction := _locked_direction.rotated(Vector3.UP, angle)
		hand.global_position = global_position + direction * (hand.scale.z * 0.5) + Vector3.UP * 0.05
		hand.rotation.y = atan2(direction.x, direction.z)
		hand.mesh.material.set_shader_parameter("reach", 0.0)
		hand.show()
	_casting_providence = true
	_providence_cooldown = 6.0


func _set_state(next_state: State, stagger := false) -> void:
	if next_state in [State.RETURN, State.DEAD] or (next_state != State.RECOVER and posture_broken()):
		_posture = 0
		_posture_timeout = 0.0
	state = next_state
	if _casting_providence and state not in [State.WINDUP, State.ATTACK]:
		_casting_providence = false
		for hand in _hands:
			hand.hide()
	match state:
		State.IDLE:
			_recover_with_return_margin = false
			sprite.play(&"idle")
		State.EVADE:
			_state_timer = EVADE_DURATION
			sprite.play(&"move", 1.8)
		State.CHASE:
			_recover_with_return_margin = false
			sprite.play(&"move")
		State.WINDUP:
			_recover_with_return_margin = false
			if directional_sprite and not is_zero_approx(_locked_direction.x):
				sprite.flip_h = _locked_direction.x < 0.0
			_state_timer = 0.9 if _casting_providence else windup_duration
			_play_timed_animation(&"windup", _state_timer)
		State.ATTACK:
			_recover_with_return_margin = false
			_state_timer = attack_duration
			_did_hit_this_attack = false
			_play_timed_animation(&"attack", attack_duration)
		State.RECOVER:
			_state_timer = hit_recover_duration if stagger else recover_duration
			var clip := &"hurt" if stagger else &"recover"
			if sprite.sprite_frames.has_animation(clip):
				_play_timed_animation(clip, _state_timer)
			else:
				sprite.play(&"idle")
		State.RETURN:
			_recover_with_return_margin = true
			sprite.play(&"move", 0.75)
		State.DEAD:
			_recover_with_return_margin = false
			_return_path.clear()
			_burn_left = 0.0
			_burn_tick = 0.0
			_burn_damage = 0
			_slow_left = 0.0
			_shock_left = 0.0
			velocity = Vector3.ZERO
			_recoil_velocity = Vector3.ZERO
			$IdleAnimation.stop()
			model.position = Vector3.ZERO
			model.scale = Vector3.ONE
			sprite.position = Vector3(0, 1, 0)
			sprite.speed_scale = 1.0
			sprite.modulate = Color.WHITE
			if sprite.sprite_frames.has_animation(&"death"):
				sprite.play(&"death")
			else:
				var fade := create_tween()
				fade.tween_property(model, "scale", Vector3.ZERO, 0.32)
				fade.tween_callback(queue_free)
	_update_health_label()


func _play_timed_animation(animation_name: StringName, duration: float) -> void:
	var frames := sprite.sprite_frames
	var clip_duration: float = 0.0
	for frame in range(frames.get_frame_count(animation_name)):
		clip_duration += frames.get_frame_duration(animation_name, frame) / frames.get_animation_speed(animation_name)
	sprite.stop()
	sprite.play(animation_name, clip_duration / maxf(duration, 0.001))


func _on_sprite_animation_finished() -> void:
	if state == State.DEAD and sprite.animation == &"death":
		queue_free()


func _update_health_label() -> void:
	var tags: Array[String] = []
	if _burn_left > 0.0:
		tags.append("Cháy")
	if _slow_left > 0.0:
		tags.append("Chậm")
	if _shock_left > 0.0:
		tags.append("Tê")
	var suffix := " [%s]" % "/".join(tags) if not tags.is_empty() else ""
	health_label.text = title + suffix
	if not hide_health:
		health_label.text += " · %d/%d" % [health, max_health]
	if posture_broken():
		health_label.text += "\nVỡ thế · Chuột trái"
	elif _posture > 0:
		var bars := floori(10.0 * _posture / _posture_limit())
		health_label.text += " · Thế [" + "|".repeat(bars) + ".".repeat(10 - bars) + "]"
	health_label.modulate = Color(0.95, 0.87, 0.74, 1)
	if state == State.WINDUP:
		health_label.text += "\nInvisible Providence" if _casting_providence else "\nChuẩn bị đánh!"
		health_label.modulate = Color(1, 0.7, 0.25, 1)
	elif state == State.ATTACK:
		health_label.text += "\nTấn công!"
		health_label.modulate = Color(1, 0.3, 0.2, 1)


func apply_burn(duration: float, tick_damage: int) -> void:
	if state == State.DEAD or health <= 0 or duration <= 0.0 or tick_damage <= 0:
		return
	var was_active := _burn_left > 0.0
	_burn_left = maxf(_burn_left, duration)
	_burn_damage = maxi(_burn_damage, tick_damage)
	if not was_active:
		_burn_tick = 0.55
		_refresh_status_visuals()


func apply_slow(duration: float) -> void:
	if state == State.DEAD or health <= 0 or duration <= 0.0:
		return
	var was_active := _slow_left > 0.0
	_slow_left = maxf(_slow_left, duration)
	if not was_active:
		_refresh_status_visuals()


func apply_shock(duration: float) -> void:
	if state == State.DEAD or health <= 0 or duration <= 0.0:
		return
	var was_active := _shock_left > 0.0
	_shock_left = maxf(_shock_left, duration)
	if not posture_broken() and (not boss or state not in [State.WINDUP, State.ATTACK]):
		_set_state(State.RECOVER)
		_state_timer = maxf(_state_timer, duration)
	if not was_active:
		_refresh_status_visuals()


func _status_tint() -> Color:
	if _shock_left > 0.0:
		return Color(1.15, 1.25, 1.75, 1.0)
	if _slow_left > 0.0:
		return Color(0.65, 0.9, 1.3, 1.0)
	if _burn_left > 0.0:
		return Color(1.25, 0.72, 0.48, 1.0)
	return Color.WHITE


func _refresh_status_visuals() -> void:
	sprite.speed_scale = 0.55 if _slow_left > 0.0 else 1.0
	if not (is_instance_valid(_hit_tween) and _hit_tween.is_running()):
		sprite.modulate = _status_tint()
	_update_health_label()


func _tick_statuses(delta: float) -> bool:
	var changed := false
	if _slow_left > 0.0:
		_slow_left = maxf(0.0, _slow_left - delta)
		if _slow_left == 0.0:
			changed = true
	if _shock_left > 0.0:
		_shock_left = maxf(0.0, _shock_left - delta)
		if _shock_left > 0.0:
			if not (is_instance_valid(_hit_tween) and _hit_tween.is_running()):
				model.position.x = sin(_shock_left * 70.0) * 0.055
		else:
			if not (is_instance_valid(_hit_tween) and _hit_tween.is_running()):
				model.position = Vector3.ZERO
			changed = true
	if _burn_left > 0.0:
		_burn_left = maxf(0.0, _burn_left - delta)
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.55
			take_damage(_burn_damage, Vector3.ZERO, false, Color("ff6142"))
			if state == State.DEAD:
				return true
		if _burn_left == 0.0:
			_burn_damage = 0
			changed = true
	if changed:
		_refresh_status_visuals()
	return false


func _get_living_player() -> Node3D:
	var player := get_tree().get_first_node_in_group("players") as Node3D
	if not is_instance_valid(player) or bool(player.get("is_dead")):
		return null
	return player


func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return (a - b).slide(Vector3.UP).length()


func _is_within_leash(pos: Vector3, boundary_margin: float = 0.0) -> bool:
	return _horizontal_distance(pos, _spawn_position) <= maxf(leash_range - boundary_margin, 0.0)


func _record_return_waypoint() -> void:
	var last_point: Vector3 = _spawn_position if _return_path.is_empty() else _return_path.back()
	if _horizontal_distance(global_position, last_point) < RETURN_WAYPOINT_SPACING:
		return
	if _can_shortcut_return_to(global_position, _spawn_position):
		_return_path.clear()
		return
	for i in range(maxi(_return_path.size() - 1, 0)):
		if _can_shortcut_return_to(global_position, _return_path[i]):
			_return_path.resize(i + 1)
			return
	if _return_path.size() >= MAX_RETURN_WAYPOINTS:
		_compact_return_path()
	if _return_path.size() < MAX_RETURN_WAYPOINTS:
		_return_path.append(global_position)
	else:
		_set_state(State.RETURN)


func _can_shortcut_return_to(from: Vector3, to: Vector3) -> bool:
	return (
		_horizontal_distance(from, to) <= RETURN_WAYPOINT_SPACING
		and _has_clear_world_path(from, to)
	)


func _compact_return_path() -> void:
	var best_index: int = -1
	var best_extra_distance: float = INF
	for i in range(_return_path.size() - 1):
		var prev: Vector3 = _spawn_position if i == 0 else _return_path[i - 1]
		var curr: Vector3 = _return_path[i]
		var next: Vector3 = _return_path[i + 1]
		if not _has_clear_world_path(prev, next):
			continue
		var extra: float = (
			_horizontal_distance(prev, curr)
			+ _horizontal_distance(curr, next)
			- _horizontal_distance(prev, next)
		)
		if extra < best_extra_distance:
			best_extra_distance = extra
			best_index = i
	if best_index >= 0:
		_return_path.remove_at(best_index)


func _has_clear_world_path(from: Vector3, to: Vector3) -> bool:
	if absf(from.y - to.y) > 0.35:
		return false
	if _horizontal_distance(from, to) <= 0.01:
		return true
	# Sweep the existing body capsule so route compression respects its full width.
	# A small lift keeps the supporting floor out of the horizontal sweep.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_collision.shape
	query.transform = Transform3D(global_basis, from + Vector3.UP * 0.03) * body_collision.transform
	query.motion = (to - from).slide(Vector3.UP)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	query.margin = 0.001
	return get_world_3d().direct_space_state.cast_motion(query)[0] >= 1.0


func _can_detect(player: Node3D, boundary_margin: float = 0.0) -> bool:
	if player == null:
		return false
	return (
		_is_within_leash(global_position, boundary_margin)
		and _is_within_leash(player.global_position, boundary_margin)
		and _horizontal_distance(global_position, player.global_position) <= detect_range
		and _has_line_of_sight(player)
	)


func _has_line_of_sight(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.9, target.global_position + Vector3.UP * 0.9, 1, [get_rid()]
	)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _try_apply_attack_hit() -> void:
	var reach := 1.0
	if _casting_providence:
		# Vươn hết tầm trong một phần ba đầu của đòn, sau đó giữ bàn tay mở.
		reach = clampf(0.25 + 2.25 * (1.0 - _state_timer / attack_duration), 0.25, 1.0)
		for hand in _hands:
			hand.mesh.material.set_shader_parameter("reach", reach)
	if _did_hit_this_attack:
		return
	var player := _get_living_player()
	if player == null:
		return
	if not _is_within_leash(global_position) or not _is_within_leash(player.global_position):
		return
	var offset := (player.global_position - global_position).slide(Vector3.UP)
	if absf(player.global_position.y - global_position.y) > 1.0:
		return
	var hit_direction := _locked_direction
	if _casting_providence:
		hit_direction = Vector3.ZERO
		for hand in _hands:
			var point := hand.to_local(player.global_position)
			if absf(point.x) <= 0.5 and point.z >= -0.5 and point.z <= reach - 0.5:
				hit_direction = hand.global_basis.z.normalized()
				break
		if hit_direction.is_zero_approx():
			return
	else:
		if offset.length() > hit_reach:
			return
		if not offset.is_zero_approx() and offset.normalized().dot(_locked_direction) < cos(deg_to_rad(65.0)):
			return
	if not _has_line_of_sight(player):
		return
	if player.has_method("defend_hit") and player.call("defend_hit", self):
		_did_hit_this_attack = true
		return
	var health_before := int(player.get("health"))
	player.call("take_damage", attack_damage, hit_direction)
	_did_hit_this_attack = int(player.get("health")) < health_before


func _posture_limit() -> int:
	return 100 if boss else 40


func posture_broken() -> bool:
	return _posture >= _posture_limit()


func take_sword_hit(amount: int, direction: Vector3, pressure: int, can_execute: bool) -> bool:
	var executing := can_execute and posture_broken()
	var before := health
	if executing:
		amount = maxi(amount, ceili(max_health * 0.15)) if boss else health
	take_damage(amount, direction, not posture_broken() or executing)
	if health == before:
		return false
	if executing:
		_posture = 0
		_posture_timeout = 0.0
		if state == State.RECOVER:
			_state_timer = hit_recover_duration
		_update_health_label()
	elif health > 0 and not posture_broken():
		_posture += pressure
		_posture_timeout = 3.0
		if posture_broken():
			_set_state(State.RECOVER, true)
			_state_timer = 1.6
			_recoil_velocity = Vector3.ZERO
		else:
			_update_health_label()
	return executing


func take_damage(amount: int, direction: Vector3, stagger: bool = true, tint: Color = Color(1, 0.84, 0.55, 1)) -> void:
	if health <= 0 or amount <= 0:
		return
	var damage := mini(amount, health)
	health -= damage
	if _providence and health > 0:
		var lost_hundreds := floori((max_health - health) / 100.0)
		_unlocked_hands = maxi(_unlocked_hands, 1 + lost_hundreds)
	if boss and not _enraged and health <= max_health / 2:
		_enraged = true
		chase_speed *= 1.35
		windup_duration *= 0.72
		recover_duration *= 0.7
		title += " · Cuồng nộ"
	# Separate labels keep burn ticks from erasing simultaneous spell hits.
	var popup := damage_label.duplicate() as Label3D
	add_child(popup)
	popup.text = "−%d" % damage
	popup.modulate = tint
	popup.offset.x = [0, -76, 76][_popup_lane]
	_popup_lane = (_popup_lane + 1) % 3
	popup.show()
	var rise := popup.create_tween().set_parallel()
	rise.tween_property(popup, "position:y", 3.65, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(popup, "modulate:a", 0.0, 0.34).set_delay(0.38)
	rise.chain().tween_callback(popup.queue_free)
	if health == 0:
		if is_instance_valid(_hit_tween):
			_hit_tween.kill()
		_set_state(State.DEAD)
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		health_label.hide()
		$Shadow.hide()
		if counts_for_guild:
			GameMenu.guild_kill()
		died.emit()
		return
	_update_health_label()
	if not stagger:
		sprite.modulate = tint.lerp(Color.WHITE, 0.25) * 1.4
		if is_instance_valid(_hit_tween):
			_hit_tween.kill()
		_hit_tween = create_tween()
		_hit_tween.tween_property(sprite, "modulate", _status_tint(), 0.14)
		return
	if is_instance_valid(_hit_tween):
		_hit_tween.kill()
	if not posture_broken() and (not boss or state not in [State.WINDUP, State.ATTACK]):
		_set_state(State.RECOVER, true)
	var recoil_direction := direction.slide(Vector3.UP)
	if not recoil_direction.is_zero_approx():
		_recoil_velocity = recoil_direction.normalized() * 3.5
	sprite.modulate = Color(3.0, 2.2, 1.2, 1)
	model.scale = Vector3(0.9, 0.96, 0.9)
	model.position = direction * 0.12
	_hit_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(sprite, "modulate", _status_tint(), 0.18)
	_hit_tween.tween_property(model, "scale", Vector3.ONE, 0.18)
	_hit_tween.tween_property(model, "position", Vector3.ZERO, 0.18)
