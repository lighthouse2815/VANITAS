extends Node

const PORT := "Cảng Lam"
const PEAK := "Đỉnh Tuyết"
const SANDS := "Cồn Hổ Phách"
const RUINS := "Thành Cổ"
const HOME := "Nhà ven biển"
const GUILD := "Bảng hội"
const INN := "Quán Sóng"
const LIBRARY := "Thư viện"
const KEEP := "Lâu đài"
const TUNNEL := "Địa đạo"
const Depths := preload("res://scripts/depths.gd")
var depths := Depths.new()
const CENTERS := {Depths.NAME: 810, PORT: 330, PEAK: 260, SANDS: 400, RUINS: 470,
	HOME: 540, INN: 590, LIBRARY: 640, KEEP: 690, TUNNEL: 740}
const EXITS := {HOME: PORT, INN: PORT, LIBRARY: PEAK, KEEP: RUINS, TUNNEL: KEEP}
const TABLE := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Table/StaticMesh/EnvObjMD_Table_A.gltf")
const BOOK := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Book/StaticMesh/EnvObjMD_Book_A_Mass.gltf")
const HALL := preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Indoor_House_A.gltf")
var decor: Node3D
var treasure: Node3D
const SHIP := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Ship/StaticMesh/EnvObjMD_Ship_A.gltf")
const PAVING := preload("res://assets/materials/court/flagstones.tres")
const MASONRY := preload("res://assets/materials/court/stone.tres")
@onready var world = get_parent()
@onready var hero = world.player
var stops := {}
const FISH := "Bến câu"
const SEA := "Vua Triều"
const HERB := "Dược thảo"
const ORE := "Mạch sắt"
const FORGE := "Lò luyện"
const ANVIL := "Đe rèn"
const FISHER := "Hải"
var fisher := preload("res://scripts/city_resident.gd").new()
var rain := CPUParticles2D.new()
var weather_time := 0.0
var raining := false
var hunters := {}
var sea_recovery := 0.0
const DRAGON := "Băng Long"
const GULL := "Hải Ưng"
var dialogue := PanelContainer.new()
var speech := Label.new()
var talking := 0.0
const CARAVAN := "Đoàn xe"
const STRANGER := "Khách áo xám"
const ATTACK := "Xe bị cướp"
var encounter := ""
var bandits := 0
var caravan_wait := 0.0
var trader := preload("res://scripts/city_resident.gd").new()
var wagon: Node3D
var regrow := {}
var bite := -1.0
var king: CharacterBody3D
var enraged := false
var wave := 4.0
var danger: MeshInstance3D


func _ready() -> void:
	for title: String in CENTERS:
		if title == Depths.NAME:
			continue
		var center := Vector3(CENTERS[title], 0, 0)
		if EXITS.has(title):
			_interior(title, center)
			continue
		stops[title] = {"Làng Đèn" if title == PORT else PORT: center + Vector3(-12, 0, 4)}
		world._place(world.WAGON, center + Vector3(-12, 0, 4), 0.9)
		_sign(center + Vector3(-12, 0, 4), "Xe trở về")
		var floor_mat := PAVING.duplicate() as StandardMaterial3D
		floor_mat.albedo_color = Color("9c8d82") if title == PORT else Color("80867b")
		if title == SANDS or title == PEAK:
			floor_mat.albedo_texture = preload("res://assets/materials/natural_map/dirt.png")
			floor_mat.albedo_color = Color(0.64, 0.54, 0.44) if title == SANDS else Color(0.65, 0.78, 0.92)
		if title != PORT:
			world._block(center + Vector3.DOWN * 0.6, Vector3(58, 1, 52), floor_mat, false)
		world._block(center + Vector3.DOWN * 0.5, Vector3(32, 1, 20), floor_mat)
		for side in [-1, 1]:
			world._block(center + Vector3(16 * side, 2, 0), Vector3(0.5, 6, 21), null)
			world._block(center + Vector3(0, 2, 10 * side), Vector3(33, 6, 0.5), null)
		if title == PORT:
			_harbor(center)
		else:
			_wilds(center, title)
	_station(PORT, HOME, Vector3(12, 0, -5), world.POT)
	_station(PORT, INN, Vector3(-14, 0, -4), world.BARREL)
	_station(PEAK, LIBRARY, Vector3(-11, 0, -5), world.HOUSES[1])
	_station(RUINS, KEEP, Vector3(-11, 0, -5), world.ENTRANCE)
	_station(PEAK, HERB, Vector3(9, 0, 3), world.FLOWER)
	_station(SANDS, ORE, Vector3(10, 0, -2), world.STONE)
	_station(RUINS, FORGE, Vector3(10, 0, 0), world.GOODS[2])
	_station(PORT, ANVIL, Vector3(-5, 0, 1), world.GOODS[2])
	wagon = world._place(world.WAGON, Vector3(396, 0, -2), 0.82)
	trader.position = Vector3(396, 0, -0.6)
	trader.setup(hero, "2250_CtySf001_Fml", 0.5, 0.6)
	add_child(trader)
	trader.hide()
	wagon.hide()
	_station(RUINS, Depths.NAME, Vector3(11, 0, 5), world.SIGN)
	add_child(depths)
	_setup_fisher()
	_sign(Vector3(17, world._height(17, 1), 1), "Xe đi Cảng Lam")


func _interior(title: String, center: Vector3) -> void:
	stops[title] = {EXITS[title]: center + Vector3(0, 0, 4)}
	var stone := title in [KEEP, TUNNEL]
	world._block(center + Vector3.DOWN * 0.25, Vector3(8, 0.5, 10), PAVING if stone else null)
	for side in [-1, 1]:
		world._block(center + Vector3(4 * side, 1, 0), Vector3(0.4, 5, 10), MASONRY if stone else null)
		world._block(center + Vector3(0, 1, 5 * side), Vector3(8, 5, 0.4), MASONRY if stone and side < 0 else null)
	if not stone:
		world._place(HALL, center + Vector3.LEFT * 4, 1).rotation.y = PI / 2
	world._light(center + Vector3.UP * 3, Color("ffcf90") if not stone else Color("98caff"))
	match title:
		HOME:
			_station(HOME, "Nghỉ ngơi", Vector3(2, 0, -2), world.GOODS[1])
			stops[HOME]["Trang trí"] = center + Vector3(-2, 0, -2)
			_decorate()
		INN:
			_station(INN, GUILD, Vector3(0, 0, -4), world.SIGN)
			_station(INN, "Bếp cá", Vector3(-2, 0, -2), world.BARREL)
			_station(INN, "Pha thuốc", Vector3(2, 0, -2), world.POT)
			world._place(TABLE, center + Vector3(-2, 0, 1), 0.85)
		LIBRARY:
			_station(LIBRARY, "Bản thảo", Vector3(0, 0, -2), TABLE)
			for i in 5:
				world._place(BOOK, center + Vector3(-3, 0, i - 3), 1.2)
		KEEP:
			for side in [-1, 1]:
				world._block(center + Vector3(2.5 * side, 1.7, 0), Vector3(0.9, 3.4, 0.9), MASONRY)
				world._place(world.LAMP, center + Vector3(2.5 * side, 0, -3), 1)
			world._spawn_enemy("Cận vệ đá", "1310_SklDng_M_A", center + Vector3.FORWARD * 2, 2.1, 110, 2.0)
		TUNNEL:
			stops[TUNNEL][SANDS] = center + Vector3(0, 0, -4)
			stops[TUNNEL]["Kho báu"] = center + Vector3(2, 0, 0)
			treasure = world._place(world.OPEN_CHEST if GameMenu.supplies.cache else world.CHEST, stops[TUNNEL]["Kho báu"], 1.0)
			world._crystals(center + Vector3(-3, 0, -1), Color("984fc4"))


func _decorate() -> void:
	if is_instance_valid(decor):
		decor.queue_free()
	var model: PackedScene = [world.CRATE, world.POT, world.LAMP, world.FLOWER][GameMenu.supplies.decor]
	decor = world._place(model, stops[HOME]["Trang trí"], 1)


func _station(region: String, title: String, offset: Vector3, model: PackedScene) -> void:
	var point := Vector3(CENTERS[region], 0, 0) + offset
	stops[region][title] = point
	world._place(model, point, 1.0)
	_sign(point, title)


func _sign(point: Vector3, caption: String) -> void:
	var label := Label3D.new()
	label.text = caption
	label.no_depth_test = true
	label.position = point + Vector3.UP * (1.6 if point.x >= 520 else 2.6)
	label.pixel_size = 0.011
	label.modulate = Color("ffe1a1")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _harbor(center: Vector3) -> void:
	stops[PORT][FISH] = center + Vector3(-5, 0, 8)
	stops[PORT][SEA] = center + Vector3(8, 0, 5)
	world._place(world.SIGN, stops[PORT][FISH], 0.75)
	world._crystals(stops[PORT][SEA], Color("47b3ee"))
	_sign(stops[PORT][FISH], FISH)
	_sign(stops[PORT][SEA], SEA)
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
				var height := 2.8 + sin(i * 4 + side) if side < 0 else 0.55
				world._block(p + Vector3.UP * height / 2, Vector3(1.4, height, 1.4), MASONRY)
				world._block(p + Vector3.UP * height, Vector3(2, 0.35, 2), PAVING)
				world._place(world.BRUSH, p + Vector3.RIGHT, 1.3)
			elif title == PEAK:
				if side < 0:
					world._place(world.TREE, p, 1.1)
				world._rock(p, 0.32 if side > 0 else 0.6)
			else:
				world._rock(p, 0.34 if side > 0 else 0.9)
				world._place(world.BRUSH, p + Vector3.LEFT, 0.65)
			world._block(p + Vector3.UP, Vector3(1, 2, 1), null)
	var foe: Array = {PEAK: ["Sói băng", world.WOLF], SANDS: ["Kỳ đà cát", "0120_LzdDst_M_A"],
		RUINS: ["Vệ binh cổ", "1310_SklDng_M_A"]}[title]
	var foe_body: CharacterBody3D = world._spawn_enemy(foe[0], foe[1], center + Vector3(4, 0, 0), 1.9, 90, 2.8)
	if title == RUINS or randf() < 0.35:
		world.empower_elite(foe_body)


func area() -> String:
	for title: String in CENTERS:
		if absf(hero.position.x - CENTERS[title]) < 20:
			return title
	return ""


func visit(title: String) -> void:
	hero.reset_movement()
	if title == Depths.NAME:
		depths.enter()
	elif EXITS.has(title):
		hero.position = Vector3(CENTERS[title], 0.1, 1.6)
	elif title == "Làng Đèn":
		hero.position = Vector3(17, world._height(17, 2) + 0.1, 2)
	else:
		hero.position = Vector3(CENTERS[title] - 9, 0.1, 3)
	hero.reset_physics_interpolation()
	GameMenu.destination = ""
	world.message = title
	world.message_time = 1.3
	if title == SANDS:
		_road_event()


func nearby() -> String:
	var region := area()
	if region.is_empty():
		return PORT if Vector2(hero.position.x, hero.position.z).distance_to(Vector2(17, 1)) < 2 else ""
	if hero.position.distance_to(fisher.position) < 1.75:
		return FISHER
	if region == KEEP and hero.position.z < -3 and absf(hero.position.x - CENTERS[KEEP]) < 1.6:
		return TUNNEL
	for title: String in stops[region]:
		if title in [DRAGON, GULL]:
			continue
		if hero.position.distance_to(stops[region][title]) < 2.0:
			return title
	return ""


func prompt(stop: String) -> String:
	if area() == Depths.NAME:
		return depths.hint(stop)
	if stop == GUILD:
		return "E · Hội mạo hiểm · Nhận hợp đồng hoặc đổi huy hiệu"
	var stock := GameMenu.supplies
	match stop:
		ATTACK:
			return "Cứu đoàn xe · Còn %d tên cướp" % bandits
		CARAVAN:
			return "E · Giao 1 dược thảo lấy 8 vàng và 1 danh tiếng"
		STRANGER:
			return "E · Khắc lại thuộc tính kiếm ngẫu nhiên · 8 vàng" if stock.quality else "Hãy rèn kiếm ở cảng trước khi khắc"
		FISHER:
			if _hook_ready():
				return "E · Hải · Nhận Lưỡi câu đôi"
			return "E · Hải · Tình bạn %d/3" % stock.bond
		HOME:
			return "E · Về nhà" if stock.home else "E · Mua nhà ven biển · %d vàng" % _house_price()
		"Trang trí":
			return "E · Đổi trang trí · Chậu cây, đèn hoặc hoa"
		"Nghỉ ngơi":
			return "E · Nghỉ 6 giờ, hồi đầy sinh lực"
		"Bếp cá":
			return "E · Nấu 1 cá với 1 dược thảo · Hồi đầy máu"
		"Pha thuốc":
			return "E · Pha 2 dược thảo thành 1 bình thuốc"
		"Bản thảo":
			return "E · Đọc nhật ký của người xây thành"
		"Kho báu":
			return "Rương đã mở" if stock.cache else "E · Mở rương cổ"
		TUNNEL:
			return "E · Đẩy viên đá lỏng"
		HERB, ORE:
			if regrow.has(stop):
				return "%s · Còn %d giây" % [stop, ceili(regrow[stop])]
			return "E · Thu hoạch " + stop
		FORGE:
			return "E · Luyện 2 quặng thành 1 thép · Có %d quặng" % stock.ore
		ANVIL:
			if stock.temper == 5:
				return "Kiếm đã đạt mức cường hóa tối đa"
			var action := "Rèn phẩm chất ngẫu nhiên" if not stock.quality else "Cường hóa +1 sát thương"
			return "E · %s · Tốn 1 thép · Có %d thép" % [action, stock.steel]
		FISH:
			if bite < 0:
				var gear := "Lưỡi câu đôi" if GameMenu.twin_hook else "Thả câu"
				return "E · %s · Đã có %d cá" % [gear, stock.fish]
			return "Cá cắn! E · Giật cần!" if bite <= 1.2 else "Đợi phao động…"
		SEA:
			if GameMenu.sea_slain:
				return "Biển đã yên · Vua Triều đã bị đánh bại"
			if is_instance_valid(king):
				return "Vua Triều · Né khỏi vòng sóng đỏ!"
			return "E · Dâng 2 cá gọi Vua Triều · Có %d cá" % GameMenu.supplies.fish
	return "E · Đi " + stop


func interact(stop: String) -> void:
	if area() == Depths.NAME:
		depths.interact(stop)
		return
	if stop == GUILD:
		GameMenu.open_guild()
		return
	var stock := GameMenu.supplies
	world.message_time = 0
	match stop:
		ATTACK:
			return
		CARAVAN:
			if stock.herb:
				stock.herb -= 1
				stock.renown += 1
				hero.gold += 8
				world.message = "Đoàn xe đã nhận thuốc · +8 vàng · +1 danh tiếng"
				_end_event()
			else:
				world.message = "Người đánh xe cần dược thảo từ Đỉnh Tuyết."
			world.message_time = 3
		STRANGER:
			if not stock.quality or hero.gold < 8:
				world.message = "Cần kiếm đã rèn và 8 vàng để khắc lại."
			else:
				hero.gold -= 8
				stock.rune = (stock.rune + randi_range(0, 1)) % 3 + 1
				world.message = "Khắc thành công · " + GameMenu.RUNES[stock.rune]
				_end_event()
			world.message_time = 3
		FISHER:
			_talk()
		HOME:
			if not stock.home:
				if hero.gold < _house_price():
					world.message = "Cần %d vàng để mua nhà" % _house_price()
					world.message_time = 2
					return
				hero.gold -= _house_price()
				stock.home = 1
			visit(HOME)
		"Trang trí":
			stock.decor = stock.decor % 3 + 1
			_decorate()
		"Nghỉ ngơi", "Bếp cá":
			if stop == "Bếp cá":
				if stock.fish < 1 or stock.herb < 1 or hero.health == hero.max_health:
					world.message = "Cần cá và dược thảo" if hero.health < hero.max_health else "Máu đã đầy"
					world.message_time = 2
					return
				stock.fish -= 1
				stock.herb -= 1
			else:
				WorldClock.hour = fposmod(WorldClock.hour + 6, 24)
			hero.health = hero.max_health
			hero.health_changed.emit(hero.health, hero.max_health)
			world.message = "Đã hồi đầy sinh lực"
			world.message_time = 2
		"Pha thuốc":
			if stock.herb >= 2:
				stock.herb -= 2
				hero.potions += 1
				world.message = "Pha thành công · Có %d bình thuốc" % hero.potions
			else:
				world.message = "Hãy tìm dược thảo ở Đỉnh Tuyết"
			world.message_time = 2
		"Bản thảo":
			world.message = "Ta giấu lối ra sa mạc giữa tường bắc lâu đài. Đẩy viên đá giữa hai đèn."
			world.message_time = 6
		"Kho báu":
			if not stock.cache:
				stock.cache = 1
				hero.gold += 35
				stock.steel += 2
				treasure.queue_free()
				treasure = world._place(world.OPEN_CHEST, stops[TUNNEL][stop], 1.0)
				world.message = "Kho báu · +35 vàng và 2 thép"
				world.message_time = 3
		HERB, ORE:
			if regrow.has(stop):
				return
			regrow[stop] = 35.0
			var amount := randi_range(2, 4)
			var key := "herb" if stop == HERB else "ore"
			stock[key] += amount
			world.message = "%s +%d · Tổng %d" % [stop, amount, stock[key]]
			world.message_time = 2.0
		FORGE:
			if stock.ore < 2:
				return
			stock.ore -= 2
			stock.steel += 1
			world.message = "Luyện thành công · Có %d thép" % stock.steel
			world.message_time = 1.5
		ANVIL:
			if stock.steel < 1 or stock.temper >= 5:
				return
			stock.steel -= 1
			var bonus := 1
			if not stock.quality:
				stock.quality = randi_range(1, 3)
				stock.rune = randi_range(1, 3)
				bonus = stock.quality * 2
			else:
				stock.temper += 1
			hero.attack_damage += bonus
			world.message = "Kiếm ronin +%d sát thương · I xem phẩm chất" % bonus
			world.message_time = 2.5
		FISH:
			world.message_time = 0
			if bite < 0:
				bite = randf_range(2.4, 5.0)
				return
			if bite <= 1.2:
				var caught := 2 if GameMenu.twin_hook else 1
				stock.fish += caught
				world.message = "Câu được %d cá! · Tổng %d con" % [caught, stock.fish]
			else:
				world.message = "Giật sớm quá! Đợi cá cắn rồi nhấn E."
			bite = -1
			world.message_time = 1.1
		SEA:
			if GameMenu.sea_slain or is_instance_valid(king) or GameMenu.supplies.fish < 2:
				return
			GameMenu.supplies.fish -= 2
			king = world._spawn_enemy(SEA, "1120_ClbSea_S_A", Vector3(338, 0, 1), 3.0, 270, 2.3)
			king.boss = true
			king.attack_damage = 23
			king.detect_range = 8
			king.leash_range = 12
			king.died.connect(_victory)
			world.message = "Vua Triều thức giấc! Tránh vòng đỏ trước khi sóng đánh."
			world.message_time = 3
		_:
			visit(stop)


func _victory() -> void:
	GameMenu.sea_slain = true
	sea_recovery = 20.0
	GameMenu.supplies.renown += 3
	hero.equipment["tide"] = true
	hero.gold += 40
	if is_instance_valid(danger):
		danger.queue_free()
	world.message = "Biển lặng · +40 vàng · Đã đeo Ấn Triều huyền thoại"
	world.message_time = 4


func _process(delta: float) -> void:
	_port_life(delta)
	sea_recovery = maxf(0.0, sea_recovery - delta)
	_world_hunts()
	caravan_wait = maxf(0.0, caravan_wait - delta)
	for key in regrow.keys():
		regrow[key] -= delta
		if regrow[key] <= 0:
			regrow.erase(key)
	if bite >= 0:
		if hero.is_dead or nearby() != FISH:
			bite = -1
		else:
			bite -= delta
			if bite < 0:
				world.message = "Cá đã tuột câu!"
				world.message_time = 1.0
	if GameMenu.sea_slain or not is_instance_valid(king) or not hero.is_physics_processing():
		return
	if not enraged and king.health * 2 <= king.max_health:
		enraged = true
		king.scale *= 1.2
		for side in [-1, 1]:
			world._spawn_enemy("Rắn biển", "0900_SnkSea_S_A", Vector3(338 + side * 3, 0, 2), 1.4, 45, 3.0)
		world.message = "Triều dâng · Rắn biển xuất hiện!"
		world.message_time = 2.5
	if hero.is_dead or hero.position.distance_to(king.position) > 10:
		if is_instance_valid(danger):
			danger.queue_free()
		wave = 3.0
		return
	wave -= delta
	if wave <= 1.3 and not is_instance_valid(danger):
		danger = MeshInstance3D.new()
		var disk := CylinderMesh.new()
		disk.top_radius = 2.6
		disk.bottom_radius = 2.6
		disk.height = 0.04
		var tint := StandardMaterial3D.new()
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tint.albedo_color = Color(1, 0.13, 0.03, 0.52)
		disk.material = tint
		danger.mesh = disk
		danger.position = Vector3(hero.position.x, 0.04, hero.position.z)
		add_child(danger)
	if wave <= 0:
		var offset: Vector3 = (hero.position - danger.position).slide(Vector3.UP)
		if offset.length() <= 2.6 and not hero.defend_hit(king):
			hero.take_damage(24, offset.normalized())
		danger.queue_free()
		wave = 3.5 if enraged else 5.5


func _house_price() -> int:
	return 25 if GameMenu.supplies.renown >= 3 else 35


func _setup_fisher() -> void:
	fisher.position = Vector3(330, 0, 6)
	fisher.setup(hero, "2240_CtySm001_Mle", 0.8, 0.6)
	add_child(fisher)
	# Keep rain behind the interface and use the same streak settings as New Delsta.
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	layer.add_child(rain)
	rain.emitting = false
	rain.position = Vector2(1100, -245)
	rain.rotation = 0.16
	rain.scale = Vector2(1.5, 19)
	rain.amount = 750
	rain.lifetime = 1.1
	rain.local_coords = true
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(720, 1)
	rain.direction = Vector2.DOWN
	rain.spread = 0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 76
	rain.initial_velocity_max = 115
	rain.color = Color(0.76, 0.87, 1, 0.32)
	world.get_node("Interface").add_child(dialogue)
	dialogue.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue.position = Vector2(-380, -183) + get_viewport().get_visible_rect().size * Vector2(0.5, 1)
	dialogue.custom_minimum_size = Vector2(760, 128)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("111827ef")
	style.set_content_margin_all(12)
	style.border_color = Color("d2ad70")
	style.set_border_width_all(2)
	dialogue.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	dialogue.add_child(row)
	var portrait := TextureRect.new()
	portrait.texture = fisher.sprite_frames.get_frame_texture(&"default", 0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2(100, 96)
	row.add_child(portrait)
	speech.add_theme_font_size_override("font_size", 22)
	speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(speech)
	dialogue.hide()


func _port_life(delta: float) -> void:
	if not WorldClock.paused:
		weather_time -= delta
		if weather_time <= 0:
			raining = randf() < 0.35
			weather_time = randf_range(35, 75)
	var at_port := absf(hero.position.x - CENTERS[PORT]) < 17
	rain.emitting = at_port and raining
	rain.visible = at_port
	world.wetness = move_toward(world.wetness, 1.0 if rain.emitting else 0.0, delta * 0.35) if at_port else 0.0
	talking -= delta
	if hero.is_dead or hero.position.distance_to(fisher.position) > 3:
		talking = 0
	dialogue.visible = talking > 0
	if dialogue.visible:
		return
	var shelter := raining or WorldClock.hour >= 18 or WorldClock.hour < 6
	if shelter != (fisher.position.x > 500):
		fisher.position = Vector3(592.5, 0, 1.0) if shelter else Vector3(330, 0, 6)
		fisher.setup(hero, "2240_CtySm001_Mle", 0.6, 0.6)
		fisher.reset_physics_interpolation()
	if GameMenu.destination == FISHER:
		if at_port:
			update_fisher_pin()
		else:
			GameMenu.destination = ""


func update_fisher_pin() -> void:
	var point: Vector3 = stops[PORT][INN] if fisher.position.x > 500 else fisher.position
	GameMenu.target = Vector2(point.x, point.z)


func _hook_ready() -> bool:
	return GameMenu.sea_slain and GameMenu.supplies.bond == 3 and not GameMenu.twin_hook


func _talk() -> void:
	if GameMenu.destination == FISHER:
		GameMenu.destination = ""
	var stock := GameMenu.supplies
	var line := "Biển êm rồi. Ta thường thả câu ở tấm biển bên trái."
	if raining:
		line = "Mưa thế này, đành để lưới mai phơi. Cậu vào trú cùng ta nhé."
	elif fisher.position.x > 500:
		line = "Đêm xuống rồi. Quán còn bếp nóng, cậu nấu cá đi."
	if _hook_ready():
		GameMenu.twin_hook = true
		line = "Thuyền lại ra khơi được rồi! Tặng cậu Lưỡi câu đôi. Mỗi lần giật cần trúng sẽ được hai cá."
	elif talking > 0 and stock.fish > 0 and stock.bond < 3:
		stock.fish -= 1
		stock.bond += 1
		stock.renown += 1
		line = "Cảm ơn cậu! Ta sẽ kể với mọi người trong cảng. Danh tiếng +1."
		if stock.bond == 3:
			stock.steel += 2
			line = "Tặng cậu hai thỏi thép! "
			line += "[E] Nhận Lưỡi câu đôi" if GameMenu.sea_slain else "Hạ Vua Triều rồi về gặp ta nhé. [J]"
	elif stock.bond == 3 and not GameMenu.sea_slain:
		line = "Hãy dâng hai cá ở cụm pha lê và hạ Vua Triều. Ta sẽ làm cho cậu một lưỡi câu đôi. [J]"
	elif stock.bond == 3:
		line += " Bạn hiền, nhớ ghé đe rèn để nâng kiếm."
	else:
		line += "  [E] Tặng 1 cá" if stock.fish else "  Ta đang cần cá cho bữa tối."
	speech.text = "Hải   ·   Ngư dân   ·   Tình bạn %d/3\n%s" % [stock.bond, line]
	talking = 6.0


func _road_event() -> void:
	if encounter.is_empty() and caravan_wait <= 0:
		encounter = [CARAVAN, STRANGER, ATTACK].pick_random()
		stops[SANDS][encounter] = trader.position
		trader.show()
		wagon.visible = encounter != STRANGER
		if encounter == ATTACK:
			bandits = 2
			for side in [-1, 1]:
				var enemy: CharacterBody3D = world._spawn_enemy("Cướp xương", "1310_SklDng_M_A", Vector3(396 + side * 2, 0, 1), 1.7, 68, 2.6)
				enemy.died.connect(_bandit_down)
	if encounter:
		world.message = "Đường sa mạc · %s · M xem vị trí" % encounter
		world.message_time = 3


func _bandit_down() -> void:
	bandits -= 1
	if bandits == 0:
		hero.gold += 16
		GameMenu.supplies.renown += 2
		world.message = "Đã cứu đoàn xe · Thưởng 16 vàng và 2 danh tiếng"
		world.message_time = 3
		_end_event()


func _end_event() -> void:
	stops[SANDS].erase(encounter)
	if GameMenu.destination == encounter:
		GameMenu.destination = ""
	encounter = ""
	caravan_wait = 60
	trader.hide()
	wagon.hide()


func night_hunt() -> bool:
	return WorldClock.hour >= 18 or WorldClock.hour < 6


func _world_hunts() -> void:
	if hero.is_dead:
		return
	var region := area()
	if region != PORT and region != PEAK:
		return
	var mountain := region == PEAK
	var name_tag := DRAGON if mountain else GULL
	if hunters.has(region):
		var current: CharacterBody3D = hunters[region]
		stops[region][name_tag] = current.position
		if GameMenu.destination == name_tag:
			GameMenu.target = Vector2(current.position.x, current.position.z)
		return
	var s := GameMenu.supplies
	if mountain:
		if s.dragon or not night_hunt():
			return
	elif s.gull or not raining or not GameMenu.sea_slain or sea_recovery > 0:
		return
	# Once encountered, keep the fight active through sunrise or a break in rain.
	var spot := Vector3(271, 0, -1) if mountain else Vector3(339, 0, 5)
	var folder := "0965_DraSnw_M_A" if mountain else "0370_BrdSea_M_A"
	var boss: CharacterBody3D = world._spawn_enemy(name_tag, folder, spot, 3.2, 360 if mountain else 310, 2.7 if mountain else 3.6)
	boss.boss = true
	boss.attack_damage = 29 if mountain else 24
	boss.detect_range = 6.5
	boss.leash_range = 10
	boss.died.connect(_hunt_reward.bind(region, name_tag))
	hunters[region] = boss
	if not mountain:
		stops[PORT].erase(SEA)
	stops[region][name_tag] = spot
	world.message = "%s xuất hiện ở phía đông · Nhấn M để ghim" % name_tag
	world.message_time = 4


func _hunt_reward(region: String, name_tag: String) -> void:
	var s := GameMenu.supplies
	s["dragon" if region == PEAK else "gull"] = 1
	s.tokens += 4
	s.cores += 2
	s.renown += 3
	hunters.erase(region)
	stops[region].erase(name_tag)
	if region == PORT:
		stops[PORT][SEA] = Vector3(338, 0, 5)
	if GameMenu.destination == name_tag:
		GameMenu.destination = ""
	world.message = "%s đã gục · +4 huy hiệu · +2 lõi · +3 danh tiếng" % name_tag
	world.message_time = 4
