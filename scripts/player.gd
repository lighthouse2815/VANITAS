extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal died

const FACING_DIRECTIONS := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]

@export var camera: Camera3D
@export_range(1, 1000, 1) var max_health: int = 100
@export_range(0.1, 20.0, 0.1) var move_speed: float = 4.5
@export_range(0.1, 20.0, 0.1) var run_speed: float = 7.5
@export_range(0.1, 100.0, 0.1) var acceleration: float = 24.0
@export_range(1, 1000, 1) var attack_damage: int = 20
@export_range(1.0, 20.0, 0.5) var roll_speed: float = 10.0
@export_range(0.0, 1.0, 0.01) var roll_invulnerability_duration: float = 0.24
@export_range(1.0, 10.0, 0.1) var jump_speed: float = 5.5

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
var _roll_spin: float = 1.0
var _hit_ids: Array[int] = []
var _invulnerable_timer: float = 0.0
var _knockback_velocity := Vector3.ZERO
var _flash_tween: Tween
var _spawn_transform: Transform3D


func _ready() -> void:
	add_to_group("players")
	_spawn_transform = global_transform
	health = max_health
	health_changed.emit(health, max_health)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event.is_action_pressed("dodge"):
		_start_roll()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump"):
		_start_jump()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		var mouse_event := event as InputEventMouseButton
		var mouse_position := mouse_event.position if mouse_event != null else get_viewport().get_mouse_position()
		_start_attack(mouse_position)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	if is_dead:
		if not is_on_floor():
			velocity += get_gravity() * delta
		move_and_slide()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if attack_animation.is_playing() or is_rolling:
		input = Vector2.ZERO
	var direction := _camera_direction(input)
	var speed := run_speed if Input.is_action_pressed("sprint") else move_speed
	if is_rolling:
		velocity.x = roll_direction.x * roll_speed
		velocity.z = roll_direction.z * roll_speed
		_roll_elapsed += delta
		var progress := clampf(_roll_elapsed / roll_duration.wait_time, 0.0, 1.0)
		sprite.rotation.z = _roll_spin * progress * TAU
		model.position.y = _sprite_rest.origin.y + sin(progress * PI) * 0.12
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

	move_and_slide()
	if is_jumping and is_on_floor():
		is_jumping = false
		jump_animation.play("land")
	ground_probe.force_raycast_update()
	shadow.visible = ground_probe.is_colliding()
	if shadow.visible:
		shadow.global_position = ground_probe.get_collision_point() + Vector3.UP * 0.025
		var height := maxf(global_position.y - shadow.global_position.y, 0.0)
		shadow.scale = Vector3.ONE * (1.0 + minf(height, 3.0) * 0.2)
	if not attack_animation.is_playing() and not is_rolling:
		if not input.is_zero_approx():
			_set_facing(input)
		var moving_speed := get_real_velocity().slide(Vector3.UP).length()
		if not is_on_floor():
			sprite.play("run_" + facing)
			sprite.pause()
			sprite.frame = 1
		elif moving_speed > 0.1:
			var animation_name := ("run_" if Input.is_action_pressed("sprint") else "walk_") + facing
			var frame := sprite.frame
			var progress := sprite.frame_progress
			var preserve_step := sprite.animation != animation_name and (
				sprite.animation.begins_with("walk_") or sprite.animation.begins_with("run_")
			)
			sprite.play(animation_name, clampf(moving_speed / speed, 0.1, 1.0))
			if preserve_step:
				sprite.set_frame_and_progress(frame, progress)
		else:
			sprite.play("idle_" + facing)

	if attack_active:
		_apply_attack_hits()


func cancel_attack(reset_cooldown: bool = true) -> void:
	attack_animation.stop()
	if reset_cooldown:
		attack_cooldown.stop()
	attack_active = false
	attack_pivot.hide()
	$AttackPivot/Trail.hide()
	$Model.scale = Vector3.ONE
	_hit_ids.clear()


func _start_attack(mouse_position: Vector2) -> void:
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
	sprite.play("idle_" + facing)
	velocity.x = 0.0
	velocity.z = 0.0
	_hit_ids.clear()
	attack_active = false
	attack_cooldown.start()
	attack_animation.play("slash")
	attack_animation.advance(0.0)


func cancel_roll(reset_cooldown: bool = true) -> void:
	roll_duration.stop()
	if reset_cooldown:
		roll_cooldown.stop()
	_finish_roll()


func _start_roll() -> void:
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
	_roll_spin = -1.0 if roll_direction.dot(camera.global_basis.x) > 0.0 else 1.0
	model.position = _sprite_rest.origin
	model.global_basis = camera.global_basis.orthonormalized()
	sprite.position = Vector3.ZERO
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.play("idle_" + facing)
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
	sprite.play("idle_" + facing)


func _start_jump() -> void:
	if is_jumping or is_rolling or attack_animation.is_playing() or not is_on_floor():
		return
	is_jumping = true
	velocity.y = jump_speed
	jump_animation.play("takeoff")


func cancel_jump() -> void:
	is_jumping = false
	velocity.y = 0.0
	jump_animation.stop()
	model.scale = Vector3.ONE


func reset_movement() -> void:
	cancel_attack()
	cancel_roll()
	cancel_jump()
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO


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
		if not offset.is_zero_approx() and offset.normalized().dot(attack_direction) < cos(deg_to_rad(65.0)):
			continue
		var line := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.8, target.global_position + Vector3.UP * 0.8, 1
		)
		if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
			continue
		_hit_ids.append(identity)
		target.call("take_damage", attack_damage, attack_direction)


func _set_facing(input: Vector2) -> void:
	if not input.is_zero_approx():
		var sector := posmod(roundi(input.angle() / (PI / 4.0)), FACING_DIRECTIONS.size())
		facing = FACING_DIRECTIONS[sector]


func take_damage(amount: int, direction: Vector3) -> void:
	if is_dead or amount <= 0 or _invulnerable_timer > 0.0:
		return
	if is_rolling and _roll_elapsed < roll_invulnerability_duration:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	cancel_attack(false)
	cancel_roll(false)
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
		sprite.pause()
		died.emit()
		get_tree().create_timer(1.5).timeout.connect(_revive_at_spawn)
		return
	_invulnerable_timer = 0.7


func respawn() -> void:
	is_dead = false
	health = max_health
	_invulnerable_timer = 0.0
	reset_movement()
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	sprite.modulate = Color.WHITE
	sprite.play("idle_" + facing)
	health_changed.emit(health, max_health)


func _revive_at_spawn() -> void:
	if not is_dead:
		return
	global_transform = _spawn_transform
	respawn()
	_invulnerable_timer = 1.0
