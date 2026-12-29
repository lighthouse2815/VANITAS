extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var spawn_transform: Transform3D = player.transform


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_player"):
		player.transform = spawn_transform
		player.velocity = Vector3.ZERO
		player.get_node("Model").rotation = Vector3.ZERO
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quit_game"):
		get_tree().quit()
