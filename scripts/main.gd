extends Node3D

@export var camera_bounds := Rect2(-5.5, -5.5, 11.0, 17.5)
@export_range(1.0, 20.0, 0.5) var camera_follow_speed: float = 8.0

@onready var player: CharacterBody3D = $Player
@onready var spawn_transform: Transform3D = player.transform
@onready var camera_rig: Node3D = $CameraRig


func _process(delta: float) -> void:
	var destination := Vector3(
		clampf(player.position.x, camera_bounds.position.x, camera_bounds.end.x),
		0.8,
		clampf(player.position.z, camera_bounds.position.y, camera_bounds.end.y)
	)
	camera_rig.position = camera_rig.position.lerp(destination, 1.0 - exp(-camera_follow_speed * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_player"):
		player.transform = spawn_transform
		player.velocity = Vector3.ZERO
		camera_rig.position = Vector3(player.position.x, 0.8, player.position.z)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quit_game"):
		get_tree().quit()
