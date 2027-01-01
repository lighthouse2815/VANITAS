extends Node3D
## Furniture coordinates are metres from the imported room's left front corner.

const OBJECTS := "res://assets/octopath/Environment/Resource/Object/EnvObj_"
const ITEMS := {
	"Barrel_A": preload(OBJECTS + "Barrel/StaticMesh/EnvObjMD_Barrel_A.gltf"),
	"Barrel_A_Open": preload(OBJECTS + "Barrel/StaticMesh/EnvObjMD_Barrel_A_Open.gltf"),
	"Barrel_A_Stand": preload(OBJECTS + "Barrel/StaticMesh/EnvObjMD_Barrel_A_Stand.gltf"),
	"Basket_A_S": preload(OBJECTS + "Basket/StaticMesh/EnvObjMD_Basket_A_S.gltf"),
	"Bed_B_Baby": preload(OBJECTS + "Bed/StaticMesh/EnvObjMD_Bed_B_Baby.gltf"),
	"Book_A_Open": preload(OBJECTS + "Book/StaticMesh/EnvObjMD_Book_A_Open.gltf"),
	"Book_BookShelf_A_B": preload(OBJECTS + "Book/StaticMesh/EnvObjMD_Book_BookShelf_A_B.gltf"),
	"Book_BookShelf_B": preload(OBJECTS + "Book/StaticMesh/EnvObjMD_Book_BookShelf_B.gltf"),
	"Book_BookWagon_A": preload(OBJECTS + "Book/StaticMesh/EnvObjMD_Book_BookWagon_A.gltf"),
	"Bread_A_Plainbread_Pair": preload(OBJECTS + "Bread/StaticMesh/EnvObjMD_Bread_A_Plainbread_Pair.gltf"),
	"Carpet_Desert_A": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Desert_A.gltf"),
	"Carpet_Desert_A_Large": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Desert_A_Large.gltf"),
	"Carpet_Desert_B_3W3D": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Desert_B_3W3D.gltf"),
	"Carpet_Desert_B_Large": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Desert_B_Large.gltf"),
	"Carpet_Non_A_2W3D": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Non_A_2W3D.gltf"),
	"Carpet_Non_A_4W4D": preload(OBJECTS + "Carpet/StaticMesh/EnvObjMD_Carpet_Non_A_4W4D.gltf"),
	"Chair_A": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_A.gltf"),
	"Chair_B_Wood_A_Child_A": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_B_Wood_A_Child_A.gltf"),
	"Chair_Bench_A_M": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Bench_A_M.gltf"),
	"Chair_Bench_A_S": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Bench_A_S.gltf"),
	"Chair_Luxury_A_Chair": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Luxury_A_Chair.gltf"),
	"Chair_Luxury_A_Chair_Purple": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Luxury_A_Chair_Purple.gltf"),
	"Chair_Luxury_A_Sofa": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Luxury_A_Sofa.gltf"),
	"Chair_Luxury_A_Sofa_Purple": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Luxury_A_Sofa_Purple.gltf"),
	"Chair_Rocking_A": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Rocking_A.gltf"),
	"Chair_Sofa_A_OneSeat": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Sofa_A_OneSeat.gltf"),
	"Chair_Sofa_A_TwoSeat": preload(OBJECTS + "Chair/StaticMesh/EnvObjMD_Chair_Sofa_A_TwoSeat.gltf"),
	"Clock_A": preload(OBJECTS + "Clock/StaticMesh/EnvObjMD_Clock_A.gltf"),
	"Cup_A_Orange_R": preload(OBJECTS + "Cup/StaticMesh/EnvObjMD_Cup_A_Orange_R.gltf"),
	"Fireplace_D": preload(OBJECTS + "Fireplace/StaticMesh/EnvObjMD_Fireplace_D.gltf"),
	"Fireplace_Firewood_A_Case_A_M": preload(OBJECTS + "Fireplace/StaticMesh/EnvObjMD_Fireplace_Firewood_A_Case_A_M.gltf"),
	"Fireplace_Firewood_A_Case_A_S": preload(OBJECTS + "Fireplace/StaticMesh/EnvObjMD_Fireplace_Firewood_A_Case_A_S.gltf"),
	"Fish_A_Blue_B_BigFish": preload(OBJECTS + "Fish/StaticMesh/EnvObjMD_Fish_A_Blue_B_BigFish.gltf"),
	"Fish_A_Grill_A": preload(OBJECTS + "Fish/StaticMesh/EnvObjMD_Fish_A_Grill_A.gltf"),
	"Flower_B_Pot_BigYellow": preload(OBJECTS + "Flower/StaticMesh/EnvObjMD_Flower_B_Pot_BigYellow.gltf"),
	"Flower_B_Pot_Red": preload(OBJECTS + "Flower/StaticMesh/EnvObjMD_Flower_B_Pot_Red.gltf"),
	"Flower_B_Pot_Single": preload(OBJECTS + "Flower/StaticMesh/EnvObjMD_Flower_B_Pot_Single.gltf"),
	"Flower_B_Pot_White": preload(OBJECTS + "Flower/StaticMesh/EnvObjMD_Flower_B_Pot_White.gltf"),
	"FoliagePlant_A": preload(OBJECTS + "FoliagePlant/StaticMesh/EnvObjMD_FoliagePlant_A.gltf"),
	"Food_A_Cheese_S": preload(OBJECTS + "Food/StaticMesh/EnvObjMD_Food_A_Cheese_S.gltf"),
	"Food_A_Meat": preload(OBJECTS + "Food/StaticMesh/EnvObjMD_Food_A_Meat.gltf"),
	"Fruit_A_Grape": preload(OBJECTS + "Fruit/StaticMesh/EnvObjMD_Fruit_A_Grape.gltf"),
	"Fruit_B_Apple_A": preload(OBJECTS + "Fruit/StaticMesh/EnvObjMD_Fruit_B_Apple_A.gltf"),
	"Furniture_B_Closet_A": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_B_Closet_A.gltf"),
	"Furniture_B_Closet_B": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_B_Closet_B.gltf"),
	"Furniture_C_Cupboard_A": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_C_Cupboard_A.gltf"),
	"Furniture_Chest_A": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_Chest_A.gltf"),
	"Furniture_D_Closet_L": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_D_Closet_L.gltf"),
	"Furniture_D_WritingDesk_M": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_D_WritingDesk_M.gltf"),
	"Furniture_E_WritingDesk": preload(OBJECTS + "Furniture/StaticMesh/EnvObjMD_Furniture_E_WritingDesk.gltf"),
	"Lab_A_Bed_A": preload(OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_Bed_A.gltf"),
	"Lab_A_Bottle_B_Green": preload(OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_Bottle_B_Green.gltf"),
	"Lab_A_Flask_C": preload(OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_Flask_C.gltf"),
	"Lab_A_Scales": preload(OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_Scales.gltf"),
	"Lab_A_TestTubeStand_B": preload(OBJECTS + "Lab/StaticMesh/EnvObjMD_Lab_A_TestTubeStand_B.gltf"),
	"Lamp_Stand_A_Many": preload(OBJECTS + "Lamp/StaticMesh/EnvObjMD_Lamp_Stand_A_Many.gltf"),
	"Lamp_Stand_B_Single": preload(OBJECTS + "Lamp/StaticMesh/EnvObjMD_Lamp_Stand_B_Single.gltf"),
	"Piano_A": preload(OBJECTS + "Piano/StaticMesh/EnvObjMD_Piano_A.gltf"),
	"Safe_A": preload(OBJECTS + "Safe/StaticMesh/EnvObjMD_Safe_A.gltf"),
	"Smith_Fireplace": preload(OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Fireplace.gltf"),
	"Smith_Fuigo": preload(OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Fuigo.gltf"),
	"Smith_Kanadoko": preload(OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Kanadoko.gltf"),
	"Smith_Table_A": preload(OBJECTS + "Smith/StaticMesh/EnvObjMD_Smith_Table_A.gltf"),
	"Spinning_A_Wheel": preload(OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_A_Wheel.gltf"),
	"Spinning_Loom_A": preload(OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_Loom_A.gltf"),
	"Spinning_Sewing_A_YarnBall_B": preload(OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_Sewing_A_YarnBall_B.gltf"),
	"Spinning_Storage_A_Basket_A": preload(OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_Storage_A_Basket_A.gltf"),
	"Spinning_Torso_A": preload(OBJECTS + "Spinning/StaticMesh/EnvObjMD_Spinning_Torso_A.gltf"),
	"Stairs_A_Medium": preload(OBJECTS + "Stairs/StaticMesh/EnvObjMD_Stairs_A_Medium.gltf"),
	"Table_C_M": preload(OBJECTS + "Table/StaticMesh/EnvObjMD_Table_C_M.gltf"),
	"Table_Kitchen_A_200A": preload(OBJECTS + "Table/StaticMesh/EnvObjMD_Table_Kitchen_A_200A.gltf"),
	"Table_Luxury_A_S": preload(OBJECTS + "Table/StaticMesh/EnvObjMD_Table_Luxury_A_S.gltf"),
	"Table_Luxury_B": preload(OBJECTS + "Table/StaticMesh/EnvObjMD_Table_Luxury_B.gltf"),
	"Timber_A_M": preload(OBJECTS + "Timber/StaticMesh/EnvObjMD_Timber_A_M.gltf"),
	"Timber_B_Board_Bundle": preload(OBJECTS + "Timber/StaticMesh/EnvObjMD_Timber_B_Board_Bundle.gltf"),
	"Treasure_A": preload(OBJECTS + "Treasure/StaticMesh/EnvObjMD_Treasure_A.gltf"),
	"Treasure_B_ClothesBox_A": preload(OBJECTS + "Treasure/StaticMesh/EnvObjMD_Treasure_B_ClothesBox_A.gltf"),
	"Treasure_B_Scroll_Brown": preload(OBJECTS + "Treasure/StaticMesh/EnvObjMD_Treasure_B_Scroll_Brown.gltf"),
	"Treasure_B_Scroll_Green": preload(OBJECTS + "Treasure/StaticMesh/EnvObjMD_Treasure_B_Scroll_Green.gltf"),
	"Trunk_A_M": preload(OBJECTS + "Trunk/StaticMesh/EnvObjMD_Trunk_A_M.gltf"),
	"Trunk_A_S": preload(OBJECTS + "Trunk/StaticMesh/EnvObjMD_Trunk_A_S.gltf"),
	"Vase_B_L_A": preload(OBJECTS + "Vase/StaticMesh/EnvObjMD_Vase_B_L_A.gltf"),
	"Vase_B_L_B": preload(OBJECTS + "Vase/StaticMesh/EnvObjMD_Vase_B_L_B.gltf"),
	"Woodstump_A_Axe": preload(OBJECTS + "Woodstump/StaticMesh/EnvObjMD_Woodstump_A_Axe.gltf"),
}

# Bed centres, dining table, work and rest positions, then light colour.
const PLANS := {
	1: [[Vector2(1.4, 1.4)], Vector2(6.3, 3.8), Vector2(4, 1.9), Vector2(3, 3.6), "ffd996"],
	2: [[Vector2(4.6, 1.4), Vector2(8.4, 1.4)], Vector2(4, 6.7), Vector2(7.5, 6), Vector2(2, 5), "ffcf97"],
	3: [[Vector2(6.8, 1.4)], Vector2(3, 2.6), Vector2(5, 3), Vector2(6, 4.4), "ffad69"],
	4: [[Vector2(8.5, 1.4)], Vector2(6, 6.4), Vector2(3, 5.8), Vector2(4, 2), "c3ffd3"],
	5: [[Vector2(2, 8.5), Vector2(7, 8.5)], Vector2(4.6, 2), Vector2(7.3, 3.8), Vector2(5, 6), "b7dbff"],
	6: [[Vector2(1.6, 8.4)], Vector2(6.6, 7.8), Vector2(5.8, 2.8), Vector2(3.5, 6), "ff8d52"],
	7: [[Vector2(1.3, 1.4)], Vector2(6.9, 2.6), Vector2(4, 3), Vector2(3, 4.6), "ffb9cd"],
	8: [[Vector2(2.2, 1.4)], Vector2(6.8, 5.7), Vector2(4.3, 6.3), Vector2(4, 3), "a6f5ee"],
	9: [[Vector2(7, 1.4)], Vector2(5, 4.05), Vector2(2.7, 2.5), Vector2(6.5, 4.3), "ffcb86"],
	10: [[], Vector2(4, 7.5), Vector2(5, 3), Vector2(6.5, 6), "ffcd79"],
	11: [[], Vector2(3, 6), Vector2(5.8, 3.6), Vector2(7, 6), "acccff"],
	12: [[], Vector2(5.7, 7.5), Vector2(4, 2.6), Vector2(2.5, 6.5), "e8baff"],
}

const UPPER_BEDS := {10: Vector2(7.5, 1.5), 11: Vector2(2, 8.4), 12: Vector2(8, 5)}
const STAIRS := Vector2(8.3, 3.6)

var home_id: int
var origin: Vector3
var door: Vector3


func setup(id: int, corner: Vector3, entrance: Vector3) -> void:
	home_id = id
	origin = corner
	door = entrance
	var plan: Array = PLANS[id]
	_anchor("Entrance", door + Vector3.RIGHT * 0.5)
	_anchor("Spawn", door + Vector3.RIGHT * 2)
	_anchor("Work", _point(plan[2]))
	_anchor("Rest", _point(plan[3]))
	_anchor("Dining", _point(plan[1]) + Vector3.LEFT * 1.5)
	if home_id in UPPER_BEDS:
		_anchor("Stairs", _point(STAIRS) + Vector3.LEFT * 1.9)
		_anchor("Bed", _point(UPPER_BEDS[id]) + Vector3.RIGHT * 1.1)
	else:
		var bedside := Vector3.RIGHT * 1.1
		if id == 4:
			bedside = Vector3.BACK * 2.2
		elif id == 9:
			bedside = Vector3.LEFT * 1.2
		_anchor("Bed", _point(plan[0][0]) + bedside)


func _anchor(title: String, location: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = title
	marker.position = location
	add_child(marker)


func _point(at: Vector2) -> Vector3:
	return origin + Vector3(at.x, 0, at.y)


func furnish(source: Node3D, sill: Vector3, upstairs := false) -> void:
	if has_node("Fittings"):
		return
	var fittings := Node3D.new()
	fittings.name = "Fittings"
	add_child(fittings)
	var plan: Array = PLANS[home_id]
	var shift := door - sill
	var narrow := door.z - origin.z > 4
	var bed_center := Vector2(1.3, 1.2) if narrow else Vector2(4.8, 1.4)
	for child: Node3D in source.get_children():
		# Imported visuals and their baked collision bodies are siblings.
		if child is AnimatedSprite3D:
			continue
		var path: String = child.get_meta("model_path", child.scene_file_path)
		var local := child.position + shift - origin
		if "_Bed_A_" in path:
			if absf(local.x - bed_center.x) < 0.5:
				for bed: Vector2 in ([UPPER_BEDS[home_id]] if upstairs else plan[0]):
					_copy(child, fittings, shift + Vector3(bed.x - bed_center.x, 0, bed.y - bed_center.y))
			continue
		var kitchen := not upstairs and local.x >= 8.7 and (narrow or local.z > 5.6)
		if "_Spinning_" in path and home_id != 7:
			continue
		if path.is_empty() or "EnvBdgMD" in path or "_Candle" in path or "_Mat_" in path or kitchen:
			_copy(child, fittings, shift)
	var light := OmniLight3D.new()
	light.position = origin + Vector3(6, 3, 3 if narrow else 5)
	light.light_color = Color(plan[4])
	light.omni_range = 9
	light.light_energy = 2.2
	fittings.add_child(light)
	if upstairs:
		_suite()
		return
	if home_id in UPPER_BEDS:
		_item("Stairs_A_Medium", STAIRS.x, STAIRS.y, 2.85, 90)
		var label := Label3D.new()
		label.position = $Stairs.position + Vector3.UP * 2.55
		label.text = "E · Lên tầng"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color("ffdf99")
		label.pixel_size = 0.007
		fittings.add_child(label)
	_dining(plan[1])
	_decorate()


func _copy(child: Node3D, parent: Node3D, offset: Vector3) -> void:
	var copy := child.duplicate(0) as Node3D
	copy.position += offset
	parent.add_child(copy)


func _item(key: String, x: float, z: float, width: float, yaw := 0.0, height := 0.0) -> float:
	var model := (ITEMS[key] as PackedScene).instantiate() as Node3D
	model.rotation_degrees.y = yaw
	$Fittings.add_child(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if not bounds.has_surface() else bounds.merge(box)
	var factor := width / maxf(bounds.size.x, bounds.size.z)
	model.scale *= factor
	model.position = origin + Vector3(x, height, z) - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	var size := bounds.size * factor
	if height == 0 and size.y > 0.25:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size * Vector3(0.85, 1, 0.85)
		shape.shape = box
		body.position = origin + Vector3(x, size.y * 0.5, z)
		body.add_child(shape)
		$Fittings.add_child(body)
	return height + size.y


func _dining(at: Vector2) -> void:
	var table := "Table_Luxury_B" if home_id >= 10 else "Table_C_M"
	var rug := "Carpet_Desert_B_3W3D" if home_id in [3, 6, 10, 12] else "Carpet_Non_A_2W3D"
	_item(rug, at.x, at.y, 2.8, 0, 0.015)
	var top := _item(table, at.x, at.y, 1.65)
	var seat := "Chair_Luxury_A_Chair" if home_id >= 10 else "Chair_A"
	for side in [-1, 1]:
		_item(seat, at.x, at.y + side * 1.15, 0.64, 90 * side)
	var setting: String = {
		1: "Fish_A_Grill_A", 2: "Bread_A_Plainbread_Pair", 3: "Cup_A_Orange_R",
		4: "Flower_B_Pot_Single", 5: "Food_A_Cheese_S", 6: "Food_A_Meat",
		7: "Spinning_Sewing_A_YarnBall_B", 8: "Lab_A_Flask_C", 9: "Fruit_B_Apple_A",
		10: "Treasure_B_Scroll_Green", 11: "Book_A_Open", 12: "Fruit_A_Grape",
	}[home_id]
	_item(setting, at.x, at.y, 0.45, 0, top)


func _decorate() -> void:
	match home_id:
		1:
			_item("Barrel_A_Open", 3, 0.65, 0.85)
			var basket := _item("Basket_A_S", 4, 0.7, 0.8)
			_item("Fish_A_Blue_B_BigFish", 4, 0.7, 0.7, 20, basket)
			_item("Furniture_Chest_A", 6.3, 0.55, 1.6)
		2:
			_item("Bed_B_Baby", 1.3, 1, 1.6)
			_item("Furniture_B_Closet_B", 6.5, 0.6, 1.3)
			_item("Chair_B_Wood_A_Child_A", 5.1, 6.7, 0.55)
			_item("Chair_Sofa_A_TwoSeat", 1, 7, 2, 0)
		3:
			_item("Clock_A", 1, 0.8, 0.9)
			_item("Chair_Rocking_A", 7.3, 4.5, 1.25, -65)
			_item("Fireplace_D", 4.7, 0.75, 1.65)
			_item("Fireplace_Firewood_A_Case_A_S", 5.1, 5.3, 0.9)
		4:
			for i in 4:
				_item("FoliagePlant_A", 1 + i * 1.65, 0.9, 1.25)
			_item("Flower_B_Pot_BigYellow", 1, 5.4, 1.35)
			_item("Flower_B_Pot_Red", 1.2, 7, 1.2)
			_item("Chair_Bench_A_M", 3, 8.8, 2.6)
			_item("Flower_B_Pot_White", 7.6, 8.8, 1)
		5:
			_item("Furniture_B_Closet_A", 5, 9, 1.7)
			_item("Trunk_A_M", 1.2, 5.7, 1.3)
			_item("Trunk_A_S", 8.6, 6, 0.8)
			_item("Chair_Bench_A_S", 1.3, 1, 1.8)
			_item("Furniture_Chest_A", 8.4, 1.3, 1.5)
		6:
			_item("Smith_Fireplace", 8.5, 1.6, 2.75, -90)
			_item("Smith_Fuigo", 8.8, 4, 1.45)
			_item("Smith_Kanadoko", 4.7, 2, 1.5)
			var coals := OmniLight3D.new()
			coals.position = origin + Vector3(7.2, 1, 1.6)
			coals.light_color = Color("ff5f26")
			coals.light_energy = 4
			coals.omni_range = 4
			$Fittings.add_child(coals)
			_item("Smith_Table_A", 2.2, 1, 2)
			_item("Fireplace_Firewood_A_Case_A_M", 4, 9, 1.4)
		7:
			_item("Spinning_Loom_A", 3.9, 1.2, 2.1)
			_item("Spinning_A_Wheel", 5, 5, 1.25)
			_item("Spinning_Torso_A", 1.2, 5.5, 0.55)
			_item("Spinning_Storage_A_Basket_A", 6.6, 5.2, 0.85)
		8:
			_item("Lab_A_Bed_A", 1.3, 7.8, 2.4)
			var top := _item("Table_Kitchen_A_200A", 4.4, 8, 2.55)
			_item("Lab_A_Bottle_B_Green", 3.65, 8, 0.3, 0, top)
			_item("Lab_A_Scales", 4.4, 8, 0.65, 0, top)
			_item("Lab_A_TestTubeStand_B", 5.2, 8, 0.65, 0, top)
			_item("Furniture_C_Cupboard_A", 8.7, 1, 2.2)
			_item("FoliagePlant_A", 6, 1, 1.6)
		9:
			_item("Timber_B_Board_Bundle", 1.35, 0.8, 1.7)
			_item("Woodstump_A_Axe", 1, 2.5, 1.1)
			_item("Timber_A_M", 3.5, 0.7, 1.65)
			_item("Chair_Bench_A_S", 7.6, 4.95, 1.45, 90)
		10:
			_item("Barrel_A_Stand", 1.2, 1.2, 1.8)
			_item("Barrel_A", 2.8, 1, 1)
			_item("Safe_A", 5.6, 1, 1.65)
			_item("Furniture_D_WritingDesk_M", 4.6, 4.4, 2.5)
			_item("Treasure_A", 1.2, 7.6, 1.5)
		11:
			for x in [1.4, 4, 6.6]:
				_item("Book_BookShelf_B", x, 0.7, 2.35)
			var desk := _item("Furniture_E_WritingDesk", 5.6, 5.4, 2.2)
			_item("Book_A_Open", 5.6, 5.4, 0.85, 0, desk)
			_item("Book_BookWagon_A", 5.6, 8.6, 1.85)
			_item("Chair_Sofa_A_OneSeat", 1.5, 8.6, 1.4)
		12:
			_item("Piano_A", 2, 1.4, 2.5)
			_item("Chair_Luxury_A_Sofa_Purple", 5.9, 1, 2.8)
			_item("Vase_B_L_A", 1, 5.4, 1)
			_item("Vase_B_L_B", 1, 8.6, 1)
			_item("Carpet_Desert_A", 4.9, 4.2, 3.3, 0, 0.02)


func _suite() -> void:
	match home_id:
		10:
			_item("Furniture_D_Closet_L", 9, 7.5, 1.7, 0)
			_item("Treasure_B_ClothesBox_A", 5.5, 1.2, 1.6)
			_item("Trunk_A_M", 3.8, 1, 1.4)
			_item("Carpet_Desert_B_Large", 5, 6, 4, 0, 0.015)
			_item("Chair_Luxury_A_Sofa", 1.4, 7, 2.3, 0)
			var desk := _item("Table_Luxury_A_S", 5, 6, 1.9)
			_item("Treasure_B_Scroll_Brown", 5, 6, 1, 0, desk)
		11:
			_item("Book_BookShelf_A_B", 9, 2, 2.15, 0)
			_item("Book_BookShelf_A_B", 9, 5.3, 2.15, 0)
			_item("Book_BookShelf_A_B", 9, 8.6, 2.15, 0)
			_item("Carpet_Non_A_4W4D", 4.7, 3.5, 4, 0, 0.02)
			_item("Chair_Rocking_A", 4, 3, 1.4, 40)
			_item("Lamp_Stand_B_Single", 5, 1.4, 0.8)
			_item("Book_BookWagon_A", 5.4, 7.5, 1.65)
			_item("Clock_A", 1.2, 1, 1.3)
		12:
			_item("Carpet_Desert_A_Large", 5, 5, 5.6, 0, 0.015)
			_item("Chair_Luxury_A_Sofa_Purple", 4.3, 8.5, 3, 180)
			_item("Furniture_D_WritingDesk_M", 4.3, 1.2, 2.8)
			_item("Chair_Luxury_A_Chair_Purple", 4.3, 2.5, 1)
			for z in [2.2, 7.8]:
				_item("Flower_B_Pot_Red", 8.3, z, 1.3)
				_item("Lamp_Stand_A_Many", 6.8, z, 0.95)
