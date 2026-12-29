extends CharacterBody3D

@export var camera: Camera3D
@export_range(0.1, 20.0, 0.1) var move_speed: float = 4.5
@export_range(0.1, 100.0, 0.1) var acceleration: float = 24.0

@onready var model: Node3D = $Model


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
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

	if not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, heading, minf(14.0 * delta, 1.0))

	move_and_slide()
