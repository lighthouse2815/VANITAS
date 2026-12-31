extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal died
signal footstep

const FACING_DIRECTIONS := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
const SPRITE_DIRECTIONS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
# Canvas 260×192, cùng gốc chân và chiều cao thế giới với bộ 80 px trước đây.
const SPRITE_OFFSET := Vector2(6.419753, 70.4)
const JUMP_FRAME_LIFT := [0.0, 6.4, 25.6, 16.0, 0.0, 0.0]

@export var camera: Camera3D
@export_range(1, 1000, 1) var max_health: int = 100
@export_range(0.1, 20.0, 0.1) var move_speed: float = 4.5
@export_range(0.1, 20.0, 0.1) var run_speed: float = 7.5
@export_range(0.1, 100.0, 0.1) var acceleration: float = 24.0
@export_range(1, 1000, 1) var attack_damage: int = 20
@export_range(1.0, 20.0, 0.5) var roll_speed: float = 10.0
@export_range(0.0, 1.0, 0.01) var roll_invulnerability_duration: float = 0.24
@export_range(1.0, 10.0, 0.1) var jump_speed: float = 5.5
@export_range(0.0, 0.6, 0.01) var max_step_height: float = 0.0

@onready var model: Node3D = $Model
@onready var sprite: AnimatedSprite3D = $Model/Sprite
@onready var attack_pivot: Node3D = $AttackPivot
@onready var attack_animation: AnimationPlayer = $AttackAnimation
@onready var attack_hitbox: ShapeCast3D = $AttackPivot/Hitbox
@onready var attack_cooldown: Timer = $AttackCooldown
@onready var roll_duration: Timer = $RollDuration
@onready var roll_cooldown: Timer = $RollCooldown
@onready var jump_animation: AnimationPlayer = $JumpAnimation
@onready var ground_probe: RayCast3D = $GroundProbe
@onready var shadow: MeshInstance3D = $Shadow
@onready var _model_rest: Transform3D = model.transform
@onready var _sprite_rest: Transform3D = sprite.transform

# The same traveller moves between scenes during one session.
static var potions := 3
const LEVEL_XP := [0, 30, 80, 150, 240, 350]
const HP_PER_LEVEL := 8
const DAMAGE_PER_LEVEL := 2
enum Stance { FLAME, SPRING, WIND }
const STANCES := ["Liệt Hỏa", "Thanh Tuyền", "Tật Phong"]
static var stance := Stance.FLAME
static var experience := 0
static var gold := 36
static var sharpened := false
const GEAR := {
	"armor": {"name": "Giáp da", "price": 14, "effect": "−3 sát thương nhận vào"},
	"fang": {"name": "Nanh Sói", "price": 15, "effect": "Chí mạng ×1,5 → ×2"},
	"ring": {"name": "Nhẫn Ưng", "price": 18, "effect": "Chí mạng 15% → 25%"},
}
# Missing keys are unowned. A false value keeps an unequipped item in the bag.
static var equipment := {}
var critical_chance: float:
	get:
		return 0.25 if equipment.get("ring", false) else 0.15
var critical_multiplier: float:
	get:
		return 2.0 if equipment.get("fang", false) else 1.5
var defense: int:
	get:
		return 3 if equipment.get("armor", false) else 0
const POTION_HEAL := 35
var health: int = 0
var is_dead: bool = false
var facing: String = "down"
var attack_active: bool = false
var attack_direction := Vector3.FORWARD
var is_rolling: bool = false
var is_jumping: bool = false
var roll_direction := Vector3.BACK
var _last_direction := Vector3.BACK
var _roll_elapsed: float = 0.0
var _gait_phase: float = 0.0
var _jump_elapsed: float = 0.0
var _landing_remaining: float = 0.0
var _hurt_remaining: float = 0.0
var _death_elapsed: float = 0.0
var _weapon_drawn: bool = false
var _weapon_transition: StringName = &""
var _weapon_elapsed: float = 0.0
var _sheathe_remaining: float = -1.0
var feedback := preload("res://scripts/sword_feedback.gd").new()
var _combo := 0
var _combo_left := 0.0
var _parry_left := 0.0
var _guard_cooldown := 0.0
var _special_cooldown := 0.0
var _special := false
var _counter_left := 0.0
var _notice_left := 0.0
var _hit_ids: Array[int] = []
var _invulnerable_timer: float = 0.0
var _knockback_velocity := Vector3.ZERO
var _flash_tween: Tween
var _spawn_transform: Transform3D


func rank_level() -> int:
	return LEVEL_XP.bsearch(experience, false)


func gain_experience(amount: int) -> void:
	var previous := rank_level()
	if previous == LEVEL_XP.size():
		return
	experience = mini(experience + amount, LEVEL_XP.back())
	var gained := rank_level() - previous
	if gained == 0:
		_notice("+%d kinh nghiệm" % amount, 1.1)
		return
	max_health += gained * HP_PER_LEVEL
	attack_damage += gained * DAMAGE_PER_LEVEL
	if not is_dead:
		health += gained * HP_PER_LEVEL
	health_changed.emit(health, max_health)
	_notice("Lên cấp %d!" % rank_level(), 2.0)


func _ready() -> void:
	max_health += (rank_level() - 1) * HP_PER_LEVEL
	attack_damage += (rank_level() - 1) * DAMAGE_PER_LEVEL
	add_child(feedback)
	add_to_group("players")
	if GameMenu.lantern_rewarded:
		max_health += GameMenu.LANTERN_BONUS
	if sharpened:
		attack_damage += 5
	_spawn_transform = global_transform
	if is_instance_valid(camera):
		$Model/ReadabilityLight.position = camera.global_basis.z.normalized() * 1.8 + Vector3.UP * 0.8
	health = mini(GameMenu.pending_save.get("health", max_health), max_health)
	health_changed.emit(health, max_health)
	_update_sprite()
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event.is_action_pressed("dodge"):
		_start_roll()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump"):
		_start_jump()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("parry"):
		if _guard_cooldown <= 0 and is_on_floor() and not is_rolling and not is_jumping and not attack_animation.is_playing():
			_parry_left = 0.22
			_guard_cooldown = 0.85
			_weapon_drawn = true
			_weapon_transition = &""
			_sheathe_remaining = 1.0
			_notice("Đỡ kiếm", 0.22)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("special_attack"):
		if _special_cooldown <= 0:
			_start_attack(get_viewport().get_mouse_position(), true)
		else:
			_notice("Nguyệt trảm · %.1f s" % _special_cooldown)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		var mouse_event := event as InputEventMouseButton
		var mouse_position := mouse_event.position if mouse_event != null else get_viewport().get_mouse_position()
		_start_attack(mouse_position)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_weapon"):
		_toggle_weapon()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_combo_left = maxf(0.0, _combo_left - delta)
	_parry_left = maxf(0.0, _parry_left - delta)
	_guard_cooldown = maxf(0.0, _guard_cooldown - delta)
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_counter_left = maxf(0.0, _counter_left - delta)
	_notice_left -= delta
	$CombatNotice.visible = _notice_left > 0.0 and not is_dead
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	_hurt_remaining = maxf(_hurt_remaining - delta, 0.0)
	_landing_remaining = maxf(_landing_remaining - delta, 0.0)
	if is_dead:
		_death_elapsed += delta
		_update_sprite()
		if not is_on_floor():
			velocity += get_gravity() * delta
		move_and_slide()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if attack_animation.is_playing() or is_rolling or _parry_left > 0:
		input = Vector2.ZERO
	var direction := _camera_direction(input)
	var speed := run_speed if Input.is_action_pressed("sprint") else move_speed
	if is_rolling:
		velocity.x = roll_direction.x * roll_speed
		velocity.z = roll_direction.z * roll_speed
		_roll_elapsed += delta
	else:
		var rate := acceleration * 2.0 if direction.is_zero_approx() or velocity.dot(direction) < 0.0 else acceleration
		velocity.x = move_toward(velocity.x, direction.x * speed, rate * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, rate * delta)
		if not direction.is_zero_approx():
			_last_direction = direction.normalized()
	if not is_on_floor() or is_jumping:
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 22.0 * delta)
	velocity.x += _knockback_velocity.x
	velocity.z += _knockback_velocity.z

	var before_move := global_position
	var was_on_floor := is_on_floor()
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	var intended_velocity := velocity
	var stepped := _step_up(motion)
	if stepped:
		# The up/forward/down sweep already committed this tick's horizontal travel.
		# Refresh floor state without moving twice or losing speed on the old riser.
		velocity = Vector3.ZERO
		move_and_slide()
		velocity = intended_velocity
	else:
		move_and_slide()
	if max_step_height > 0.0 and (stepped or was_on_floor) and not is_jumping and velocity.y <= 0.0:
		apply_floor_snap()
	var travel := global_position - before_move
	var distance := travel.slide(Vector3.UP).length()
	if max_step_height > 0.0:
		# Keep the capsule on the tread, but ease the sprite across each rise or drop.
		var previous_offset := model.position.y - _model_rest.origin.y
		var offset := previous_offset
		if was_on_floor and is_on_floor() and not is_jumping and absf(travel.y) <= max_step_height:
			offset -= travel.y
		var limit := max_step_height * 0.5
		offset = clampf(offset * exp(-21.0 * delta), -limit, limit)
		model.position.y = _model_rest.origin.y + offset
		if distance > 0.001 and was_on_floor and is_on_floor() and not is_jumping:
			distance = Vector2(distance, travel.y + offset - previous_offset).length()
	var previous_half := int(_gait_phase * 2.0)
	_gait_phase = fmod(_gait_phase + distance / (3.0 if Input.is_action_pressed("sprint") else 3.6), 1.0)
	if previous_half != int(_gait_phase * 2.0) and is_on_floor() and not is_rolling and not is_jumping:
		footstep.emit()
	if is_jumping:
		_jump_elapsed += delta
	if is_jumping and is_on_floor():
		is_jumping = false
		_landing_remaining = 0.16
	ground_probe.force_raycast_update()
	shadow.visible = ground_probe.is_colliding()
	if shadow.visible:
		shadow.global_position = ground_probe.get_collision_point() + Vector3.UP * 0.025
		var height := maxf(global_position.y - shadow.global_position.y, 0.0)
		shadow.scale = Vector3.ONE * (1.0 + minf(height, 3.0) * 0.2)
	if not attack_animation.is_playing() and not is_rolling:
		if not input.is_zero_approx():
			_set_facing(input)
	_update_sprite(delta, distance)

	if attack_active:
		_apply_attack_hits()


func _step_up(motion: Vector3) -> bool:
	if max_step_height <= 0.0 or not is_on_floor() or is_jumping or velocity.y > 0.0 or motion.is_zero_approx():
		return false
	if not test_move(global_transform, motion):
		return false
	var floor_cos := cos(floor_max_angle)
	# A rising floor may be the first hit, with a blocking riser just behind it.
	# Validate the complete elevated path instead of skipping walkable first hits.
	if test_move(global_transform, Vector3.UP * max_step_height):
		return false
	var raised := global_transform
	raised.origin.y += max_step_height
	if test_move(raised, motion):
		return false
	raised.origin += motion
	var landing := KinematicCollision3D.new()
	if not test_move(raised, Vector3.DOWN * (max_step_height + floor_snap_length), landing):
		return false
	if not landing.get_collider() is StaticBody3D:
		return false
	var height := max_step_height + landing.get_travel().y
	if landing.get_normal().y < floor_cos:
		# A capsule can touch the tread edge with a steep contact normal.
		# Check the actual tread just past that edge, rather than treating a wall as floor.
		var point := landing.get_position() + motion.normalized() * minf(0.03, motion.length())
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * max_step_height, point - Vector3.UP * max_step_height, 1)
		var tread := get_world_3d().direct_space_state.intersect_ray(query)
		if tread.is_empty() or not tread.collider is StaticBody3D or tread.normal.y < floor_cos:
			return false
		height = tread.position.y - global_position.y
	if height <= 0.01 or height > max_step_height:
		return false
	global_position += motion + Vector3.UP * height
	return true


func cancel_attack(reset_cooldown: bool = true) -> void:
	attack_animation.stop()
	if reset_cooldown:
		attack_cooldown.stop()
	attack_active = false
	attack_pivot.hide()
	$AttackPivot/Trail.hide()
	$Model.scale = Vector3.ONE
	_hit_ids.clear()
	_update_sprite()


func _notice(message: String, duration := 0.6) -> void:
	$CombatNotice.text = message
	_notice_left = duration


func defend_hit(attacker: Node3D) -> bool:
	if is_dead or _invulnerable_timer > 0:
		return false
	if _parry_left > 0:
		_parry_left = 0.0
		attack_cooldown.stop()
		if stance == Stance.SPRING:
			health = mini(max_health, health + 8)
			health_changed.emit(health, max_health)
		attacker.call("take_damage", attack_damage, (attacker.global_position - global_position).normalized())
		feedback.strike(attacker, true)
		_notice("Phản đòn!")
		return true
	if is_rolling and _roll_elapsed < minf(0.12, roll_invulnerability_duration):
		if stance == Stance.WIND:
			_special_cooldown = maxf(0.0, _special_cooldown - 3.0)
		_counter_left = 1.6
		roll_cooldown.stop()
		_notice("Né hoàn hảo · Chém x2")
		return true
	return false


func _start_attack(mouse_position: Vector2, special := false) -> void:
	if _parry_left > 0:
		return
	if is_rolling or is_jumping or not is_on_floor() or not is_instance_valid(camera) or not attack_cooldown.is_stopped() or attack_animation.is_playing():
		return
	var ground := Plane(Vector3.UP, global_position.y)
	var intersection: Variant = ground.intersects_ray(
		camera.project_ray_origin(mouse_position), camera.project_ray_normal(mouse_position)
	)
	if intersection == null:
		return
	var point: Vector3 = intersection
	var direction := (point - global_position).slide(Vector3.UP)
	if direction.is_zero_approx():
		return
	cancel_jump()
	attack_direction = direction.normalized()
	_last_direction = attack_direction
	attack_pivot.rotation.y = atan2(-attack_direction.x, -attack_direction.z)
	_set_facing(mouse_position - camera.unproject_position(global_position))
	velocity.x = 0.0
	velocity.z = 0.0
	_hit_ids.clear()
	attack_active = false
	feedback.slash(special)
	_special = special
	attack_pivot.scale = Vector3.ONE * (1.65 if special else 1.0)
	if special:
		_special_cooldown = 6.0
		_combo_left = 0.0
		_notice("Nguyệt trảm")
	else:
		_combo = _combo % 3 + 1 if _combo_left > 0 else 1
		_combo_left = 1.05
		if _combo > 1:
			_notice("Liên trảm · %d" % _combo, 0.45)
	attack_cooldown.start()
	attack_animation.play("slash")
	attack_animation.advance(0.0)
	_weapon_drawn = true
	_weapon_transition = &""
	_sheathe_remaining = 1.0
	_update_sprite()


func cancel_roll(reset_cooldown: bool = true) -> void:
	roll_duration.stop()
	if reset_cooldown:
		roll_cooldown.stop()
	_finish_roll()


func _start_roll() -> void:
	if _parry_left > 0:
		return
	if is_rolling or is_jumping or not roll_cooldown.is_stopped() or not is_on_floor() or not is_instance_valid(camera):
		return
	cancel_jump()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	roll_direction = _camera_direction(input).normalized() if not input.is_zero_approx() else _last_direction
	if not input.is_zero_approx():
		_set_facing(input)
	_last_direction = roll_direction
	cancel_attack(false)
	is_rolling = true
	_roll_elapsed = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	_update_sprite()
	roll_duration.start()
	roll_cooldown.start()


func _finish_roll() -> void:
	if not is_rolling:
		return
	is_rolling = false
	velocity.x = 0.0
	velocity.z = 0.0
	model.transform = _model_rest
	sprite.transform = _sprite_rest
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_update_sprite()


func _start_jump() -> void:
	if _parry_left > 0:
		return
	if is_jumping or is_rolling or attack_animation.is_playing() or not is_on_floor():
		return
	is_jumping = true
	_jump_elapsed = 0.0
	_landing_remaining = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	velocity.y = jump_speed


func cancel_jump() -> void:
	is_jumping = false
	_jump_elapsed = 0.0
	_landing_remaining = 0.0
	velocity.y = 0.0
	jump_animation.stop()
	model.scale = Vector3.ONE


func reset_movement() -> void:
	_counter_left = 0.0
	_parry_left = 0.0
	_notice_left = 0.0
	_combo_left = 0.0
	cancel_attack()
	cancel_roll()
	cancel_jump()
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_hurt_remaining = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	_sheathe_remaining = -1.0
	_gait_phase = 0.0
	model.position.y = _model_rest.origin.y
	_update_sprite()


func _camera_direction(input: Vector2) -> Vector3:
	if not is_instance_valid(camera):
		return Vector3(input.x, 0.0, input.y)
	var right := camera.global_basis.x
	var backward := camera.global_basis.z
	right.y = 0.0
	backward.y = 0.0
	return right.normalized() * input.x + backward.normalized() * input.y


func _apply_attack_hits() -> void:
	attack_hitbox.force_shapecast_update()
	for index in range(attack_hitbox.get_collision_count()):
		var target := attack_hitbox.get_collider(index) as Node3D
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var identity := target.get_instance_id()
		if _hit_ids.has(identity):
			continue
		var offset := (target.global_position - global_position).slide(Vector3.UP)
		if not offset.is_zero_approx() and offset.normalized().dot(attack_direction) < cos(deg_to_rad(90.0 if _special else 65.0)):
			continue
		var line := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.8, target.global_position + Vector3.UP * 0.8, 1
		)
		if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
			continue
		_hit_ids.append(identity)
		var multiplier: float = 2.5 if _special else [1.0, 1.25, 1.75][_combo - 1]
		if stance == Stance.FLAME and _combo == 3 and not _special:
			multiplier += 0.5
		if _counter_left > 0.0 and not _special:
			multiplier *= 2.0
			_counter_left = 0.0
		var critical := randf() < critical_chance
		if critical:
			multiplier *= critical_multiplier
			_notice("Chí mạng!")
		feedback.strike(target, critical or _special or _combo == 3)
		target.call("take_damage", roundi(attack_damage * multiplier), attack_direction)


func _set_facing(input: Vector2) -> void:
	if not input.is_zero_approx():
		var sector := posmod(roundi(input.angle() / (PI / 4.0)), FACING_DIRECTIONS.size())
		facing = FACING_DIRECTIONS[sector]


func _toggle_weapon() -> void:
	if is_rolling or is_jumping or not is_on_floor() or attack_animation.is_playing() or not _weapon_transition.is_empty():
		return
	if not Input.get_vector("move_left", "move_right", "move_forward", "move_backward").is_zero_approx():
		return
	_weapon_transition = &"sheath" if _weapon_drawn else &"draw"
	_weapon_elapsed = 0.0
	_sheathe_remaining = -1.0
	_update_sprite()


func _update_sprite(delta: float = 0.0, distance: float = 0.0) -> void:
	sprite.flip_h = false
	sprite.offset = SPRITE_OFFSET
	if is_dead:
		_show_sprite_time("death", _death_elapsed)
	elif attack_animation.is_playing():
		var elapsed := attack_animation.current_animation_position
		# Khớp frame gây sát thương với cửa sổ hitbox 0,09–0,23 giây hiện có.
		var clip_time: float
		if elapsed < 0.09:
			clip_time = remap(elapsed, 0.0, 0.09, 0.0, 10.0 / 60.0)
		elif elapsed < 0.23:
			clip_time = remap(elapsed, 0.09, 0.23, 10.0 / 60.0, 12.0 / 60.0)
		else:
			clip_time = remap(elapsed, 0.23, 0.42, 12.0 / 60.0, 25.0 / 60.0)
		_show_sprite_time("attack", clip_time)
	elif _hurt_remaining > 0.0:
		_show_sprite_time("hurt", 0.25 - _hurt_remaining)
	elif is_rolling:
		_show_sprite_time("dodge", _roll_elapsed / roll_duration.wait_time * (20.0 / 60.0))
	elif is_jumping:
		var frame_index := 2 if velocity.y > 0.0 else 3
		if _jump_elapsed < 0.1:
			frame_index = 0 if _jump_elapsed < 0.05 else 1
		_show_sprite_frame("jump", frame_index)
		# Chỉ dùng độ cao vật lý, bù phần bay đã vẽ sẵn trong frame.
		sprite.offset.y -= JUMP_FRAME_LIFT[frame_index]
	elif _landing_remaining > 0.0:
		_show_sprite_frame("jump", 4)
	elif distance > 0.001 and Vector2(velocity.x, velocity.z).length() > 0.1:
		_weapon_drawn = false
		_weapon_transition = &""
		var running := Input.is_action_pressed("sprint")
		_show_sprite_time("run" if running else "walk", _gait_phase * (0.4 if running else 0.8))
	elif not _weapon_transition.is_empty():
		_weapon_elapsed += delta
		_show_sprite_time(String(_weapon_transition), _weapon_elapsed)
		if _weapon_elapsed >= 0.45:
			_weapon_drawn = _weapon_transition == &"draw"
			_weapon_transition = &""
	elif _weapon_drawn:
		_play_sprite_loop("armed_idle")
		if _sheathe_remaining >= 0.0:
			_sheathe_remaining -= delta
			if _sheathe_remaining <= 0.0:
				_weapon_transition = &"sheath"
				_weapon_elapsed = 0.0
	else:
		_play_sprite_loop("idle")


func _sprite_clip(action: String) -> StringName:
	return StringName(action + "_" + SPRITE_DIRECTIONS[FACING_DIRECTIONS.find(facing)])


func _play_sprite_loop(action: String) -> void:
	var clip := _sprite_clip(action)
	if sprite.animation != clip or not sprite.is_playing():
		sprite.play(clip)


func _show_sprite_frame(action: String, frame_index: int, progress: float = 0.0) -> void:
	sprite.animation = _sprite_clip(action)
	sprite.pause()
	sprite.set_frame_and_progress(frame_index, progress)


func _show_sprite_time(action: String, elapsed: float) -> void:
	var clip := _sprite_clip(action)
	var frames := sprite.sprite_frames
	var count := frames.get_frame_count(clip)
	var speed := frames.get_animation_speed(clip)
	for index in range(count):
		var duration := frames.get_frame_duration(clip, index) / speed
		if elapsed < duration or index == count - 1:
			_show_sprite_frame(action, index, clampf(elapsed / duration, 0.0, 1.0))
			return
		elapsed -= duration


func take_damage(amount: int, direction: Vector3) -> void:
	if is_dead or amount <= 0 or _invulnerable_timer > 0.0:
		return
	if is_rolling and _roll_elapsed < roll_invulnerability_duration:
		return
	_combo_left = 0.0
	health = maxi(health - maxi(1, amount - defense), 0)
	health_changed.emit(health, max_health)
	cancel_attack(false)
	cancel_roll(false)
	_weapon_drawn = false
	_weapon_transition = &""
	var kb_dir := direction.slide(Vector3.UP)
	if not kb_dir.is_zero_approx():
		_knockback_velocity = kb_dir.normalized() * 4.5
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	sprite.modulate = Color(1.8, 0.35, 0.35, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	if health == 0:
		is_dead = true
		_invulnerable_timer = 0.0
		reset_movement()
		_death_elapsed = 0.0
		_update_sprite()
		died.emit()
		get_tree().create_timer(1.5).timeout.connect(_revive_at_spawn)
		return
	_invulnerable_timer = 0.7
	_hurt_remaining = 0.25
	_update_sprite()


func drink_potion() -> void:
	if is_dead or health >= max_health or potions <= 0:
		return
	potions -= 1
	health = mini(health + POTION_HEAL, max_health)
	health_changed.emit(health, max_health)


func respawn() -> void:
	is_dead = false
	health = max_health
	_invulnerable_timer = 0.0
	reset_movement()
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	sprite.modulate = Color.WHITE
	_update_sprite()
	health_changed.emit(health, max_health)


func _revive_at_spawn() -> void:
	if not is_dead:
		return
	global_transform = _spawn_transform
	respawn()
	reset_physics_interpolation()
	_invulnerable_timer = 1.0
