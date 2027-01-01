extends Node3D

@export_range(0, 0.05, 0.001) var amplitude := 0.012
@onready var rest: Basis = $Model.basis
var time := 0.0


func _process(delta: float) -> void:
	time += delta
	var angle := sin(time * 1.7 + global_position.x * 0.4) * amplitude
	$Model.basis = Basis(Vector3.RIGHT, angle) * rest
