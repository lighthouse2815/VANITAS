extends CharacterBody3D

@export var camera: Camera3D
@export_range(0.1, 20.0, 0.1) var move_speed: float = 4.5
@export_range(0.1, 100.0, 0.1) var acceleration: float = 24.0
@export_range(1, 1000, 1) var attack_damage: int = 20

@onready var sprite: AnimatedSprite3D = $Model/Sprite
@onready var attack_pivot: Node3D = $AttackPivot
@onready var attack_animation: AnimationPlayer = $AttackAnimation
@onready var attack_hitbox: ShapeCast3D = $AttackPivot/Hitbox
@onready var attack_cooldown: Timer = $AttackCooldown

var facing: String = "down"
var attack_active: bool = false
var attack_direction := Vector3.FORWARD
var _hit_ids: Array[int] = []


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		var mouse_event := event as InputEventMouseButton
		var mouse_position := mouse_event.position if mouse_event != null else get_viewport().get_mouse_position()
		_start_attack(mouse_position)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if attack_animation.is_playing():
		input = Vector2.ZERO
	var direction := Vector3(input.x, 0.0, input.y)
	if is_instance_valid(camera):
		var right := camera.global_basis.x
		var backward := camera.global_basis.z
		right.y = 0.0
		backward.y = 0.0
		direction = right.normalized() * input.x + backward.normalized() * input.y

	velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	if not attack_animation.is_playing():
		if not input.is_zero_approx():
			_set_facing(input)
			sprite.play("walk_" + facing)
		else:
			sprite.play("idle_" + facing)

	move_and_slide()
	if attack_active:
		_apply_attack_hits()


func cancel_attack() -> void:
	attack_animation.stop()
	attack_cooldown.stop()
	attack_active = false
	attack_pivot.hide()
	$AttackPivot/Trail.hide()
	$Model.scale = Vector3.ONE
	_hit_ids.clear()


func _start_attack(mouse_position: Vector2) -> void:
	if not is_instance_valid(camera) or not attack_cooldown.is_stopped() or attack_animation.is_playing():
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
	attack_direction = direction.normalized()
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
	if absf(input.x) > absf(input.y):
		facing = "right" if input.x > 0.0 else "left"
	else:
		facing = "down" if input.y > 0.0 else "up"
