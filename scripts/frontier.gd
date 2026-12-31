extends Node

const PORT := "Cảng Lam"
const PEAK := "Đỉnh Tuyết"
const SANDS := "Cồn Hổ Phách"
const RUINS := "Thành Cổ"
const CENTERS := {PORT: 330, PEAK: 260, SANDS: 400, RUINS: 470}
const SHIP := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Ship/StaticMesh/EnvObjMD_Ship_A.gltf")
const PAVING := preload("res://assets/materials/court/flagstones.tres")
const MASONRY := preload("res://assets/materials/court/stone.tres")
@onready var world = get_parent()
@onready var hero = world.player
var stops := {}


func _ready() -> void:
	for title: String in CENTERS:
		var center := Vector3(CENTERS[title], 0, 0)
		stops[title] = {"Làng Đèn" if title == PORT else PORT: center + Vector3(-12, 0, 4)}
		world._place(world.WAGON, center + Vector3(-12, 0, 4), 0.9)
		_sign(center + Vector3(-12, 0, 4), "Xe trở về")
		var floor_mat := PAVING.duplicate() as StandardMaterial3D
		floor_mat.albedo_color = Color("9c8d82") if title == PORT else Color("80867b")
		if title == SANDS or title == PEAK:
			floor_mat.albedo_texture = preload("res://assets/materials/natural_map/dirt.png")
			floor_mat.albedo_color = Color(1.8, 1.25, 0.64) if title == SANDS else Color(1.8, 2.3, 3.0)
		world._block(center + Vector3.DOWN * 0.5, Vector3(32, 1, 20), floor_mat)
		for side in [-1, 1]:
			world._block(center + Vector3(16 * side, 2, 0), Vector3(0.5, 6, 21), null)
			world._block(center + Vector3(0, 2, 10 * side), Vector3(33, 6, 0.5), null)
		if title == PORT:
			_harbor(center)
		else:
			_wilds(center, title)
	_sign(Vector3(17, world._height(17, 1), 1), "Xe đi Cảng Lam")


func _sign(point: Vector3, caption: String) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = point + Vector3.UP * 2.6
	label.pixel_size = 0.011
	label.modulate = Color("ffe1a1")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _harbor(center: Vector3) -> void:
	var water := world.stream.duplicate() as ShaderMaterial
	water.set_shader_parameter("world_uv", true)
	water.set_shader_parameter("fade_uv_edges", false)
	world._block(center + Vector3.DOWN * 0.65, Vector3(95, 0.2, 70), water, false)
	world._place(SHIP, center + Vector3(10, -0.6, 14), 0.35)
	for i in 3:
		var point := center + Vector3(-10 + 9 * i, 0, -7)
		world._place(world.HOUSES[i], point, 1.0).rotation.y = PI / 2
		world._block(point + Vector3.UP * 2, Vector3(5, 4, 5), null)
		world._place(world.LAMP, point + Vector3(3, 0, 3), 0.85)
		world._light(point + Vector3(3, 2, 3), Color("ffb56e"))
		var destination: String = [PEAK, SANDS, RUINS][i]
		var post := point + Vector3(0, 0, 4)
		stops[PORT][destination] = post
		world._place(world.SIGN, post, 0.85)
		_sign(post, destination)
	for i in 14:
		var point := center + Vector3(2 * i - 13, 0, 9.5)
		world._place(world.POST, point, 1.0)
		if i % 4 == 0:
			world._place(world.BARREL, point + Vector3.LEFT, 0.95)
	for i in 5:
		world._place(world.CRATE, center + Vector3(13, 0, i - 4), 0.95)


func _wilds(center: Vector3, title: String) -> void:
	for i in 21:
		var p := center + Vector3(i * 2 - 20, -1, -11 - cos(i * 2.0))
		world._rock(p, (3.3 if title == PEAK else 1.6) + sin(i))
		if title == PEAK:
			world._place(world.TREE, p + Vector3.FORWARD * 2, 1.4)
	for side in [-1, 1]:
		for i in 4:
			var p := center + Vector3(-7 + i * 5, 0, side * 5)
			if title == RUINS:
				var height := 2.8 + sin(i * 4 + side)
				world._block(p + Vector3.UP * height / 2, Vector3(1.4, height, 1.4), MASONRY)
				world._block(p + Vector3.UP * height, Vector3(2, 0.35, 2), PAVING)
				world._place(world.BRUSH, p + Vector3.RIGHT, 1.3)
			elif title == PEAK:
				world._place(world.TREE, p, 0.65 if side > 0 else 1.1)
				world._rock(p, 0.6)
			else:
				world._rock(p, 1.1)
				world._place(world.BRUSH, p + Vector3.LEFT, 0.65)
			world._block(p + Vector3.UP, Vector3(1, 2, 1), null)
	var foe: Array = {PEAK: ["Sói băng", world.WOLF], SANDS: ["Kỳ đà cát", "0120_LzdDst_M_A"],
		RUINS: ["Vệ binh cổ", "1310_SklDng_M_A"]}[title]
	world._spawn_enemy(foe[0], foe[1], center + Vector3(4, 0, 0), 1.9, 90, 2.8)


func area() -> String:
	for title: String in CENTERS:
		if absf(hero.position.x - CENTERS[title]) < 20:
			return title
	return ""


func visit(title: String) -> void:
	hero.reset_movement()
	if title == "Làng Đèn":
		hero.position = Vector3(17, world._height(17, 2) + 0.1, 2)
	else:
		hero.position = Vector3(CENTERS[title] - 9, 0.1, 3)
	hero.reset_physics_interpolation()
	GameMenu.destination = ""
	world.message = title
	world.message_time = 1.3


func nearby() -> String:
	var region := area()
	if region.is_empty():
		return PORT if Vector2(hero.position.x, hero.position.z).distance_to(Vector2(17, 1)) < 2 else ""
	for title: String in stops[region]:
		if hero.position.distance_to(stops[region][title]) < 2.0:
			return title
	return ""
