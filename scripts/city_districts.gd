extends Node3D
## Approved local maps, loaded on the first visit and kept inactive between visits.

const Map = preload("res://scripts/octopath_map.gd")
const Outskirts = preload("res://scripts/city_outskirts.gd")
const TOWN := "res://assets/models/octopath_town/"
const BUILDINGS := "res://assets/octopath/Environment/Resource/Building/"
const OBJECTS := "res://assets/octopath/Environment/Resource/Object/EnvObj_"
const SPECS := {
	1: {"title": "Phố Dân Cư", "source": "Canalbrine", "path": "res://assets/data/city_canalbrine.json",
		"offset": Vector3(0, 0, -500), "gate": Vector3(-64, -2.85, 24),
		"arrival": Vector3(-73, -2.5, -3),
		"walk_bounds": Rect2(-77, -55, 120, 125), "camera_bounds": Rect2(-73, -42, 101, 100),
		"fronts": {4: Vector3.BACK, 5: Vector3.FORWARD},
		"court": Rect2(-77, -28, 34, 53),
		"link": [Vector3(-43, -2.5, 20), Vector3(-36, -3.0, 20), 3.5],
		"doors": {1: Vector3(-52.9, -2.5, -17.25), 2: Vector3(-52.9, -2.5, 12.75),
			3: Vector3(-52.9, -2.5, -2.25), 4: Vector3(-64.25, -2.5, -16.1), 5: Vector3(-65.75, -2.5, 14.1)}},
	2: {"title": "Phố Thợ", "source": "Clockbank", "path": "res://assets/data/city_clockbank.json",
		"offset": Vector3(500, 0, 0), "gate": Vector3(-21, -1.87, 7),
		"arrival": Vector3(29, 8.5, 21.5),
		"walk_bounds": Rect2(22, -26, 140, 98), "camera_bounds": Rect2(29, -14, 121, 76),
		"court": Rect2(23, -8, 26, 60),
		"link": [Vector3(49, 8.5, -3.5), Vector3(68.34, 6.6, -3.5), 3.0],
		"doors": {6: Vector3(39.5, 8.5, 2), 7: Vector3(39.5, 8.5, 15),
			8: Vector3(39.5, 8.5, 28), 9: Vector3(39.5, 8.5, 41)}},
	3: {"title": "Vườn Cao", "source": "Timberain", "path": "res://assets/data/city_timberain.json",
		"offset": Vector3(0, 0, 500), "gate": Vector3(12, 3.67, 93),
		"arrival": Vector3(-133, 8, 0),
		"walk_bounds": Rect2(-145, -62, 128, 118), "camera_bounds": Rect2(-133, -47, 104, 90),
		"court": Rect2(-139, -49, 36, 98),
		# Connect the forecourt to the bottom tread of the original stone bridge.
		"link": [Vector3(-110, 8, 0), Vector3(-105, 10.3, 0), 4.5],
		"doors": {10: Vector3(-118.1, 8, -30), 11: Vector3(-118.1, 8, 0),
			12: Vector3(-118.1, 8, 30)}},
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


func map_shapes() -> Array[Dictionary]:
	var spec: Dictionary = SPECS[current]
	var offset := Vector2(spec.offset.x, spec.offset.z)
	var court: Rect2 = spec.court
	var shapes: Array[Dictionary] = [{"color": Color("46515a"), "points": PackedVector2Array([
		court.position, Vector2(court.end.x, court.position.y), court.end, Vector2(court.position.x, court.end.y)])}]
	var start := Vector2(spec.link[0].x, spec.link[0].z)
	var finish := Vector2(spec.link[1].x, spec.link[1].z)
	var side := (finish - start).orthogonal().normalized() * float(spec.link[2]) * 0.5
	shapes.append({"color": Color("798578"), "points": PackedVector2Array([start - side, start + side, finish + side, finish - side])})
	for home: int in spec.doors:
		var door: Vector3 = spec.doors[home]
		var front: Vector3 = spec.get("fronts", {}).get(home, Vector3.LEFT)
		var forward := Vector2(front.x, front.z)
		var center := Vector2(door.x, door.z) - forward * (5.0 if home >= 10 else 3.0)
		var depth := forward * (6.0 if home >= 10 else 2.4)
		var width := forward.orthogonal() * (7.0 if home >= 10 else 3.0)
		shapes.append({"color": Color("a18c70"), "points": PackedVector2Array([center - depth - width, center + depth - width, center + depth + width, center - depth + width])})
	for shape: Dictionary in shapes:
		var points: PackedVector2Array = shape.points
		for index in points.size():
			points[index] += offset
		shape.points = points
	return shapes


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
	await get_tree().process_frame
	_build_neighborhood(id, world, city)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var floor_hit: Dictionary = city._find_floor(arrival(id) + Vector3.UP)
	if floor_hit.is_empty() or absf(floor_hit.position.y - arrival(id).y) > 0.5:
		push_error("Sàn lối vào không khớp " + str(spec.title) + ": " + str(floor_hit.get("position", Vector3.INF)))
		world.queue_free()
		return false
	_label(world, "E · Trở về New Delsta", spec.arrival)
	for home: int in spec.doors:
		_label(world, city.ROOM_NAMES[home], spec.doors[home])
	city._build_street_lamps(world)
	city._register_foreground(world)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	maps[id] = world
	return true


func _build_neighborhood(id: int, world: Node3D, city: Node3D) -> void:
	var block := Outskirts.new()
	block.name = "Neighborhood"
	world.add_child(block)
	block.setup_materials(city.get_node("Outskirts")._street, city.get_node("Outskirts")._dark_stone)
	# The new forecourts reuse New Delsta's paving; update it with this district's weather.
	for surface: StandardMaterial3D in [block._street, block._dark_stone]:
		if surface not in world.street_materials:
			world.street_materials.append(surface)
	if id == 1:
		_clear_forecourt(world, Rect2(-77, -28, 34, 53), -2.5)
	match id:
		1: _residential(block)
		2: _workshops(block)
		3: _manors(block)
	for home: int in SPECS[id].doors:
		var point: Vector3 = SPECS[id].doors[home]
		var front: Vector3 = SPECS[id].get("fronts", {}).get(home, Vector3.LEFT)
		var lamp := OmniLight3D.new()
		lamp.position = point + front * 0.5 + Vector3.UP * 2.7
		lamp.light_color = Color("ffba69")
		lamp.omni_range = 6.0
		lamp.set_meta("night_energy", 1.5)
		world.add_child(lamp)
		world.lamps.append(lamp)
	# The source areas remain accessible beyond the new forecourts.
	var link: Array = SPECS[id].link
	if id == 2:
		# Keep the original rocky ridge below the descending approach.
		_clear_forecourt(world, Rect2(48.8, -6, 18.8, 7), 6.3)
	block.pave_link(link[0], link[1], link[2])
	# The new forecourts replace the old navigation boundary at their joins.
	var court: Rect2 = SPECS[id].court
	var a: Vector3 = link[0]
	var b: Vector3 = link[1]
	var passage := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).grow(float(link[2]) * 0.5)
	for body: StaticBody3D in world.find_children("*", "StaticBody3D", false, false):
		if not body.get_meta("source_blocker", false):
			continue
		var shape: ConvexPolygonShape3D = body.get_child(0).shape
		var bounds := AABB(shape.points[0], Vector3.ZERO)
		for point: Vector3 in shape.points:
			bounds = bounds.expand(point)
		var outline := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
		var floor_y: float = SPECS[id].arrival.y
		if court.intersects(outline) and bounds.end.y >= floor_y and bounds.position.y <= floor_y + 2.5:
			body.collision_layer = 0
		elif passage.intersects(outline) and bounds.end.y >= minf(a.y, b.y) and bounds.position.y <= maxf(a.y, b.y) + 2.5:
			body.collision_layer = 0
	for lamp: Node3D in block.get_children():
		if lamp.scene_file_path.ends_with("/EnvObjMD_Lamppost_A_Lamp.gltf"):
			var light := OmniLight3D.new()
			light.position = lamp.position + Vector3(0, -0.8, 0)
			light.light_color = Color("ffba69")
			light.omni_range = 6.5
			light.set_meta("night_energy", 1.5)
			world.add_child(light)
			world.lamps.append(light)
	var edge := StaticBody3D.new()
	edge.name = "DistrictEdge"
	world.add_child(edge)
	var bounds: Rect2 = SPECS[id].walk_bounds
	city._border(edge, [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)])


func _prop(parent: Node3D, path: String, point: Vector3, yaw := 0.0, solid := false) -> Node3D:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.position = point
	model.rotation_degrees.y = yaw
	parent.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material:
				material = parent.get_parent()._world_material(material)
				# The supplied animated doors store four states in a 2 x 2 atlas.
				if "/Common/StaticMesh/EnvBdgMD_Anim_Door_" in path:
					material.uv1_scale = Vector3(0.5, 0.5, 1)
				mesh.set_surface_override_material(surface, material)
		if solid and model.find_children("*", "StaticBody3D", true, false).is_empty():
			mesh.create_trimesh_collision()
	return model


func _clear_forecourt(world: Node3D, area: Rect2, top: float) -> void:
	for visual: MultiMeshInstance3D in world.find_children("*", "MultiMeshInstance3D", true, false):
		var multimesh := visual.multimesh
		var placement := world.global_transform.affine_inverse() * visual.global_transform
		var remaining: Array[Transform3D] = []
		for index in multimesh.instance_count:
			var instance := multimesh.get_instance_transform(index)
			var bounds := placement * instance * multimesh.mesh.get_aabb()
			var outline := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
			if area.grow(0.3).intersects(outline) and bounds.end.y > top - 0.3 and bounds.position.y < top + 2.5:
				continue
			remaining.append(instance)
		if remaining.size() != multimesh.instance_count:
			multimesh.instance_count = remaining.size()
			for index in remaining.size():
				multimesh.set_instance_transform(index, remaining[index])
	var landscape := world.get_node("Landscape")
	for visual: MeshInstance3D in landscape.find_children("*", "MeshInstance3D", false, false):
		var bounds := visual.mesh.get_aabb()
		if not area.intersects(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))):
			continue
		var arrays := visual.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in vertices.size():
			if area.grow(0.6).has_point(Vector2(vertices[index].x, vertices[index].z)):
				vertices[index].y = minf(vertices[index].y, top - 0.3)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = null
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var tool := SurfaceTool.new()
		tool.create_from(mesh, 0)
		tool.generate_normals()
		mesh = tool.commit()
		mesh.surface_set_material(0, visual.mesh.surface_get_material(0))
		visual.mesh = mesh
	for body: StaticBody3D in landscape.find_children("*", "StaticBody3D", false, false):
		var shape := body.get_child(0) as CollisionShape3D
		var heightmap := shape.shape as HeightMapShape3D
		var half := Vector3((heightmap.map_width - 1) * 0.5, 0, (heightmap.map_depth - 1) * 0.5)
		var bounds := body.transform * AABB(-half, half * 2.0)
		if not area.grow(0.6).intersects(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))):
			continue
		var heights := heightmap.map_data
		var changed := false
		for z in heightmap.map_depth:
			for x in heightmap.map_width:
				var index := z * heightmap.map_width + x
				var point := body.transform * Vector3(x - (heightmap.map_width - 1) * 0.5, heights[index], z - (heightmap.map_depth - 1) * 0.5)
				if area.grow(0.6).has_point(Vector2(point.x, point.z)) and point.y > top - 0.3:
					point.y = top - 0.3
					heights[index] = (body.transform.affine_inverse() * point).y
					changed = true
		if changed:
			heightmap = heightmap.duplicate() as HeightMapShape3D
			heightmap.map_data = heights
			shape.shape = heightmap


func _residential(block: Node3D) -> void:
	var y := -2.5
	block._terrace(-77, -43, -28, 25, y - 0.3)
	block._pave(block._dark_stone, -77, -43, -28, 25, y)
	block._edge_paving(block._street, -72, -56, -11, 6, y)
	_prop(block, TOWN + "well.tscn", Vector3(-63, y, -3), 0, true).scale *= 1.3
	for home: int in SPECS[1].doors:
		var front: Vector3 = SPECS[1].get("fronts", {}).get(home, Vector3.LEFT)
		var yaw: float = 90.0 if home == 4 else (-90.0 if home == 5 else 0.0)
		var door: Vector3 = SPECS[1].doors[home]
		var origin := door - Vector3(-2.9, 0, 0.75).rotated(Vector3.UP, deg_to_rad(yaw))
		var kind := "B" if home in [2, 4] else "A"
		var base := BUILDINGS + "EnvBdg_Sea_A/StaticMesh/EnvBdgMD_Sea_A_Outdoor_"
		_prop(block, base + "House_" + kind + ".gltf", origin, yaw, true)
		_prop(block, base + "Entrance_A.gltf", origin + Vector3(-1.85, 0, 0.75).rotated(Vector3.UP, deg_to_rad(yaw)), yaw)
		_prop(block, BUILDINGS + "Common/StaticMesh/EnvBdgMD_Anim_Door_C.gltf", origin + Vector3(-3.08, 0.05, 0.75).rotated(Vector3.UP, deg_to_rad(yaw)), yaw)
		for side in [-1, 1]:
			var at := origin + Vector3(-2.28, 0, side * 1.6).rotated(Vector3.UP, deg_to_rad(yaw))
			_prop(block, base + "Window_A_Close.gltf", at, yaw)
			_prop(block, TOWN + ("flowers.tscn" if home == 4 else "planter.tscn"), door + front * 0.1 + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw)) * side * 1.8, yaw)
	for z in [-24, 21]:
		for x in [-72, -58, -46]:
			block._place_lamp(Vector3(x, y, z), 0)
		for x in range(-76, -43, 2):
			block._place_rail(Vector3(x, y, z + (-3 if z < 0 else 4)), 0)
	for z in range(-26, 25, 2):
		block._place_rail(Vector3(-76.5, y, z), 90)
	for z in [-10, 6]:
		_prop(block, TOWN + "bench.tscn", Vector3(-67.5, y, z), 90, true)
	_prop(block, TOWN + "basket.tscn", Vector3(-61.5, y, -4.5))


func _workshops(block: Node3D) -> void:
	var y := 8.5
	block._terrace(23, 49, -8, 52, y - 0.3)
	block._pave(block._dark_stone, 23, 49, -8, 52, y)
	block._edge_paving(block._street, 28, 36.5, -5, 49, y)
	var facades := {6: "shop", 7: "house_gable", 8: "house_corner", 9: "house_small"}
	for home: int in SPECS[2].doors:
		var door: Vector3 = SPECS[2].doors[home]
		var depth := 2.2 if home in [6, 9] else 2.0
		_prop(block, TOWN + facades[home] + ".tscn", door + Vector3(depth, 0, -1.4), -90)
		_prop(block, BUILDINGS + "Common/StaticMesh/EnvBdgMD_Anim_Door_B.gltf", door + Vector3(-0.05, 0.05, 0), 0)
		_prop(block, TOWN + ("sign_weapon" if home == 6 else "sign_item") + ".tscn", door + Vector3(-0.15, 2.5, -2.1), -90)
		var side := door + Vector3(0, 0, 3.5)
		match home:
			6:
				_prop(block, OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Kanadoko.gltf", side, 0, true)
				_prop(block, OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Fireplace.gltf", side + Vector3(2, 0, 0), -90, true)
			7:
				_prop(block, OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_Loom_A.gltf", side, -90, true)
				_prop(block, OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_A_Wheel.gltf", side + Vector3(-1, 0, 1.5), 0, true)
			8:
				_prop(block, TOWN + "table.tscn", side, 0, true)
				_prop(block, OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_Chemical_A.gltf", side + Vector3.UP * 0.68)
				_prop(block, TOWN + "yellow_flowers.tscn", side + Vector3(0, 0.68, 0.5))
			9:
				_prop(block, OBJECTS + "Timber/StaticMesh/EnvObjMD_Timber_B_Board_Bundle.gltf", side, 0, true)
				_prop(block, OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Table_A.gltf", side + Vector3(-1, 0, 2), 0, true)
	for z in range(-6, 51, 2):
		block._place_rail(Vector3(23.3, y, z), 90)
	for z in [-5, 9, 23, 37, 50]:
		block._place_lamp(Vector3(26, y, z), -90)
	_prop(block, TOWN + "wagon.tscn", Vector3(45.5, y, 47), -90, true)


func _manors(block: Node3D) -> void:
	var y := 8.0
	block._terrace(-139, -103, -49, 49, y - 0.3)
	block._pave(block._earth, -139, -103, -49, 49, y)
	block._edge_paving(block._street, -134, -125, -45, 45, y)
	for z in [-15, 15]:
		block._edge_paving(block._street, -134, -103, z - 2, z + 2, y)
	var base := BUILDINGS + "EnvBdg_Mansion_B/StaticMesh/EnvBdgMD_Mansion_B_Outdoor"
	for home: int in SPECS[3].doors:
		var door: Vector3 = SPECS[3].doors[home]
		var origin := door + Vector3(1.1, 0, -4)
		block._edge_paving(block._street, -125, -105, door.z - 7, door.z + 7, y)
		_prop(block, base + ".gltf", origin, 0, true)
		_prop(block, base + "_Piller.gltf", origin, 0, true)
		_prop(block, BUILDINGS + "Common/StaticMesh/EnvBdgMD_Anim_Door_B.gltf", origin + Vector3(-0.9, 0.05, 4), 0)
		for side in [-1, 1]:
			var z: float = door.z + side * 10.0
			block._terrace(-123, -105, z - 2, z + 2, y - 0.2, true)
			for x in [-121, -116, -111, -106]:
				block._place(Outskirts.ROSE if home != 11 else Outskirts.SHRUB, Vector3(x, y - 0.2, z), 0)
			_prop(block, TOWN + "statue.tscn" if home == 12 else TOWN + "planter.tscn", door + Vector3(-1, 0, side * 6), 0, true)
			block._place_lamp(door + Vector3(-2, 0, side * 8), -90)
		_prop(block, TOWN + "bench.tscn", door + Vector3(-2, 0, 5), -90, true)
	for z in range(-48, 49, 2):
		block._place_rail(Vector3(-138.5, y, z), 90)
	for x in range(-138, -103, 2):
		for z in [-48, 48]:
			block._place_rail(Vector3(x, y, z), 0)


func _label(parent: Node3D, text: String, point: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = point + Vector3.UP * 2.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("ffe2a2")
	label.font_size = 36
	label.pixel_size = 0.009
	label.outline_size = 8
	label.visibility_range_begin = 24.0
	label.visibility_range_end = 43.0
	parent.add_child(label)
