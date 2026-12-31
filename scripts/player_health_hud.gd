extends CanvasLayer

@onready var player: CharacterBody3D = get_parent()
@onready var bar: ProgressBar = $Health/Bar
@onready var label: Label = $Health/Value
@onready var death_label: Label = $Death


func _ready() -> void:
	GameMenu.destination = ""
	player.connect("health_changed", _update_health)
	player.connect("died", _show_death)


func _update_health(current: int, maximum: int) -> void:
	bar.max_value = maximum
	bar.value = current
	label.text = "Sinh lực · %d / %d" % [current, maximum]
	death_label.visible = current == 0


func _show_death() -> void:
	death_label.show()


func _process(_delta: float) -> void:
	$Compass.visible = not GameMenu.destination.is_empty() and not player.is_dead
	if not $Compass.visible:
		return
	var scene = get_tree().current_scene
	var here := Vector2(player.position.x, player.position.z)
	var city := scene.has_node("Outskirts")
	if city and scene.indoor_id:
		$Compass.text = "Ra cửa trước  ·  " + GameMenu.destination
		return
	if scene.has_node("Mouth"):
		if scene.room_index() >= 0:
			$Compass.text = "Xuống cửa ra làng  ·  " + GameMenu.destination
			return
		if (here.x > 60) != (GameMenu.target.x > 60):
			GameMenu.destination = ""
			return
	var offset := GameMenu.target - here
	var direction := Vector2(offset.y, -offset.x) if city else offset
	var arrows := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	var arrow: String = arrows[posmod(roundi(direction.angle() / (PI / 4)), 8)]
	if offset.length() < 1.5:
		$Compass.text = "Đã tới  ·  " + GameMenu.destination
	else:
		$Compass.text = "%s   %s  ·  %.0f m" % [arrow, GameMenu.destination, offset.length()]
