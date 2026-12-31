extends Node3D

const NAME := "Hầm Vọng"
const CENTER := Vector3(810, 0, 0)
const GATE := "Cổng tầng"
const LOOT := "Rương tầng"
const FOES := [["Sói vực", "0600_WlfSnw_S_A"], ["Kỳ đà", "0120_LzdDst_M_A"],
	["Vệ binh", "1310_SklDng_M_A"], ["Rắn vực", "0900_SnkSea_S_A"]]

@onready var road = get_parent()
@onready var world = road.world
@onready var hero = road.hero
var props: Array[Node3D] = []
var chest: Node3D
var hazard: MeshInstance3D
var pulse := 0.0
var built := false


func _ready() -> void:
	road.stops[NAME] = {road.RUINS: CENTER + Vector3(-9, 0, 0), GATE: CENTER + Vector3(9, 0, 0)}
	var stone := road.PAVING.duplicate() as StandardMaterial3D
	stone.albedo_color = Color("68637b")
	world._block(CENTER + Vector3.DOWN * 0.5, Vector3(22, 1, 14), stone)
	for x in [-8, -4, 0, 4, 8]:
		world._block(CENTER + Vector3(x, 2, -6.2), Vector3(0.85, 4, 0.85), stone)
		world._place(world.LAMP, CENTER + Vector3(x, 0, -5.45), 0.85)
	for side in [-1, 1]:
		world._block(CENTER + Vector3(11 * side, 1.5, 0), Vector3(0.6, 4, 14), road.MASONRY)
		world._block(CENTER + Vector3(0, 1.5, 7 * side), Vector3(22, 4, 0.6), road.MASONRY if side < 0 else null)
		world._light(CENTER + Vector3(6 * side, 3, -2), Color("ffb070") if side < 0 else Color("6799ff"))
	world._place(world.SIGN, road.stops[NAME][road.RUINS], 0.8)
	world._crystals(road.stops[NAME][GATE], Color("60eddd"))
	hazard = MeshInstance3D.new()
	var plate := CylinderMesh.new()
	plate.height = 0.04
	plate.top_radius = 1.65
	plate.bottom_radius = 1.65
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate.material = mat
	hazard.mesh = plate
	add_child(hazard)


func _count() -> int:
	var depth: int = GameMenu.supplies.depth
	return 1 if depth == 10 else (3 if depth >= 5 else 2)


func remaining() -> int:
	var left := 0
	for i in _count():
		if not (GameMenu.supplies.slain & (1 << i)):
			left += 1
	return left


func enter() -> void:
	var s := GameMenu.supplies
	hero.position = CENTER + Vector3(-7, 0.1, 0)
	if built:
		return
	built = true
	if s.depth == 0:
		s.depth = 1
		s.layout = randi()
	var rng := RandomNumberGenerator.new()
	rng.seed = s.layout + s.depth
	var side := -1 if rng.randi_range(0, 1) else 1
	hazard.position = CENTER + Vector3(rng.randf_range(-2, 1), 0.04, side * 1.2)
	pulse = 0.0
	for i in 3:
		var pos := CENTER + Vector3(-5 + i * 5, 0.7, (3 + rng.randf()) * (-side if i == 2 else side))
		props.append(world._block(pos, Vector3(rng.randf_range(1.3, 3.5), 1.4, 1.5), road.MASONRY))
	var point := CENTER + Vector3(7, 0, side * 4)
	road.stops[NAME][LOOT] = point
	chest = world._place(world.OPEN_CHEST if s.looted else world.CHEST, point, 1.0)
	for i in _count():
		var kind: Array = FOES[rng.randi_range(0, FOES.size() - 1)]
		if s.slain & (1 << i):
			continue
		var final: bool = s.depth == 10
		var spot := CENTER + Vector3(2 + 2 * i, 0, [0, -2, 2][i])
		var mob: CharacterBody3D = world._spawn_enemy("Vua Vọng" if final else kind[0],
			FOES[2][1] if final else kind[1], spot, 2.9 if final else 1.7,
			420 if final else 42 + s.depth * 8, 2.5 + s.depth * 0.08)
		mob.attack_damage = 32 if final else 9 + s.depth * 2
		mob.boss = final
		mob.detect_range = 7
		mob.leash_range = 13
		if not final and i == 0 and s.depth % 2 == 0:
			world.empower_elite(mob)
		mob.died.connect(_defeated.bind(i))


func _defeated(index: int) -> void:
	GameMenu.supplies.slain |= 1 << index
	if not remaining():
		world.message = "Tầng đã sạch · Mở rương rồi đến pha lê phía đông"
		world.message_time = 3.0


func hint(stop: String) -> String:
	var s := GameMenu.supplies
	var prefix := "Hầm Vọng %d/10 · " % s.depth
	if stop == road.RUINS:
		return prefix + "E · Rút về Thành Cổ"
	if remaining():
		return prefix + "Còn %d địch · Tránh bẫy đỏ" % remaining()
	if stop == LOOT:
		return prefix + ("Đã mở rương" if s.looted else "E · Mở rương")
	if stop == GATE:
		return prefix + ("E · Nhận thưởng và về hội" if s.depth == 10 else "E · Xuống tầng tiếp")
	return prefix + "Cổng đông đã mở"


func interact(stop: String) -> void:
	var s := GameMenu.supplies
	if stop == road.RUINS:
		road.visit(road.RUINS)
	elif remaining():
		return
	elif stop == LOOT and not s.looted:
		s.looted = 1
		hero.gold += 4 + s.depth
		hero.potions += 1
		chest.queue_free()
		chest = world._place(world.OPEN_CHEST, road.stops[NAME][LOOT], 1.0)
		world.message = "Rương tầng · +%d vàng · +1 thuốc" % (4 + s.depth)
		world.message_time = 2
	elif stop == GATE:
		for prop in props:
			prop.queue_free()
		props.clear()
		chest.queue_free()
		built = false
		s.looted = 0
		s.slain = 0
		if s.depth == 10:
			s.depth = 0
			s.tokens += 6
			s.steel += 3
			road.visit(road.INN)
			world.message = "Chinh phục Hầm Vọng · +6 huy hiệu · +3 thép"
			world.message_time = 4
		else:
			s.depth += 1
			road.visit(NAME)


func _process(delta: float) -> void:
	if not built or absf(hero.position.x - CENTER.x) > 12 or not hero.is_physics_processing():
		return
	hazard.visible = remaining() > 0
	if not hazard.visible:
		return
	pulse += delta
	hazard.mesh.material.albedo_color = Color(1, 0.1, 0.04, 0.8) if pulse >= 1.7 else Color(1, 0.6, 0.1, 0.28)
	if pulse >= 2.6:
		pulse = 0
		var offset: Vector3 = hero.position - hazard.position
		if offset.y < 0.55 and offset.slide(Vector3.UP).length() < 1.65:
			hero.take_damage(14, offset.normalized())
