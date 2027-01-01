@tool
extends EditorPlugin

const ROOTS := ["res://assets/library", "res://assets/octopath1", "res://assets/octopath"]
const TYPES := ["Tất cả loại", "Nhà và công trình", "Cây và tự nhiên", "Nhân vật", "Quái vật",
	"Bản đồ", "Hiệu ứng", "Môi trường", "Vật liệu", "Mô hình khác", "Hình ảnh",
	"Âm thanh", "Video", "Font", "Scene khác"]
const PAGE_SIZE := 100

var dock: EditorDock
var search := LineEdit.new()
var source := OptionButton.new()
var category := OptionButton.new()
var ready_only := CheckBox.new()
var results := Tree.new()
var summary := Label.new()
var status := Label.new()
var preview := preload("preview.gd").new()
var picture := TextureRect.new()
var sound := AudioStreamPlayer.new()
var video := VideoStreamPlayer.new()
var play := Button.new()
var previous := Button.new()
var next := Button.new()
var delay := Timer.new()
var files := PackedStringArray()
var kinds := PackedByteArray()
var versions := PackedByteArray()
var matches := PackedInt32Array()
var page := 0
var selected := ""
var stale := true
var index_delay := Timer.new()


func _enter_tree() -> void:
	dock = EditorDock.new()
	dock.title = "Thư viện VANITAS"
	dock.layout_key = "VanitasLibrary"
	dock.default_slot = EditorDock.DOCK_SLOT_BOTTOM
	dock.available_layouts = EditorDock.DOCK_LAYOUT_HORIZONTAL | EditorDock.DOCK_LAYOUT_FLOATING
	dock.icon_name = "PackedScene"
	var layout := HSplitContainer.new()
	layout.custom_minimum_size.y = 245 * EditorInterface.get_editor_scale()
	dock.add_child(layout)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(list)
	var filters := HBoxContainer.new()
	list.add_child(filters)
	search.placeholder_text = "Tìm tài nguyên…"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	for label in ["Cả hai bản", "OCTOPATH I", "OCTOPATH II"]:
		source.add_item(label)
	filters.add_child(source)
	for label in TYPES:
		category.add_item(label)
	filters.add_child(category)
	ready_only.text = "Đóng gói"
	ready_only.tooltip_text = "Chỉ hiện scene có sẵn trong assets/library và bản chuyển đổi Godot của hai bộ."

	results.columns = 3
	results.hide_root = true
	results.set_column_expand(0, false)
	results.set_column_custom_minimum_width(0, 45)
	results.set_column_expand_ratio(1, 3)
	results.set_column_expand_ratio(2, 2)
	results.select_mode = Tree.SELECT_ROW
	results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results.set_drag_forwarding(_drag, Callable(), Callable())
	list.add_child(results)
	var bar := HBoxContainer.new()
	list.add_child(bar)
	previous.text = "‹"
	next.text = "›"
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for child in [previous, next, summary, ready_only]:
		bar.add_child(child)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 268 * EditorInterface.get_editor_scale()
	layout.add_child(side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(picture)
	side.add_child(preview)
	video.expand = true
	video.size_flags_vertical = Control.SIZE_EXPAND_FILL
	video.hide()
	side.add_child(video)
	side.add_child(sound)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	side.add_child(status)
	var actions := HBoxContainer.new()
	side.add_child(actions)
	play.text = "Phát"
	play.hide()
	actions.add_child(play)
	var reveal := Button.new()
	reveal.text = "Định vị"
	reveal.tooltip_text = "Chọn tệp trong FileSystem"
	actions.add_child(reveal)
	var copy := Button.new()
	copy.text = "Sao chép đường dẫn"
	actions.add_child(copy)
	dock.add_child(index_delay)
	index_delay.one_shot = true
	index_delay.wait_time = 0.6
	index_delay.timeout.connect(_refresh)
	dock.add_child(delay)
	delay.one_shot = true
	delay.wait_time = 0.18
	delay.timeout.connect(_filter)
	search.text_changed.connect(func(_text): delay.start())
	source.item_selected.connect(func(_id): _filter())
	category.item_selected.connect(func(_id): _filter())
	ready_only.toggled.connect(func(_on): _filter())
	previous.pressed.connect(func(): _page(page - 1))
	next.pressed.connect(func(): _page(page + 1))
	results.item_selected.connect(_select)
	results.item_activated.connect(_open)
	reveal.pressed.connect(func():
		if not selected.is_empty(): EditorInterface.select_file(selected))
	copy.pressed.connect(func():
		if not selected.is_empty(): DisplayServer.clipboard_set(selected))
	play.pressed.connect(_play)
	sound.finished.connect(_stop)
	video.finished.connect(_stop)
	dock.visibility_changed.connect(_refresh)
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_changed)
	add_dock(dock)
	_refresh()


func _exit_tree() -> void:
	EditorInterface.get_resource_filesystem().filesystem_changed.disconnect(_changed)
	remove_dock(dock)
	dock.queue_free()


func _changed() -> void:
	stale = true
	if dock.is_visible_in_tree(): index_delay.start()


func _refresh() -> void:
	if not dock.is_visible_in_tree():
		_stop()
		return
	if not stale:
		if results.get_selected(): _select()
		return
	var fs := EditorInterface.get_resource_filesystem()
	if fs.is_scanning():
		summary.text = "Đang chờ Godot quét tài nguyên…"
		index_delay.start()
		return
	files.clear()
	kinds.clear()
	versions.clear()
	for folder in ROOTS:
		_index(fs.get_filesystem_path(folder))
	stale = false
	_filter()


func _index(dir: EditorFileSystemDirectory) -> void:
	if not dir:
		return
	for i in dir.get_file_count():
		var path := dir.get_file_path(i)
		var kind := _kind(path)
		if kind == 0:
			continue
		files.append(path)
		kinds.append(kind)
		versions.append(1 if path.begins_with(ROOTS[1]+"/") or "/library/I/" in path else 2)
	for i in dir.get_subdir_count():
		_index(dir.get_subdir(i))


func _kind(path: String) -> int:
	match path.get_extension().to_lower():
		"png", "jpg", "jpeg", "hdr": return 10
		"ogg", "wav": return 11
		"ogv": return 12
		"ttf", "otf": return 13
		"tres", "res", "gdshader": return 0 if "/animations/" in path else 8
		"tscn", "gltf", "glb":
			var key := path.to_lower()
			if "/animations/character/" in key: return 3
			if "/animations/enemy/" in key: return 4
			if "t_forest_l_" in key and "/restoration/" in key: return 5
			if "/effect/" in key or "/effects/" in key or "/fx" in key: return 6
			if "/nature/" in key or "_tree" in key or "_grass" in key or "_rock" in key: return 2
			if "/building" in key or "/bp_building/" in key or "_house" in key: return 1
			if "/environment/" in key or "/water" in key: return 7
			if "/maplevel/" in key: return 5
			return 14 if key.ends_with(".tscn") else 9
	return 0


func _filter() -> void:
	var words := search.text.strip_edges().split(" ", false)
	var version := source.selected
	var kind := category.selected
	var packed := ready_only.button_pressed
	matches.clear()
	for i in files.size():
		if version > 0 and versions[i] != version: continue
		if kind > 0 and kinds[i] != kind: continue
		var path := files[i]
		if packed and not path.ends_with(".tscn"): continue
		var found := true
		for word in words:
			if path.findn(word) < 0:
				found = false
				break
		if found: matches.append(i)
	_page(0)


func _page(number: int) -> void:
	_stop()
	selected = ""
	play.hide()
	picture.texture = null
	status.text = "Chọn để xem · Kéo để dùng"
	status.tooltip_text = ""
	results.clear()
	var root := results.create_item()
	page = maxi(0, number)
	var first := page * PAGE_SIZE
	var last := mini(first + PAGE_SIZE, matches.size())
	for j in range(first, last):
		var i := matches[j]
		var path := files[i]
		var item := results.create_item(root)
		item.set_metadata(0, path)
		item.set_text(0, "I" if versions[i] == 1 else "II")
		item.set_text(1, path.get_file())
		item.set_text(2, TYPES[kinds[i]])
		for col in 3: item.set_tooltip_text(col, path)
	previous.disabled = first == 0
	next.disabled = last == matches.size()
	summary.text = "%d–%d / %d" % [first+1, last, matches.size()] if last else "Không có kết quả"


func _drag(position: Vector2) -> Variant:
	var item := results.get_item_at_position(position)
	if not item: return null
	var path: String = item.get_metadata(0)
	var label := Label.new()
	label.text = path.get_file()
	results.set_drag_preview(label)
	return {"type": "files", "files": PackedStringArray([path]), "from": results}


func _select() -> void:
	_stop()
	selected = results.get_selected().get_metadata(0)
	status.text = selected.get_file()
	status.tooltip_text = selected
	play.visible = selected.get_extension() in ["ogg","wav","ogv"]
	picture.texture = null
	# Only instantiate known model and sprite scenes. Maps and galleries have their own cameras.
	if selected.ends_with(".gltf") or (selected.ends_with(".tscn") and (
			selected.begins_with(ROOTS[0]+"/") or "/animations/" in selected or "/models/" in selected)):
		if preview.display(selected):
			picture.hide()
			return
	EditorInterface.get_resource_previewer().queue_resource_preview(selected, self, "_preview", null)


func _preview(path: String, texture: Texture2D, _small: Texture2D, _data: Variant) -> void:
	if path != selected: return
	picture.texture = texture
	if texture == null and not play.visible:
		status.text = "Nhấp đúp để mở trong Godot"


func _open() -> void:
	if selected.is_empty(): return
	if selected.get_extension() in ["tscn", "gltf", "glb"]:
		EditorInterface.open_scene_from_path(selected)
	elif play.visible:
		_play()
	else:
		EditorInterface.edit_resource(load(selected))


func _stop() -> void:
	preview.clear()
	sound.stop()
	video.stop()
	sound.stream = null
	video.stream = null
	video.hide()
	picture.show()
	play.text = "Phát"


func _play() -> void:
	if sound.playing or video.is_playing():
		_stop()
		return
	if selected.ends_with(".ogv"):
		video.stream = load(selected)
		picture.hide()
		video.show()
		video.play()
	else:
		sound.stream = load(selected)
		sound.play()
	play.text = "Dừng"
