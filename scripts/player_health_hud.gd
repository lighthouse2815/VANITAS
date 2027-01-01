extends CanvasLayer

@onready var player: CharacterBody3D = get_parent()
@onready var bar: ProgressBar = $Health/Bar
@onready var energy_bar := bar.duplicate() as ProgressBar
@onready var label: Label = $Health/Value
@onready var death_label: Label = $Death
@onready var skills: Control = $Health/Skills
var _cooling := false
const COLORS := ["a8dcff", "ebca83", "6deac7", "e4bbff", "ff935e", "76dfff", "c5a2ff", "81eaa1"]


func _ready() -> void:
	skills.draw.connect(_draw_skills)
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
	skills.visible = not player.is_dead
	skills.position.y = -152.0 if $Health.anchor_top == 1.0 else 64.0
	var cooling: bool = player._guard_cooldown > 0 or player._dash_cooldown > 0 or player._special_cooldown > 0 \
		or player.roll_cooldown.time_left > 0 or player._spell_cooldowns.max() > 0
	if cooling or _cooling:
		skills.queue_redraw()
	_cooling = cooling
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


func _draw_skills() -> void:
	var keys := ["Space" if OS.has_feature("web") else "Ctrl", "Phải", "Shift+Trái", "Q", "1", "2", "3", "4"]
	var remaining := [player.roll_cooldown.time_left, player._guard_cooldown, player._dash_cooldown, player._special_cooldown]
	var durations := [player.roll_cooldown.wait_time, player.GUARD_COOLDOWN, player.DASH_COOLDOWN, player.SPECIAL_COOLDOWN]
	remaining.append_array(player._spell_cooldowns)
	durations.append_array(player.spell_durations)
	var font := skills.get_theme_default_font()
	for i in keys.size():
		var center := Vector2(34 + 68 * (i % 4), 24 if i < 4 else 98)
		var color := Color(COLORS[i])
		var left := float(remaining[i])
		skills.draw_circle(center, 24, Color("101321eb"), true, -1, true)
		skills.draw_arc(center, 22, 0, TAU, 48, Color(color, 0.24), 3, true)
		var fraction := clampf(left / float(durations[i]), 0.0, 1.0) if left > 0 else 1.0
		skills.draw_arc(center, 22, -PI / 2, TAU * fraction - PI / 2, 48, color, 3, true)
		_draw_skill_icon(i, center, color if left <= 0 else Color(color, 0.18))
		if left > 0:
			var seconds := "%.1f" % (ceilf(left * 10.0) / 10.0)
			skills.draw_string(font, center + Vector2(-24, 6), seconds, HORIZONTAL_ALIGNMENT_CENTER, 48, 16, Color.WHITE)
		var key_pos := center + Vector2(-34, 41)
		skills.draw_string_outline(font, key_pos, keys[i], HORIZONTAL_ALIGNMENT_CENTER, 68, 13, 4, Color.BLACK)
		skills.draw_string(font, key_pos, keys[i], HORIZONTAL_ALIGNMENT_CENTER, 68, 13, Color.WHITE)


func _draw_skill_icon(index: int, center: Vector2, color: Color) -> void:
	skills.draw_set_transform(center)
	match index:
		0: # Lăn né
			skills.draw_arc(Vector2.ZERO, 11, -PI / 2, PI, 28, color, 2.5, true)
			skills.draw_polyline(PackedVector2Array([Vector2(-15, -5), Vector2(-11, 1), Vector2(-5, -4)]), color, 2.5, true)
		1: # Khiên
			skills.draw_polyline(PackedVector2Array([Vector2(0,-12), Vector2(10,-8), Vector2(8,5), Vector2(0,12), Vector2(-8,5), Vector2(-10,-8), Vector2(0,-12)]), color, 2.5, true)
		2:
			for x in [-10, 0]:
				skills.draw_polyline(PackedVector2Array([Vector2(x,-9), Vector2(x+9,0), Vector2(x,9)]), color, 3, true)
		3:
			skills.draw_circle(Vector2.ZERO, 12, color, true, -1, true)
			skills.draw_circle(Vector2(5,-4), 10, Color("101321"), true, -1, true)
		4:
			skills.draw_colored_polygon(PackedVector2Array([Vector2(-10,5), Vector2(-5,-7), Vector2(-3,0), Vector2(3,-14), Vector2(10,4), Vector2(6,11), Vector2(-4,12)]), color)
		5:
			for angle in [0.0, PI / 3, -PI / 3]:
				var tip := Vector2.UP.rotated(angle) * 13
				skills.draw_line(-tip, tip, color, 2.5, true)
		6:
			skills.draw_colored_polygon(PackedVector2Array([Vector2(2,-13), Vector2(-10,2), Vector2(-1,2), Vector2(-4,14), Vector2(11,-3), Vector2(2,-3), Vector2(8,-13)]), color)
		7:
			skills.draw_line(Vector2(-11,0), Vector2(11,0), color, 6)
			skills.draw_line(Vector2(0,-11), Vector2(0,11), color, 6)
	skills.draw_set_transform(Vector2.ZERO)
