extends Node3D
## Approved local maps, loaded on the first visit and kept inactive between visits.

const Map = preload("res://scripts/octopath_map.gd")
const SPECS := {
	1: {"title": "Phố Dân Cư", "source": "Canalbrine", "path": "res://assets/data/city_canalbrine.json",
		"offset": Vector3(0, 0, -500), "gate": Vector3(-64, -2.85, 24),
		"arrival": Vector3(-19, -1, 45.5),
		"walk_bounds": Rect2(-77, -55, 120, 125), "camera_bounds": Rect2(-65, -42, 93, 100),
		"doors": {1: Vector3(-29.4, -2.85, -6.25), 2: Vector3(-42.85, -3.85, 11.25),
			3: Vector3(4.15, -1.35, 8.5), 4: Vector3(6.65, -1.85, 31.5), 5: Vector3(3.9, -1.35, 3)}},
	2: {"title": "Phố Thợ", "source": "Clockbank", "path": "res://assets/data/city_clockbank.json",
		"offset": Vector3(500, 0, 0), "gate": Vector3(-21, -1.87, 7),
		"arrival": Vector3(98.15, 16.4922, 47.95),
		"walk_bounds": Rect2(42, -26, 120, 98), "camera_bounds": Rect2(49, -14, 101, 76),
		"doors": {6: Vector3(87.14, 8, -0.85), 7: Vector3(118.15, 17.6, 23),
			8: Vector3(68.34, 6.6, -3.5), 9: Vector3(85.15, 12.125, 20.99)}},
	3: {"title": "Vườn Cao", "source": "Timberain", "path": "res://assets/data/city_timberain.json",
		"offset": Vector3(0, 0, 500), "gate": Vector3(12, 3.67, 93),
		"arrival": Vector3(-82.9, 14, 0),
		"walk_bounds": Rect2(-145, -62, 128, 118), "camera_bounds": Rect2(-133, -47, 104, 90),
		"doors": {10: Vector3(-44.32, 17.125, 15), 11: Vector3(-45.6, 11.012, -38.75),
			12: Vector3(-37.1, 10.0, -33.4)}},
}

var current := 0
var maps: Dictionary[int, Node3D] = {}
var return_position := Vector3.ZERO
var main_spawn := Vector3.ZERO
var gates := Node3D.new()


func build() -> void:
	gates.name = "Entrances"
	add_child(gates)
	for id: int in SPECS:
		_label(gates, "E · " + SPECS[id].title, SPECS[id].gate)


func nearby(point: Vector3) -> int:
	if current:
		return 0 if point.distance_to(arrival(current)) < 2.3 else -1
	for id: int in SPECS:
		if point.distance_to(SPECS[id].gate) < 2.3:
			return id
	return -1


func arrival(id: int) -> Vector3:
	return SPECS[id].arrival + SPECS[id].offset


func door_position(id: int) -> Vector3:
	return SPECS[current].doors[id] + SPECS[current].offset


func has_home(id: int) -> bool:
	return current > 0 and SPECS[current].doors.has(id)


func door_front(id: int) -> Vector3:
	return SPECS[current].get("fronts", {}).get(id, Vector3.LEFT)


func camera_focus(point: Vector3) -> Vector3:
	var offset: Vector3 = SPECS[current].offset
	var bounds: Rect2 = SPECS[current].camera_bounds
	point.x = clampf(point.x, offset.x + bounds.position.x, offset.x + bounds.end.x)
	point.z = clampf(point.z, offset.z + bounds.position.y, offset.z + bounds.end.y)
	return point


func safe_ground(point: Vector3) -> bool:
	var offset: Vector3 = SPECS[current].offset
	var local := point - offset
	if not (SPECS[current].walk_bounds as Rect2).has_point(Vector2(local.x, local.z)):
		return false
	for water: AABB in maps[current].water_regions:
		if point.x >= water.position.x and point.x <= water.end.x and point.z >= water.position.z and point.z <= water.end.z:
			if point.y < water.end.y - 0.2:
				return false
	return true


func prepare(id: int, city: Node3D) -> bool:
	if maps.has(id):
		return true
	var spec: Dictionary = SPECS[id]
	var world := Map.new()
	world.name = spec.source
	world.position = spec.offset
	world.hide()
	add_child(world)
	world.loading_progress.connect(city._show_loading_progress)
	if not await world.load_map(spec.path, true):
		world.queue_free()
		return false
	await get_tree().physics_frame
	await get_tree().physics_frame
	var floor_hit: Dictionary = city._find_floor(arrival(id) + Vector3.UP)
	if floor_hit.is_empty() or absf(floor_hit.position.y - arrival(id).y) > 0.5:
		push_error("Không có sàn tại lối vào " + str(spec.title))
		world.queue_free()
		return false
	_label(world, "E · Trở về New Delsta", spec.arrival)
	for home: int in spec.doors:
		_label(world, "E · " + city.ROOM_NAMES[home], spec.doors[home])
	city._build_street_lamps(world)
	city._register_foreground(world)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	maps[id] = world
	return true


func _label(parent: Node3D, text: String, point: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = point + Vector3.UP * 2.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("ffe2a2")
	label.font_size = 36
	label.pixel_size = 0.009
	label.outline_size = 8
	label.visibility_range_end = 25.0
	parent.add_child(label)
