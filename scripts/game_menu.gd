extends CanvasLayer

const GOLD := Color("efce89")
const PAGES := {KEY_I: "Túi đồ", KEY_C: "Nhân vật", KEY_F1: "Điều khiển", KEY_F2: "Cài đặt"}
var page := 0
var content := VBoxContainer.new()
var buttons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	hide()
	var shade := ColorRect.new()
	shade.color = Color("080b13ba")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1120, 660)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("141923fa")
	style.border_color = Color("bb955a")
	style.set_border_width_all(2)
	style.set_content_margin_all(40)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	panel.add_child(row)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 300
	nav.add_theme_constant_override("separation", 8)
	row.add_child(nav)
	_label(nav, "V A N I T A S", 36, GOLD)
	_button(nav, "Esc    Tiếp tục", _close)
	for key: int in PAGES:
		buttons[key] = _button(nav, OS.get_keycode_string(key) + "    " + PAGES[key], _open.bind(key))
	_button(nav, "Thoát trò chơi", get_tree().quit)
	row.add_child(VSeparator.new())
	content.add_theme_constant_override("separation", 16)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)


func _label(parent: Control, text: String, size := 24, color := Color("e5e3dc")) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 54
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if key != KEY_ESCAPE and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
		return
	if key == KEY_F11:
		_fullscreen()
	elif visible and (key == KEY_ESCAPE or key == page):
		_close()
	elif key == KEY_ESCAPE or PAGES.has(key):
		var scene := get_tree().current_scene
		if not scene or not scene.has_node("Player/HealthHUD") or (not visible and get_tree().paused):
			return
		_open(KEY_F1 if key == KEY_ESCAPE else key)
	else:
		return
	get_viewport().set_input_as_handled()


func _close() -> void:
	hide()
	get_tree().paused = false


func _open(key: int) -> void:
	page = key
	get_tree().paused = true
	show()
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	for id: int in buttons:
		buttons[id].modulate = GOLD if id == key else Color.WHITE
	buttons[key].grab_focus()
	_label(content, PAGES[key], 34, GOLD)
	content.add_child(HSeparator.new())
	var player = get_tree().current_scene.get_node("Player")
	match key:
		KEY_I:
			_label(content, "TRANG BỊ", 20, GOLD)
			_label(content, "Kiếm ronin    ·    Đang trang bị")
			_label(content, "Sát thương mỗi đòn    %d" % player.attack_damage)
			content.add_child(HSeparator.new())
			_label(content, "VẬT PHẨM TIÊU HAO", 20, GOLD)
			_label(content, "Thuốc hồi sức    × %d" % player.potions)
			_label(content, "Sinh lực    %d / %d" % [player.health, player.max_health])
			var drink := _button(content, "Dùng thuốc    +%d sinh lực" % player.POTION_HEAL, func():
				player.drink_potion()
				_open(KEY_I))
			drink.disabled = player.is_dead or player.potions <= 0 or player.health >= player.max_health
		KEY_C:
			_label(content, "Ronin    /    Kiếm sĩ", 28, GOLD)
			_label(content, "Sinh lực    %d / %d" % [player.health, player.max_health])
			var bar := ProgressBar.new()
			bar.max_value = player.max_health
			bar.value = player.health
			bar.show_percentage = false
			bar.custom_minimum_size.y = 18
			content.add_child(bar)
			_label(content, "Sát thương    %d" % player.attack_damage)
			_label(content, "Đi bộ    %.1f m/s     ·     Chạy    %.1f m/s" % [player.move_speed, player.run_speed])
			_label(content, "Lăn né    %.1f m/s" % player.roll_speed)
			_label(content, "Miễn sát thương khi lăn    %.2f giây" % player.roll_invulnerability_duration)
		KEY_F1:
			_label(content, "WASD / Mũi tên     Di chuyển\nShift     Chạy nhanh\nSpace     Nhảy\nCtrl     Lăn né\nChuột trái     Chém kiếm\nF     Rút hoặc tra kiếm\nE     Tương tác\nN / P     Đổi buổi / Dừng đồng hồ\nR     Về điểm đầu\nShift + R     Thoát kẹt ở New Delsta\nF11     Toàn màn hình")
		KEY_F2:
			var full := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
			_button(content, "F11    Toàn màn hình    ·    " + ("Bật" if full else "Tắt"), _fullscreen)
			var sync := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
			_button(content, "Đồng bộ dọc    ·    " + ("Bật" if sync else "Tắt"), func():
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if sync else DisplayServer.VSYNC_ENABLED)
				_open(KEY_F2))
			_label(content, "Âm lượng tổng")
			var volume := HSlider.new()
			volume.value = AudioServer.get_bus_volume_linear(0) * 100
			volume.value_changed.connect(func(value: float): AudioServer.set_bus_volume_linear(0, value / 100))
			content.add_child(volume)


func _fullscreen() -> void:
	var window := get_window()
	var full := window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	window.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
	if visible and page == KEY_F2:
		_open(KEY_F2)
