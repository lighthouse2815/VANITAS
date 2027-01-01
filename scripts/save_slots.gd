extends RefCounted

const AREAS := {
	"Hầm Vọng": "res://scenes/silverwood.tscn",
	"Nhà ven biển": "res://scenes/silverwood.tscn",
	"Quán Sóng": "res://scenes/silverwood.tscn",
	"Thư viện": "res://scenes/silverwood.tscn",
	"Lâu đài": "res://scenes/silverwood.tscn",
	"Địa đạo": "res://scenes/silverwood.tscn",

	"Cảng Lam": "res://scenes/silverwood.tscn",
	"Đỉnh Tuyết": "res://scenes/silverwood.tscn",
	"Cồn Hổ Phách": "res://scenes/silverwood.tscn",
	"Thành Cổ": "res://scenes/silverwood.tscn",

	"New Delsta": "res://scenes/octopath_city.tscn",
	"Rừng Bạc": "res://scenes/silverwood.tscn",
	"Làng Đèn": "res://scenes/silverwood.tscn",
	"Hang Tro": "res://scenes/silverwood.tscn",
	"Đền Tro": "res://scenes/main.tscn",
}
const QUEST_FLAGS := [&"temple_completed", &"lantern_started", &"lantern_rewarded",
	&"chest_open", &"skeleton_slain", &"boss_slain", &"wolf_slain", &"sea_slain", &"twin_hook"]
const FILE := "user://vanitas_slot_%d.cfg"


static func checkpoint(scene: Node, point: Vector3) -> String:
	if scene.has_node("Mouth"):
		if point.x >= 240:
			return scene.frontier.area()
		if scene.room_index() >= 0:
			return "Làng Đèn"
		if point.x > 60:
			return "Hang Tro"
		return "Làng Đèn" if point.x > 3 else "Rừng Bạc"
	return AREAS.find_key(scene.scene_file_path) if scene.scene_file_path in AREAS.values() else ""


static func read(slot: int) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(FILE % slot) != OK:
		return {}
	var data: Variant = file.get_value("save", "journey", {})
	if not data is Dictionary or data.get("version") != 1 or not AREAS.has(data.get("area")):
		return {}
	if not data.has("city_district"):
		data.city_district = 0
	if not data.city_district is int or data.city_district < 0 or data.city_district > 3:
		return {}
	if data.city_district != 0 and data.area != "New Delsta":
		return {}
	if not data.get("date") is String or not data.get("hour") is float:
		return {}
	if not is_finite(data.hour) or data.hour < 0 or data.hour >= 24:
		return {}
	if not data.has("spirit"):
		data.spirit = false
	if not data.spirit is bool:
		return {}
	if not data.has("twin_hook"):
		data.twin_hook = false
	if not data.has("sea_slain"):
		data.sea_slain = false
	if not data.has("supplies"):
		data.supplies = {}
	if not data.supplies is Dictionary:
		return {}
	for key in GameMenu.supplies:
		if not data.supplies.has(key):
			data.supplies[key] = 0
		if not data.supplies[key] is int or data.supplies[key] < 0:
			return {}
	if data.supplies.dragon > 1 or data.supplies.gull > 1:
		return {}
	if data.supplies.energy > 100:
		return {}
	if data.supplies.depth > 10 or data.supplies.slain > 7 or data.supplies.looted > 1 or data.supplies.layout > 4294967295:
		return {}
	if data.supplies.sigil > 1:
		return {}
	if data.supplies.rank >= GameMenu.RANKS.size() or data.supplies.job > GameMenu.Job.FISH:
		return {}
	if data.supplies.kills > 3 + data.supplies.rank:
		return {}
	if data.supplies.rune > 3 or (data.supplies.rune and not data.supplies.quality):
		return {}
	if data.supplies.bond > 3:
		return {}
	if data.supplies.decor > 3 or data.supplies.home > 1 or data.supplies.cache > 1:
		return {}
	if data.area == "Nhà ven biển" and not data.supplies.home:
		return {}
	if data.supplies.quality > 3 or data.supplies.temper > 5:
		return {}
	if not data.has("wolf_slain"):
		data.wolf_slain = false
	if not data.has("talents"):
		data.talents = [0, 0, 0]
	if not data.talents is Array or data.talents.size() != 3:
		return {}
	for rank in data.talents:
		if not rank is int or rank < 0 or rank > 3:
			return {}
	if not data.has("stance"):
		data.stance = 0
	if not data.stance is int or data.stance < 0 or data.stance >= 3:
		return {}
	if not data.has("experience"):
		data.experience = 0
	for field in ["experience", "health", "gold", "potions"]:
		if not data.get(field) is int or data[field] < 0:
			return {}
	for flag in QUEST_FLAGS + [&"sharpened", &"altar", &"enemy", &"paused"]:
		if not data.get(flag) is bool:
			return {}
	if data.supplies.gull and not data.sea_slain:
		return {}
	if data.twin_hook and (not data.sea_slain or data.supplies.bond != 3):
		return {}
	# Earlier version 1 slots predate the keeper's road.
	if not data.has("road_stage"):
		data.road_stage = 0
	if not data.road_stage is int or data.road_stage < 0 or data.road_stage > GameMenu.Road.OPEN:
		return {}
	if data.road_stage > 0 and not data.lantern_rewarded:
		return {}
	if not data.has("equipment"):
		data.equipment = {}
	if not data.equipment is Dictionary:
		return {}
	if data.equipment.has("tide") != data.sea_slain:
		return {}
	if data.equipment.has("fang") and not data.wolf_slain:
		return {}
	for item in data.equipment:
		if item not in ["armor", "ring", "fang", "tide"] or not data.equipment[item] is bool:
			return {}
	var memory: Variant = data.get("subaru_memory", {})
	if not memory is Dictionary:
		return {}
	if not memory.is_empty():
		if not memory.get("attack") is String or not memory.get("roll") is Vector3 or not memory.roll.is_finite():
			return {}
		if not memory.get("close") is bool or not memory.get("potion") is bool:
			return {}
	if data.health < 1:
		return {}
	return data


static func write(slot: int, scene: Node, menu: Node) -> Error:
	var player = scene.get_node("Player")
	var area := checkpoint(scene, player.position)
	if area.is_empty() or player.is_dead:
		return ERR_UNAVAILABLE
	var data := capture(scene, menu, area)
	var file := ConfigFile.new()
	file.set_value("save", "journey", data)
	var path := FILE % slot
	var error := file.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))


static func capture(scene: Node, menu: Node, area: String) -> Dictionary:
	var player = scene.get_node("Player")
	var data := {
		"version": 1, "road_stage": menu.road_stage, "area": area, "date": Time.get_datetime_string_from_system(false, true),
		"hour": float(WorldClock.hour), "paused": WorldClock.paused, "gold": player.gold, "potions": player.potions,
		"supplies": menu.supplies, "stance": player.stance, "experience": player.experience, "health": player.health, "sharpened": player.sharpened, "equipment": player.equipment,
		"spirit": player._spirit_active, "talents": player.talents, "subaru_memory": menu.subaru_memory,
		"altar": area == "Đền Tro" and scene.altar_awakened,
		"enemy": false,
	}
	for flag in QUEST_FLAGS:
		data[flag] = menu.get(flag)
	if scene.has_node("Districts"):
		data["city_district"] = scene.districts.current
	return data.duplicate(true)
