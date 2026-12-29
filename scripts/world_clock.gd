extends Node

@export_range(60.0, 3600.0, 30.0) var cycle_seconds: float = 480.0

var hour: float = 20.0
var paused: bool = false


func _process(delta: float) -> void:
	if not paused:
		hour = fposmod(hour + delta * 24.0 / cycle_seconds, 24.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_time"):
		var phases := [6.0, 12.0, 18.0, 22.0, 30.0]
		for phase in phases:
			if phase > hour + 0.1:
				hour = fposmod(phase, 24.0)
				break
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_time"):
		paused = not paused
		get_viewport().set_input_as_handled()
