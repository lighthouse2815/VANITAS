extends StaticBody3D


func _ready() -> void:
	var animation: AnimationPlayer = $AnimationPlayer
	animation.play(&"flicker")
	var phase := global_position.x * 0.37 + global_position.z * 0.19
	animation.seek(fposmod(phase, animation.get_animation(&"flicker").length), true)
