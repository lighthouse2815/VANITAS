extends Node3D
## Partial mesh-emitter adaptation. No gameplay or damage is applied.

signal finished

@export var autoplay: bool = true
@export var start_times: PackedFloat32Array = []
@export var duration: float = 1.0
var _generation: int = 0


func _ready() -> void:
	stop()
	if autoplay:
		call_deferred("play")


func play() -> void:
	stop()
	var generation := _generation
	var animation := get_node_or_null("RotationPlayer") as AnimationPlayer
	if animation != null:
		animation.play("rotation")
		animation.advance(0.0)
	var index := 0
	for child in get_children():
		if child is CPUParticles3D:
			_start_particle(child, start_times[index], generation)
			index += 1
	_finish_after(duration, generation)


func stop() -> void:
	_generation += 1
	var animation := get_node_or_null("RotationPlayer") as AnimationPlayer
	if animation != null:
		animation.stop()
	for child in get_children():
		if child is CPUParticles3D:
			child.emitting = false
			child.visible = false


func _start_particle(particle: CPUParticles3D, delay: float, generation: int) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_inside_tree() or generation != _generation:
		return
	particle.visible = true
	particle.emitting = true
	particle.restart()


func _finish_after(seconds: float, generation: int) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if is_inside_tree() and generation == _generation:
		finished.emit()
