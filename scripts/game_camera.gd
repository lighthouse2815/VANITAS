extends Camera3D

@export_range(15.0, 60.0, 1.0) var closest_fov: float = 22.0
@export_range(20.0, 80.0, 1.0) var widest_fov: float = 48.0


func _unhandled_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		fov = clampf(fov - 2.0, closest_fov, widest_fov)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		fov = clampf(fov + 2.0, closest_fov, widest_fov)
	else:
		return
	get_viewport().set_input_as_handled()
