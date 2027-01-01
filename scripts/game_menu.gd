extends CanvasLayer

const SHARPEN_PRICE := 16
const LANTERN_BONUS := 15
const GOLD := Color("efce89")
const Slots := preload("res://scripts/save_slots.gd")
const PAGES := {KEY_F5: "Lưu và tải", KEY_I: "Túi đồ", KEY_C: "Nhân vật", KEY_M: "Bản đồ", KEY_J: "Nhật ký", KEY_F1: "Điều khiển", KEY_F2: "Cài đặt"}
signal graphics_changed
const QUALITY_NAMES := ["Cao", "Vừa", "Thấp"]
var quality := 0
var stats := Label.new()
var stats_timer := Timer.new()
var camera_shake := true
var temple_completed := false
var subaru_memory := {}
var temple_entry := {}
var rewinding := false
var lantern_started := false
var lantern_rewarded := false
enum Road { LOCKED, BRIDGE, HILL, GATE, RETURN, OPEN }
var road_stage := Road.LOCKED
const ROAD_NAMES := ["Bờ tây Suối Bạc", "Đồi Rừng Bạc", "Cổng New Delsta"]
var chest_open := false
var skeleton_slain := false
var boss_slain := false
const RUNES := ["", "+5% chí mạng", "+2 thủ", "−10% hồi phép"]
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
enum Job { NONE, HUNT, FISH }
var supplies := {"fish": 0, "herb": 0, "ore": 0, "steel": 0, "quality": 0, "temper": 0,
	"home": 0, "decor": 0, "cache": 0, "bond": 0, "renown": 0, "rune": 0,
	"rank": 0, "job": 0, "kills": 0, "tokens": 0, "cores": 0, "sigil": 0,
	"energy": 0, "depth": 0, "layout": 0, "slain": 0, "looted": 0, "dragon": 0, "gull": 0}
var sea_slain := false
var twin_hook := false
var wolf_slain := false
var pending_save := {}
var save_notice := ""
var landmarks := {}
var city_page := 0
const CITY_PAGES := ["Trung tâm", "Phố dân cư", "Phố thợ", "Vườn cao"]
var destination := ""
var target := Vector2.ZERO
var page := 0
var content := VBoxContainer.new()
var buttons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		quality = 2
		InputMap.action_erase_events("dodge")
		var roll_key := InputEventKey.new()
		roll_key.physical_keycode = KEY_SPACE
		InputMap.action_add_event("dodge", roll_key)
		InputMap.action_erase_events("jump")
		var jump_key := InputEventKey.new()
		jump_key.physical_keycode = KEY_V
		InputMap.action_add_event("jump", jump_key)
	var overlay := CanvasLayer.new()
	overlay.layer = 91
	add_child(overlay)
	overlay.add_child(stats)
	stats.set_anchors_preset(Control.PRESET_CENTER_TOP)
	stats.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stats.add_theme_font_size_override("font_size", 22)
	stats.add_theme_constant_override("outline_size", 6)
	stats.hide()
	add_child(stats_timer)
	stats_timer.timeout.connect(_refresh_stats)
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


func _refresh_stats() -> void:
	stats.text = "%d FPS   ·   %d draw calls" % [Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]


func _input(event: InputEvent) -> void:
	if rewinding:
		return
	var active_scene := get_tree().current_scene
	if active_scene and active_scene.has_node("Districts") and active_scene._changing_scene:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if key != KEY_ESCAPE and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
		return
	if key == KEY_O and (visible or not get_tree().paused):
		var scene := get_tree().current_scene
		if not scene or not scene.has_node("Player/HealthHUD"):
			return
		if visible and page == KEY_O:
			_close()
		else:
			open_guild()
	elif key == KEY_F3:
		stats.visible = not stats.visible
		if stats.visible:
			_refresh_stats()
			stats_timer.start(0.5)
		else:
			stats_timer.stop()
	elif key == KEY_F11:
		_fullscreen()
	elif visible and page == KEY_M and key == KEY_TAB and get_tree().current_scene.has_node("Outskirts"):
		if get_tree().current_scene.districts.current:
			return
		city_page = (city_page + 1) % CITY_PAGES.size()
		_open(KEY_M)
	elif visible and page == KEY_M and key >= KEY_0 and key <= KEY_9:
		var number := key - KEY_0
		if number > landmarks.size():
			return
		destination = landmarks.keys()[number - 1] if number else ""
		if number:
			target = landmarks[destination]
		_close()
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
	city_page = 0
	hide()
	get_tree().paused = false


func guild_kill() -> void:
	if supplies.job == Job.HUNT:
		supplies.kills = mini(supplies.kills + 1, 3 + supplies.rank)


func open_guild() -> void:
	var scene = get_tree().current_scene
	var player = scene.get_node("Player")
	var board: bool = scene.has_node("Mouth") and scene.frontier.nearby() == scene.frontier.GUILD and not player.is_dead
	get_tree().paused = true
	show()
	page = KEY_O
	_clear_content()
	_label(content, "Hội mạo hiểm    ·    Hạng " + RANKS[supplies.rank], 32, GOLD)
	_label(content, "%d huy hiệu    ·    %d vàng" % [supplies.tokens, player.gold])
	var goal: int = 3 + supplies.rank
	var payout: int = 10 + 5 * supplies.rank
	var promotion: String = "Lên hạng " + RANKS[supplies.rank + 1] if supplies.rank < 6 else "Hạng tối đa"
	_label(content, "%s    ·    %d vàng và 2 huy hiệu mỗi hợp đồng" % [promotion, payout], 21, GOLD)
	if not supplies.job:
		for job in [Job.HUNT, Job.FISH]:
			var action := "Săn %d quái" % goal if job == Job.HUNT else "Giao %d cá" % goal
			_button(content, action, _guild_action.bind(job)).disabled = not board
	else:
		var hunting: bool = supplies.job == Job.HUNT
		var count: int = supplies.kills if hunting else supplies.fish
		_label(content, "%s    %d / %d" % ["Quái đã hạ" if hunting else "Cá trong túi", count, goal])
		_button(content, "Trả nhiệm vụ", _guild_action.bind(Job.NONE)).disabled = not board or count < goal
	_button(content, "Đổi 2 huy hiệu lấy 1 thép", _guild_action.bind(-1)).disabled = not board or supplies.tokens < 2
	var sigil := "Ấn Tinh Anh · +8% chí mạng" if supplies.sigil else "Đổi 3 lõi lấy Ấn Tinh Anh · +8% chí mạng"
	_button(content, "%s    ·    Có %d lõi" % [sigil, supplies.cores], _guild_action.bind(-2)).disabled = not board or supplies.cores < 3 or supplies.sigil > 0
	var dragon := "Đã hạ" if supplies.dragon else "Đỉnh Tuyết · 18–6h"
	var gull := "Đã hạ" if supplies.gull else "Cảng Lam · Mưa sau Vua Triều"
	if scene.has_node("Mouth"):
		var road = scene.frontier
		if not supplies.dragon and (road.hunters.has(road.PEAK) or road.night_hunt()):
			dragon = "Có mặt ở Đỉnh Tuyết"
		if not supplies.gull and (road.hunters.has(road.PORT) or (road.raining and sea_slain and road.sea_recovery <= 0)):
			gull = "Có mặt ở Cảng Lam"
	_label(content, "Băng Long · %s     /     Hải Ưng · %s" % [dragon, gull], 18, GOLD)
	_label(content, "Bảng hội ở Quán Sóng, phía tây bắc Cảng Lam.  [O] Xem tiến độ", 19)
	_button(content, "Trở lại", _close).grab_focus()


func _guild_action(action: int) -> void:
	var scene = get_tree().current_scene
	var player = scene.get_node("Player")
	if player.is_dead or scene.frontier.nearby() != scene.frontier.GUILD:
		return
	if action == -2 and supplies.cores >= 3 and not supplies.sigil:
		supplies.cores -= 3
		supplies.sigil = 1
	elif action == -1 and supplies.tokens >= 2:
		supplies.tokens -= 2
		supplies.steel += 1
	elif action == Job.NONE and supplies.job:
		var goal: int = 3 + supplies.rank
		if supplies.job == Job.FISH:
			if supplies.fish < goal:
				return
			supplies.fish -= goal
		elif supplies.kills < goal:
			return
		player.gold += 10 + 5 * supplies.rank
		supplies.tokens += 2
		supplies.rank = mini(6, supplies.rank + 1)
		supplies.job = Job.NONE
		supplies.kills = 0
	elif not supplies.job and action in [Job.HUNT, Job.FISH]:
		supplies.job = action
	open_guild()


func open_forge() -> void:
	_open(KEY_I, true)


func _open(key: int, forge := false) -> void:
	page = key
	get_tree().paused = true
	show()
	_clear_content()
	for id: int in buttons:
		buttons[id].modulate = GOLD if id == key else Color.WHITE
	buttons[key].grab_focus()
	if key == KEY_J:
		_button(content, "Nhật ký    /    Cảng Lam · Lời hẹn mùa cá    ›", _port_journal)
	else:
		_label(content, "Lò rèn · Làng Đèn" if forge else PAGES[key], 34, GOLD)
	content.add_child(HSeparator.new())
	var player = get_tree().current_scene.get_node("Player")
	if forge:
		_forge(player)
		return
	match key:
		KEY_F5:
			_save_page(player)
		KEY_I:
			var grade := ""
			if supplies.quality:
				grade = " · %s +%d · %s" % [["", "Tinh xảo", "Hiếm", "Sử thi"][supplies.quality], supplies.temper, RUNES[supplies.rune]]
			_label(content, "Ronin%s · %d sát thương" % [" đã mài" if player.sharpened else "", player.attack_damage] + grade, 21)
			if lantern_rewarded:
				_label(content, "Bùa Đèn    ·    +15 sinh lực tối đa", 21, GOLD)
			for item: String in player.GEAR:
				if player.equipment.has(item):
					var gear: Dictionary = player.GEAR[item]
					var action := "Đang đeo · Tháo" if player.equipment[item] else "Đeo"
					var toggle := _button(content, "%s %s    ·    %s" % [action, gear.name, gear.effect], _toggle_gear.bind(item))
					toggle.disabled = player.is_dead or player.attack_animation.is_playing()

			content.add_child(HSeparator.new())
			_label(content, "%d vàng    ·    Thuốc hồi sức × %d" % [player.gold, player.potions], 24, GOLD)
			_label(content, "Cá × %d   ·   Dược thảo × %d   ·   Quặng × %d   ·   Thép × %d" % [
				supplies.fish, supplies.herb, supplies.ore, supplies.steel], 20, GOLD)
			var drink := _button(content, "Dùng thuốc    +%d sinh lực    ·    %d / %d" % [player.POTION_HEAL, player.health, player.max_health], func():
				player.drink_potion()
				_open(KEY_I))
			drink.disabled = player.is_dead or player.potions <= 0 or player.health >= player.max_health
		KEY_C:
			var level: int = player.rank_level()
			var progress := "Tối đa" if level == player.LEVEL_XP.size() else "%d / %d KN" % [player.experience, player.LEVEL_XP[level]]
			_label(content, "Ronin    ·    Cấp %d    ·    %s" % [level, progress], 28, GOLD)
			_label(content, "Sinh lực    %d / %d" % [player.health, player.max_health])
			var bar := ProgressBar.new()
			bar.max_value = player.max_health
			bar.value = player.health
			bar.show_percentage = false
			bar.custom_minimum_size.y = 18
			content.add_child(bar)
			_label(content, "Sát thương    %d     ·     Chí mạng    %d%%    ×%.1f" % [player.attack_damage, roundi(player.critical_chance * 100), player.critical_multiplier])
			_label(content, "Giảm sát thương mỗi đòn    %d" % player.defense)
			_label(content, "Đi bộ    %.1f m/s     ·     Chạy    %.1f m/s" % [player.move_speed, player.run_speed])
			_label(content, "Danh tiếng    %d     ·     Tình bạn với Hải    %d/3" % [supplies.renown, supplies.bond])
			_label(content, "Lăn né    %.1f m/s     ·     Miễn sát thương    %.2f giây" % [player.roll_speed, player.roll_invulnerability_duration])
			_button(content, "Thế kiếm · " + player.STANCES[player.stance] + "    ›    Đổi thế", _stances)
		KEY_M:
			landmarks.clear()
			var chart := Control.new()
			chart.custom_minimum_size = Vector2(660, 422)
			chart.draw.connect(_draw_map.bind(chart))
			content.add_child(chart)
			var hint := "Chấm xanh · Bạn"
			if get_tree().current_scene.has_node("Outskirts"):
				var district: int = get_tree().current_scene.districts.current
				hint = CITY_PAGES[district] if district else CITY_PAGES[city_page] + " · Tab đổi khu"
			_label(content, hint + "     Phím số · Chỉ hướng     0 · Bỏ ghim", 21, Color("82e7ca"))
		KEY_J:
			_journal()
		KEY_F1:
			var move_keys := "Space     Nhảy\nCtrl     Lăn né đúng lúc để phản kích x2"
			if OS.has_feature("web"):
				move_keys = "V     Nhảy\nSpace     Lăn né đúng lúc để phản kích x2 (đã bỏ Ctrl tránh đóng tab)"
			_label(content, "WASD / Mũi tên     Di chuyển\nShift     Chạy nhanh · Shift + chuột trái     Lướt chém\n" + move_keys + "\nChuột trái     Liên trảm 3 nhát · Kết liễu khi địch vỡ thế\nChuột phải     Đỡ phản đòn\nQ   Nguyệt trảm   ·   U   Tuyệt kỹ   ·   1–4   Phép [H]   ·   K   Kỹ năng\nF     Rút hoặc tra kiếm · Giữ 0,65 giây rồi thả để chém Iai\nE     Tương tác     ·     T     Tinh linh lửa     ·     Shift+T     Đi nhanh qua đèn\nN / P     Đổi buổi / Dừng đồng hồ\nR     Về điểm đầu\nShift + R     Thoát kẹt ở New Delsta\nF11     Toàn màn hình")
		KEY_F2:
			_button(content, "Đồ họa    ·    " + QUALITY_NAMES[quality], func():
				quality = (quality + 1) % QUALITY_NAMES.size()
				get_viewport().scaling_3d_scale = [1.0, 0.85, 0.67][quality]
				get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 0 else Viewport.MSAA_DISABLED
				graphics_changed.emit()
				_open(KEY_F2))
			var full := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
			_button(content, "F11    Toàn màn hình    ·    " + ("Bật" if full else "Tắt"), _fullscreen)
			var sync := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
			_button(content, "Đồng bộ dọc    ·    " + ("Bật" if sync else "Tắt"), func():
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if sync else DisplayServer.VSYNC_ENABLED)
				_open(KEY_F2))
			_button(content, "Rung camera    ·    " + ("Bật" if camera_shake else "Tắt"), func():
				camera_shake = not camera_shake
				_open(KEY_F2))
			_label(content, "Âm lượng tổng")
			var volume := HSlider.new()
			volume.value = AudioServer.get_bus_volume_linear(0) * 100
			volume.value_changed.connect(func(value: float): AudioServer.set_bus_volume_linear(0, value / 100))
			content.add_child(volume)


func _clear_content() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()


func _stances() -> void:
	_clear_content()
	var player = get_tree().current_scene.get_node("Player")
	_label(content, "Thế kiếm", 34, GOLD)
	_label(content, "Chọn một thế kiếm. Bạn có thể đổi miễn phí.", 21)
	var effects := ["Nhát thứ ba gây 225% thay vì 175% sát thương.",
		"Đỡ phản đòn thành công hồi 8 sinh lực.",
		"Né hoàn hảo giảm 3 giây hồi Nguyệt trảm."]
	for i in player.STANCES.size():
		var active: bool = player.stance == i
		var name_text: String = player.STANCES[i] + ("    ·    Đang dùng" if active else "")
		var choice := _button(content, name_text, func():
			player.stance = i
			_open(KEY_C))
		choice.disabled = active or player.is_dead or player.attack_animation.is_playing() or player.is_rolling
		_label(content, effects[i], 21, GOLD)
	_button(content, "Quay lại", _open.bind(KEY_C)).grab_focus()


func _toggle_gear(item: String) -> void:
	var player = get_tree().current_scene.get_node("Player")
	if player.equipment.has(item) and not player.is_dead and not player.attack_animation.is_playing():
		player.equipment[item] = not player.equipment[item]
	_open(KEY_I)


func _forge(player: Node) -> void:
	_label(content, "Bạn có %d vàng" % player.gold, 26, GOLD)
	var offer := "Mài kiếm    ·    +5 sát thương    ·    %d vàng" % SHARPEN_PRICE
	var blade := _button(content, "Kiếm đã mài" if player.sharpened else offer, _purchase.bind("blade"))
	blade.disabled = player.sharpened or player.gold < SHARPEN_PRICE
	for item: String in player.GEAR:
		if item == "tide":
			continue
		var gear: Dictionary = player.GEAR[item]
		if item == "fang" and not wolf_slain:
			_button(content, "Nanh Sói    ·    Hạ Bạch Lang ở Rừng Bạc để mở", _purchase.bind(item)).disabled = true
			continue
		var owned: bool = player.equipment.has(item)
		var price := "Đã mua" if owned else "%d vàng" % gear.price
		var buy := _button(content, "%s    ·    %s    ·    %s" % [gear.name, gear.effect, price], _purchase.bind(item))
		buy.disabled = owned or player.gold < gear.price
	_label(content, "Mua xong sẽ tự đeo. Mở túi đồ để thay trang bị.", 21)
	_button(content, "Xem túi đồ", _open.bind(KEY_I))


func _purchase(item: String) -> void:
	if item == "tide":
		return
	var player = get_tree().current_scene.get_node("Player")
	if player.is_dead or (player.sharpened if item == "blade" else player.equipment.has(item)):
		return
	if item == "fang" and not wolf_slain:
		return
	var price: int = SHARPEN_PRICE if item == "blade" else player.GEAR[item].price
	if player.gold < price:
		return
	player.gold -= price
	if item == "blade":
		player.sharpened = true
		player.attack_damage += 5
	else:
		player.equipment[item] = true
	open_forge()


func _save_page(player: Node) -> void:
	var area := Slots.checkpoint(get_tree().current_scene, player.position)
	var scene := get_tree().current_scene
	var title: String = CITY_PAGES[scene.districts.current] if scene.has_node("Districts") else area
	_label(content, "Điểm tiếp tục · " + title, 22, GOLD)
	for slot in range(1, 4):
		var data := Slots.read(slot)
		var exists := FileAccess.file_exists(Slots.FILE % slot)
		var info := "Không đọc được" if exists else "Trống"
		if not data.is_empty():
			var saved_area: String = CITY_PAGES[int(data.get("city_district", 0))] if data.area == "New Delsta" else data.area
			info = "%s   ·   %s   ·   %d vàng" % [saved_area, data.date, data.gold]
		_label(content, "Ô %d     %s" % [slot, info], 20)
		var row := HBoxContainer.new()
		content.add_child(row)
		_button(row, "Lưu vào ô %d" % slot, _confirm_slot.bind(slot, false)).disabled = player.is_dead or area.is_empty()
		_button(row, "Tải ô %d" % slot, _confirm_slot.bind(slot, true)).disabled = data.is_empty()
	_label(content, save_notice if save_notice else "Tải trong đền sẽ đặt lại mốc tua." if area == "Đền Tro" else "Tiến độ được lưu trên máy này.", 20, GOLD)
	save_notice = ""


func _confirm_slot(slot: int, loading: bool) -> void:
	if not loading and not FileAccess.file_exists(Slots.FILE % slot):
		_use_slot(slot, false)
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Tải ô %d" % slot if loading else "Ghi đè ô %d" % slot
	dialog.dialog_text = "Tiến độ chưa lưu sẽ mất. Tiếp tục?" if loading else "Thay thế bản lưu cũ trong ô này?"
	if loading and Slots.read(slot).get("area") == "Đền Tro":
		dialog.dialog_text += "\nTrận đấu bắt đầu lại. Mốc tua là trạng thái trong ô lưu."
	dialog.ok_button_text = "Tải lại" if loading else "Ghi đè"
	dialog.cancel_button_text = "Hủy"
	add_child(dialog)
	dialog.confirmed.connect(_use_slot.bind(slot, loading))
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered()


func _use_slot(slot: int, loading: bool) -> void:
	var scene := get_tree().current_scene
	if not loading:
		var error := Slots.write(slot, scene, self)
		save_notice = "Đã lưu ô %d" % slot if error == OK else "Không thể lưu · " + error_string(error)
		_open(KEY_F5)
		return
	var data := Slots.read(slot)
	var player = scene.get_node("Player")
	if data.is_empty() or get_tree().change_scene_to_file(Slots.AREAS[data.area]) != OK:
		save_notice = "Không thể tải ô %d" % slot
		_open(KEY_F5)
		return
	temple_entry.clear()
	subaru_memory = data.get("subaru_memory", {}).duplicate()
	restore_journey(player, data)
	_close()


func capture_temple_frame() -> PackedByteArray:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return PackedByteArray()
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return PackedByteArray()
	image.resize(768, 432, Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	return image.save_jpg_to_buffer(0.82)


func remember_temple_entry(scene: Node) -> void:
	temple_entry = Slots.capture(scene, self, "New Delsta")
	temple_entry.city = scene.scene_file_path
	temple_entry.door_frame = capture_temple_frame()


func restore_journey(player: Node, data: Dictionary) -> void:
	destination = ""
	landmarks.clear()
	pending_save = data
	supplies = data.supplies.duplicate()
	road_stage = data.road_stage
	for flag in Slots.QUEST_FLAGS:
		set(flag, data[flag])
	player.talents = data.talents.duplicate()
	player._spirit_active = data.spirit
	player.stance = data.stance
	player.experience = data.experience
	player.gold = data.gold
	player.potions = data.potions
	player.sharpened = data.sharpened
	player.equipment = data.equipment.duplicate()
	WorldClock.hour = data.hour
	WorldClock.paused = data.paused
	temple_completed = false


func _fullscreen() -> void:
	var window := get_window()
	var full := window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	window.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
	if visible and page == KEY_F2:
		_open(KEY_F2)


func lantern_objective() -> String:
	if lantern_rewarded:
		return "Hoàn thành · Đã nhận Bùa Đèn (+15 sinh lực tối đa)"
	if not lantern_started:
		return "Qua Rừng Bạc tới Làng Đèn, nhấn E gần bà lão."
	if not chest_open:
		return "Mở rương nhánh tây Hang Tro để lấy bấc đèn."
	if not skeleton_slain:
		return "Hạ lính xương ở nhánh đông để lấy đá lửa."
	if not boss_slain:
		return "Hạ Chúa Tro ở phía bắc hang."
	return "Về gặp bà lão ở Làng Đèn để nhận Bùa Đèn."


func travel_to_area(area: String, health: int) -> Error:
	var error := get_tree().change_scene_to_file(Slots.AREAS[area])
	if error == OK:
		destination = ""
		landmarks.clear()
		pending_save = {"area": area, "health": health}
	return error


func road_objective() -> String:
	match road_stage:
		Road.LOCKED:
			return "Gặp Dạ Lâm bên cầu Suối Bạc."
		Road.RETURN:
			return "Đã thắp 3 đèn. Về gặp Dạ Lâm bên cầu."
		Road.OPEN:
			return "Shift+T tại biển Rừng Bạc hoặc Dạ Lâm để đi nhanh."
	return "%d/3 · %s · Thắp đèn từ 18h đến 6h." % [road_stage - 1, ROAD_NAMES[road_stage - 1]]


func _port_journal() -> void:
	_clear_content()
	_label(content, "Lời hẹn mùa cá", 34, GOLD)
	_label(content, "Hải muốn đưa thuyền trở lại vùng nước của Vua Triều.", 21)
	_label(content, "Tình bạn với Hải    %d/3    ·    Cá trong túi    %d" % [supplies.bond, supplies.fish])
	_label(content, "Vua Triều    ·    " + ("Đã hạ" if sea_slain else "Chưa hạ"))
	if twin_hook:
		_label(content, "Hoàn thành · Hải đã tặng Lưỡi câu đôi.", 24, GOLD)
		_label(content, "Mỗi lần giật cần thành công ở Cảng Lam được 2 cá.", 21)
	else:
		_label(content, "Thưởng · Lưỡi câu đôi, bắt 2 cá mỗi lần", 22, GOLD)
		var scene = get_tree().current_scene
		var active: bool = scene.has_node("Mouth") and is_instance_valid(scene.frontier.king) and not sea_slain
		var tip := "Gặp Hải để nhận thưởng."
		if active:
			tip = "Vua Triều đã xuất hiện! Né vòng đỏ và hạ rắn biển."
		elif supplies.bond < 3:
			tip = "Nhấn E gặp Hải, rồi E để tặng cá. Mỗi cá tăng 1 tình bạn."
		elif not sea_slain:
			tip = "Dâng 2 cá ở pha lê phía đông cảng để gọi Vua Triều."
		_label(content, tip, 21)
		if not active and (supplies.bond < 3 or not sea_slain):
			_label(content, "Bến nam · E thả câu, đợi cá cắn rồi E trong 1,2 giây.", 21)
		if scene.has_node("Mouth"):
			var port = scene.frontier
			var sheltered: bool = port.fisher.position.x > 500
			var location: String = port.INN if sheltered else "bến cảng"
			_label(content, "Hải hiện ở " + location + ".", 21)
			if port.area() == port.PORT:
				_button(content, "Ghim đường tới " + location, func():
					destination = port.FISHER
					port.update_fisher_pin()
					_close())
			elif not port.area():
				_label(content, "Đi xe từ Làng Đèn để tới cảng.", 21)
		else:
			_label(content, "Đi qua Rừng Bạc, rồi lên xe ở Làng Đèn để đến cảng.", 21)
	_button(content, "‹    Trở về nhật ký", _open.bind(KEY_J)).grab_focus()


func _journal() -> void:
	var scene = get_tree().current_scene
	var in_temple := scene.has_node("Room/Altar")
	var lit: bool = in_temple and scene.altar_awakened
	_label(content, "Vòng lặp Đền Tro", 30, GOLD)
	_label(content, ("✓    " if lit else "○    ") + "Khơi lại đài lửa")
	content.add_child(HSeparator.new())
	if in_temple:
		_label(content, "Subaru không thể bị đánh bại. Khi hắn gục xuống, thời gian quay lại trước cửa đền.")
		if not lit:
			_label(content, "Đến gần đài lửa và nhấn E.")
	elif scene.has_node("Mouth"):
		_label(content, "Về New Delsta rồi qua cổng đền ở quảng trường.")
	elif scene.has_node("TempleGate"):
		_label(content, "Tới cổng đền và nhấn E để vào.")
	else:
		_label(content, "Đi qua cổng ở đầu cầu thang quảng trường.\nNhấn M để xem đường tới Đền Tro.")
	if in_temple:
		_label(content, "E tại lối ra để trở về thành phố.", 21, GOLD)
	content.add_child(HSeparator.new())
	_label(content, "Đèn soi lối về", 28, GOLD)
	if lantern_started:
		_label(content, "%s Bấc đèn     %s Đá lửa     %s Chúa Tro" % [
			"✓" if chest_open else "○", "✓" if skeleton_slain else "○", "✓" if boss_slain else "○"], 21)
	_label(content, lantern_objective(), 21)
	if lantern_rewarded:
		_label(content, "Ba ngọn đèn đêm", 26, GOLD)
		_label(content, road_objective(), 21)


func _draw_map(chart: Control) -> void:
	var scene = get_tree().current_scene
	var player_pos: Vector3 = scene.get_node("Player").position
	var city := scene.has_node("Outskirts")
	var temple := scene.has_node("Room/Altar")
	var points := landmarks
	points.clear()
	var origin := Vector2(95, 167)
	var scale_factor := 2.55
	var here := Vector2(player_pos.x, player_pos.z)
	if city and scene.districts.current:
		var district: int = scene.districts.current
		var entrance: Vector3 = scene.districts.arrival(district)
		points["New Delsta"] = Vector2(entrance.x, entrance.z)
		for id: int in scene.districts.SPECS[district].doors:
			var door: Vector3 = scene.districts.door_position(id)
			points[scene.ROOM_NAMES[id]] = Vector2(door.x, door.z)
		if scene.indoor_id:
			here = points[scene.ROOM_NAMES[scene.indoor_id]]
		var bounds := Rect2(Vector2(here.y, -here.x), Vector2.ZERO)
		var shapes: Array[Dictionary] = scene.districts.map_shapes()
		for shape: Dictionary in shapes:
			for point: Vector2 in shape.points:
				bounds = bounds.expand(Vector2(point.y, -point.x))
		for point: Vector2 in points.values():
			bounds = bounds.expand(Vector2(point.y, -point.x))
		scale_factor = 320.0 / maxf(1.0, maxf(bounds.size.x, bounds.size.y))
		origin = Vector2(202, 205) - bounds.get_center() * scale_factor
		chart.draw_rect(Rect2(15, 15, 375, 382), Color("343e49"))
		for shape: Dictionary in shapes:
			var outline := PackedVector2Array()
			for point: Vector2 in shape.points:
				outline.append(origin + Vector2(point.y, -point.x) * scale_factor)
			chart.draw_colored_polygon(outline, shape.color)
	elif city:
		var outline := PackedVector2Array()
		for corner: Vector2 in scene.STREET_EDGE:
			outline.append(origin + Vector2(corner.y, -corner.x) * scale_factor)
		chart.draw_colored_polygon(outline, Color("343e49"))
		outline.append(outline[0])
		chart.draw_polyline(outline, Color("9c896a"), 2, true)
		for island in scene.STREET_ISLANDS:
			outline.clear()
			for corner: Vector2 in island:
				outline.append(origin + Vector2(corner.y, -corner.x) * scale_factor)
			chart.draw_colored_polygon(outline, Color("18232c"))
		if city_page == 0:
			points["Đền Tro"] = scene.TEMPLE_GATE.get_center()
			points["Rừng Bạc"] = Vector2(scene.forest_gate.x, scene.forest_gate.z)
		var streets := [4851, 4850, 4846, 4848, 4847, 4849] if city_page == 0 else []
		for id in streets:
			var door: Vector3 = scene.DOORS[id]
			points[scene.ROOM_NAMES[id]] = Vector2(door.x, door.z)
		if city_page:
			var gate: Vector3 = scene.districts.SPECS[city_page].gate
			points[CITY_PAGES[city_page]] = Vector2(gate.x, gate.z)
		if scene.indoor_id:
			var entrance: Vector3 = scene.DOORS[scene.indoor_id]
			here = Vector2(entrance.x, entrance.z)
			chart.draw_string(ThemeDB.fallback_font, Vector2(12, 410), scene.ROOM_NAMES[scene.indoor_id], 0, -1, 20, GOLD)
	else:
		var places := {"Đài lửa": "Room/Altar", "Ra phố": "CityExit"} if temple else {
			"Đền Tro": "TempleGate", "Đài phun nước": "Fountain", "Chợ": "Market0"}
		if scene.has_node("Mouth"):
			if scene.room_index() >= 0:
				var door: Vector3 = scene.doors[scene.room_index()]
				here = Vector2(door.x, door.z)
			if here.x >= 240:
				places = {}
				for title: String in scene.frontier.stops[scene.frontier.area()]:
					var pos: Vector3 = scene.frontier.stops[scene.frontier.area()][title]
					points[title] = Vector2(pos.x, pos.z)
			elif here.x > 60:
				places = {"Ra rừng": "Mouth"}
				points["Nhánh tây"] = Vector2(72, 2)
				points["Nhánh đông"] = Vector2(108, 2)
				if scene.has_node("Wraith"):
					places["Chúa Tro"] = "Wraith"
			else:
				places = {"New Delsta": "CityExit", "Suối Bạc": "Bridge", "Làng Đèn": "Village", "Hang Tro": "Cave", "Dạ Lâm": "DaLam"}
				if not wolf_slain:
					points["Bạch Lang"] = Vector2(scene.HUNT.x, scene.HUNT.z)
					places.erase("Suối Bạc")
				if road_stage in [Road.BRIDGE, Road.HILL, Road.GATE]:
					var lamp: Vector3 = scene.road_lamps[road_stage - 1].position
					points["Đèn cần thắp"] = Vector2(lamp.x, lamp.z)
					places.erase("Suối Bạc" if wolf_slain else "Làng Đèn")
				points["Bà lão"] = Vector2(scene.guide.position.x, scene.guide.position.z)
				for i in scene.doors.size():
					var entry: Vector3 = scene.doors[i]
					points[scene.SHOPS[i]] = Vector2(entry.x, entry.z)
		for title in places:
			var point: Vector3 = scene.get_node(places[title]).global_position
			points[title] = Vector2(point.x, point.z)
		var bounds := Rect2(here, Vector2.ZERO)
		for point: Vector2 in points.values():
			bounds = bounds.expand(point)
		scale_factor = 320.0 / maxf(1.0, maxf(bounds.size.x, bounds.size.y))
		origin = Vector2(202, 205) - bounds.get_center() * scale_factor
		chart.draw_rect(Rect2(15, 15, 375, 382), Color("343e49"))
	var row := 0
	for title: String in points:
		var point: Vector2 = points[title]
		var marker := origin + (Vector2(point.y, -point.x) if city else point) * scale_factor
		var label_pos := Vector2(448, 38 + row * 48)
		chart.draw_line(marker, label_pos - Vector2(12, 7), Color("988460"), 1.3, true)
		chart.draw_circle(marker, 4, GOLD)
		var tint := Color("82e7ca") if title == destination else GOLD
		chart.draw_string(ThemeDB.fallback_font, label_pos, "%d   %s" % [row + 1, title], 0, -1, 21, tint)
		row += 1
	var dot := origin + (Vector2(here.y, -here.x) if city else here) * scale_factor
	chart.draw_circle(dot, 10, Color("10212a"))
	chart.draw_circle(dot, 7, Color("82e7ca"))
