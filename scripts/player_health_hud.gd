extends CanvasLayer

@onready var player: CharacterBody3D = get_parent()
@onready var bar: ProgressBar = $Health/Bar
@onready var label: Label = $Health/Value
@onready var death_label: Label = $Death


func _ready() -> void:
	player.connect("health_changed", _update_health)
	player.connect("died", _show_death)


func _update_health(current: int, maximum: int) -> void:
	bar.max_value = maximum
	bar.value = current
	label.text = "Sinh lực · %d / %d" % [current, maximum]
	death_label.visible = current == 0


func _show_death() -> void:
	death_label.show()
