extends CanvasLayer

@onready var player: CharacterBody3D = get_parent()
@onready var bar: ProgressBar = $Health/Bar
@onready var energy_bar := bar.duplicate() as ProgressBar
@onready var label: Label = $Health/Value
@onready var death_label: Label = $Death


func _ready() -> void:
	$Health.add_child(energy_bar)
	energy_bar.offset_top = 46
	energy_bar.offset_bottom = 52
	var fill := bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	fill.bg_color = Color("ffcb57")
	energy_bar.add_theme_stylebox_override("fill", fill)
	GameMenu.destination = ""
	player.connect("health_changed", _update_health)
	player.connect("died", _show_death)


func _update_health(current: int, maximum: int) -> void:
	bar.max_value = maximum
	bar.value = current
	_update_caption()
	death_label.visible = current == 0


func _show_death() -> void:
	death_label.show()


var _energy := -1


func _update_caption() -> void:
	_energy = GameMenu.supplies.energy
	energy_bar.value = _energy
	label.text = "HP %d/%d    ·    U  %d%%" % [player.health, player.max_health, _energy]
	label.modulate = Color("ffda76") if _energy == 100 else Color.WHITE


func _process(_delta: float) -> void:
	if _energy != GameMenu.supplies.energy:
		_update_caption()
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
