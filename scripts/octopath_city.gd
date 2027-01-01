extends Node3D
## Main city, using the approved source layout and VANITAS controls.

const EXPLORATION_CAMERA = preload("res://scripts/game_camera.gd")
const PLAYER_SCENE = preload("res://scenes/player.tscn")
const Resident = preload("res://scripts/city_resident.gd")
const Districts = preload("res://scripts/city_districts.gd")
const CAMERA_YAW := -PI * 0.5
# X/Z outline of the supported streets. Roofs and distant scenery extend past it.
const STREET_EDGE := [
	Vector2(-54.5, -5), Vector2(-30.3, -5), Vector2(-30.3, 7), Vector2(-33, 7),
	Vector2(-33, 15), Vector2(-25, 15), Vector2(-25, 13),
	Vector2(-23, 13), Vector2(-23, -30), Vector2(21, -30), Vector2(21, 11), Vector2(30, 11),
	Vector2(30, 23.5), Vector2(32.5, 23.5), Vector2(32.5, 21.5), Vector2(44, 21.5),
	Vector2(44, 34), Vector2(32.5, 34), Vector2(32.5, 32), Vector2(30, 32),
	Vector2(30, 48), Vector2(24, 48), Vector2(24, 72), Vector2(16, 72),
	Vector2(16, 96), Vector2(20, 96), Vector2(20, 124),
	Vector2(-11, 124), Vector2(-11, 96), Vector2(-8, 96), Vector2(-8, 70), Vector2(-20, 70),
	Vector2(-20, 73), Vector2(-31.5, 73), Vector2(-31.5, 70), Vector2(-42, 70),
	Vector2(-42, 71), Vector2(-44, 71), Vector2(-44, 70), Vector2(-55, 70),
	Vector2(-55, 67.5), Vector2(-56, 67.5), Vector2(-56, 60), Vector2(-72, 60),
	Vector2(-72, 69), Vector2(-83, 69), Vector2(-83, 11), Vector2(-72, 11),
	Vector2(-72, 22), Vector2(-63, 22),
	Vector2(-63, 18), Vector2(-54.5, 18),
]
# VANITAS destinations use the walkable side of each gate.
const TEMPLE_GATE := Rect2(37.0, 26.0, 7.0, 3.5)
# Cast down onto the doorstep, short of the automatic entry at x = 40.
const TEMPLE_DOORSTEP := Vector3(38.5, 6.0, 27.75)
# Indoor mesh roots and door thresholds from Twn_Cty_1_1_A and its Art sublevel.
const ROOM_SCALE := 2.0
const DOORS := {
	1: Vector3(-76.2, -2.85, 16),
	2: Vector3(-76.1, -2.85, 30),
	3: Vector3(-76.1, -2.85, 40),
	4: Vector3(-76.2, -2.85, 52),
	5: Vector3(-76.5, -2.85, 64),
	6: Vector3(-18, -1.73, -25.0),
	7: Vector3(-7, -1.2, -25.0),
	8: Vector3(4, -0.68, -25.0),
	9: Vector3(15, -0.15, -25.0),
	10: Vector3(15.4, 3.67, 101),
	11: Vector3(15.4, 3.67, 110),
	12: Vector3(-6, 3.67, 116),
	4846: Vector3(-19.15, 1.35, 45.5),
	4847: Vector3(-37.8, -2.75, 30.9),
	4848: Vector3(-37.7, -2.75, 33.55),
	4849: Vector3(-39.0, -2.75, 40.25),
	4850: Vector3(-8.0, 0.6, 32.55),
	4851: Vector3(-8.0, 0.6, 23.0),
}
const ROOM_NAMES := {
	1: "H01 · Nhà ven ngõ",
	2: "H02 · Nhà gia đình",
	3: "H03 · Nhà bên giếng",
	4: "H04 · Nhà làm vườn",
	5: "H05 · Nhà cho thuê",
	6: "H06 · Thợ rèn",
	7: "H07 · Thợ dệt",
	8: "H08 · Dược sĩ",
	9: "H09 · Thợ mộc",
	10: "H10 · Dinh thương nhân",
	11: "H11 · Dinh học giả",
	12: "H12 · Dinh quý tộc",
	4846: "Quán rượu", 4847: "Nhà dân phía tây", 4848: "Nhà dân phía đông",
	4849: "Nhà trọ", 4850: "Tiệm vật phẩm", 4851: "Tiệm vũ khí",
}
const HomeInterior = preload("res://scripts/home_interior.gd")
const HOMES := {
	1: {"layout": 4847}, 2: {"layout": 4848}, 3: {"layout": 4847},
	4: {"layout": 4848}, 5: {"layout": 4848}, 6: {"layout": 4848},
	7: {"layout": 4847}, 8: {"layout": 4848}, 9: {"layout": 4847},
	10: {"layout": 4848}, 11: {"layout": 4848}, 12: {"layout": 4848},
}
const CLOSED_ROADS := [
	Rect2(-39, -5, 6, 3), Rect2(21, 58, 3, 5),
]
# Inner boundaries of the three loops, in the same X/Z plane as STREET_EDGE.
const STREET_ISLANDS := [
	[Vector2(-72, 26), Vector2(-63, 26), Vector2(-63, 31.5),
		Vector2(-56, 31.5), Vector2(-56, 56), Vector2(-72, 56)],
	[Vector2(-19, 13), Vector2(15, 13), Vector2(15, -18), Vector2(-19, -18)],
	[Vector2(-1, 96), Vector2(10, 96), Vector2(10, 114), Vector2(-1, 114)],
]
static var temple_return_position := Vector3.INF

@onready var map: Node3D = $Map
@onready var camera: Camera3D = $Camera3D
@onready var districts: Districts = $Districts
@onready var loading: Control = $Interface/Loading
@onready var loading_label: Label = $Interface/Loading/Message
@onready var hud: Control = $Interface/HUD
@onready var status: Label = $Interface/HUD/Content/Status

var foreground: Dictionary[Node3D, Dictionary] = {}
var viewing_extension := false
var street_lamps: Array[OmniLight3D] = []
var displayed_minute := -1
var clock_paused := false
enum Weather { CLEAR, LIGHT_RAIN, RAIN, HEAVY_RAIN, STORM, FOG }
const WEATHER_NAMES := ["Trời quang", "Mưa nhỏ", "Mưa vừa", "Mưa to", "Giông sấm chớp", "Sương mù"]
const RAIN_LEVELS := [0.0, 0.25, 0.5, 0.85, 1.0, 0.0]
var weather := -1
var next_weather := Weather.values().pick_random() as int
var cloud_cover := 0.0
var cloud_material := ShaderMaterial.new()
var weather_seconds := 0.0
var rain_strength := 0.0
var fog_strength := 0.0
var wetness := 0.0
var puddles := ShaderMaterial.new()
var splash_timer := 0.0
var splashes: Array[CPUParticles3D] = []
var wind_time := 0.0
var street_wind := preload("res://scripts/weather/street_wind.gd").new()
var street_audio := preload("res://scripts/weather/street_audio.gd").new()
@onready var rain: CPUParticles2D = $Rain
var downpour: CPUParticles2D
var rooms := {}
var indoor_environment: Environment
var indoor_id := 0
var upper_rooms := {}
var upstairs := false
var street_return := Vector3.ZERO
var residents: Array[Resident] = []
var schedules: Dictionary[Resident, Vector2i] = {}
var rain_shelters: Dictionary[Resident, Resident] = {}
var chat_delay := 3.0
var speaker: Resident
var line_index := 0
@onready var dialogue: Label = $Interface/Dialogue/Line

var player: CharacterBody3D
var forest_gate := Vector3.ZERO
var spawn_position := Vector3.ZERO
var _safe_position := Vector3.ZERO
var _footprints: Array[Vector3] = []
var _floor_height := 0.0
var _previous_floor_height := 0.0
var _floor_velocity := 0.0
var _safe_elapsed := 0.0
var _changing_scene := false
var _district_notice_left := 0.0
var _loading_area := "thành phố"


func _apply_shadows() -> void:
	var sun: DirectionalLight3D = $Sun
	sun.shadow_enabled = GameMenu.quality != 2
	sun.directional_shadow_max_distance = 110.0 if GameMenu.quality == 0 else 60.0


func _ready() -> void:
	var saved_district := int(GameMenu.pending_save.get("city_district", 0))
	GameMenu.graphics_changed.connect(_apply_shadows)
	_apply_shadows()
	# Read floor state after movement; the camera follows the rendered player in _process.
	process_physics_priority = 100
	map.hide()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var yaw := Basis(Vector3.UP, CAMERA_YAW)
	camera.basis = yaw * Basis(Vector3.RIGHT, deg_to_rad(EXPLORATION_CAMERA.PITCH_DEGREES))
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(EXPLORATION_CAMERA.HORIZONTAL_FOV) * 0.5) / EXPLORATION_CAMERA.ASPECT_RATIO))
	map.loading_progress.connect(_show_loading_progress)
	var room_transforms := _build_rooms()
	# Move the backdrop houses, trees, fence and bollard before collision baking.
	for id in [3110, 3118]:
		room_transforms[id] = Transform3D(Basis.IDENTITY, Vector3(9, 0, 0))
	for id in [3271, 3273]:
		room_transforms[id] = Transform3D(Basis.IDENTITY, Vector3(0, 0, 5))
	for id in [3369, 3371, 3432, 3433, 3619, 4811]:
		room_transforms[id] = Transform3D(Basis.IDENTITY, Vector3(-10, 0, -8))
	if not await map.load_map("res://assets/data/octopath_city.json", true, rooms, room_transforms):
		loading_label.text = "Không thể tải thành phố.\nEsc · Thoát"
		return
	if not map.data.has("spawn"):
		loading_label.text = "Không tìm thấy điểm xuất phát.\nEsc · Thoát"
		return
	# Share the imported surfaces so the texture scale and wetness match at the joins.
	$Outskirts.build(
		map._world_material(map.materials["/Game/Environment/Resource/Modular/EnvMdr_City_B/Material/EnvMdrMi_City_B_Grd_A"]),
		map._world_material(map.materials["/Game/Environment/Resource/Modular/EnvMdr_City_A/Material/EnvMdrMi_City_A_GrdWall_A_City"])
	)
	_build_street_edge()
	_build_street_lamps(map)
	districts.build()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var start: Vector3 = map.component_transform(int(map.data.spawn)).origin
	var floor_hit := _find_floor(start)
	if floor_hit.is_empty():
		loading_label.text = "Không tìm thấy sàn tại điểm xuất phát.\nEsc · Thoát"
		return
	spawn_position = floor_hit.position + Vector3.UP * 0.1
	districts.main_spawn = spawn_position
	forest_gate = spawn_position + Vector3(0, 0, -3.5)
	var sign := Label3D.new()
	sign.text = "E · Rừng Bạc"
	sign.position = forest_gate + Vector3.UP * 2.0
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	map.add_child(sign)
	_safe_position = spawn_position
	if GameMenu.pending_save.has("area") and not GameMenu.pending_save.get("rewound", false):
		temple_return_position = Vector3.INF
	if temple_return_position.is_finite():
		var return_hit := _find_floor(temple_return_position)
		if not return_hit.is_empty():
			_safe_position = return_hit.position + Vector3.UP * 0.1
		temple_return_position = Vector3.INF
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.camera = camera
	player.max_step_height = 0.35
	player.floor_snap_length = player.max_step_height
	# Keep physics queries available while loading disables player scripts and input.
	player.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	player.position = _safe_position
	_footprints.append(_safe_position)
	var health: Control = player.get_node("HealthHUD/Health")
	health.anchor_top = 1.0
	health.anchor_bottom = 1.0
	health.offset_top = -90.0
	health.offset_bottom = -38.0
	_register_foreground(map)
	_register_foreground($Outskirts)
	_build_homes()
	_populate_streets()
	_populate_rooms()
	for worker: Resident in schedules:
		if worker.get_parent() != map:
			continue
		for host: Resident in schedules:
			if host.get_parent() != map and host.title == worker.title and schedules[host].x == schedules[worker].y:
				rain_shelters[worker] = host
	add_child(player)
	GameMenu.pending_save = {}
	player.get_global_transform_interpolated()
	_floor_height = player.position.y
	_setup_sky()
	_setup_puddles()
	street_wind.city_map = map
	add_child(street_wind)
	add_child(street_audio)
	player.footstep.connect(_wet_step)
	_snap_camera()
	# Fade in a second layer so density changes never restart active drops.
	downpour = rain.duplicate() as CPUParticles2D
	downpour.amount = 1250
	downpour.rotation = 0.19
	downpour.speed_scale = 1.18
	add_child(downpour)
	_update_weather(0.0)
	_update_time()
	map.show()
	# Prepare the current lighting before the first playable frame.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_changing_scene = true
	await _warm_street([Vector3(-79, -2.85, 24), Vector3(18, 2.25, 8.5), Vector3(12, 3.67, 93)])
	_changing_scene = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	if saved_district in districts.SPECS:
		await _switch_district(saved_district)
		if districts.current == saved_district:
			districts.return_position = districts.SPECS[saved_district].gate + Vector3.UP * 0.1
	loading.hide()
	hud.show()
	print("CITY_READY models=", map.data.models.size(), " spawn=", player.position)


func _build_street_lamps(world: Node3D) -> void:
	if not world.lamps.is_empty():
		street_lamps.append_array(world.lamps)
		return
	for entry: Dictionary in world.data.models:
		if not str(entry.model).ends_with("/EnvObjMD_Lamppost_A_Lamp.gltf"):
			continue
		var light := OmniLight3D.new()
		light.position = world.component_transform(int(entry.node)) * Vector3(0, -0.8, 0)
		light.light_color = Color("ffba69")
		light.omni_range = 6.5
		light.omni_attenuation = 1.3
		light.distance_fade_enabled = true
		light.distance_fade_begin = 43
		light.distance_fade_length = 7
		world.add_child(light)
		street_lamps.append(light)


func _setup_sky() -> void:
	var noise := NoiseTexture2D.new()
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	cloud_material.shader = preload("res://scripts/weather/clouds.gdshader")
	cloud_material.set_shader_parameter("clouds", noise)
	var sky: Environment = $WorldEnvironment.environment
	sky.sky = Sky.new()
	sky.sky.sky_material = cloud_material
	sky.sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.background_mode = Environment.BG_SKY


func _update_weather(delta: float) -> void:
	if WorldClock.paused and weather >= 0:
		return
	weather_seconds -= delta
	if weather_seconds <= 0.0:
		weather = next_weather
		var choices := Weather.values()
		choices.erase(weather)
		next_weather = choices.pick_random()
		weather_seconds = randf_range(45.0, 90.0)
		displayed_minute = -1

	var rain_target := float(RAIN_LEVELS[weather])
	var fog_target := 1.0 if weather == Weather.FOG else 0.0
	# Let the storm front arrive eight seconds before the first drops.
	var cover_target := maxf(rain_target, fog_target * 0.55)
	if next_weather == Weather.STORM:
		cover_target = maxf(cover_target, 1.0 - weather_seconds / 8.0)
	if cloud_cover != cover_target:
		cloud_cover = move_toward(cloud_cover, cover_target, delta / 8.0)
		cloud_material.set_shader_parameter("cover", cloud_cover)
	if rain_strength == rain_target and fog_strength == fog_target:
		return
	rain_strength = move_toward(rain_strength, rain_target, delta / 4.0)
	fog_strength = move_toward(fog_strength, fog_target, delta / 6.0)
	puddles.set_shader_parameter("rain", rain_strength)
	rain.emitting = rain_strength > 0.0
	rain.modulate.a = minf(1.0, rain_strength * 1.6)
	rain.speed_scale = lerpf(0.75, 1.15, rain_strength)
	downpour.emitting = rain_strength > 0.3
	downpour.modulate.a = smoothstep(0.3, 1.0, rain_strength)
	var sky: Environment = $WorldEnvironment.environment
	# The camera sits about 34 metres from the player.
	sky.fog_depth_begin = 39.0 - 10.0 * rain_strength - 19.0 * fog_strength
	sky.fog_depth_end = 105.0 - 25.0 * rain_strength - 44.0 * fog_strength
	sky.fog_density = 0.68 + 0.25 * fog_strength


func _setup_puddles() -> void:
	puddles.shader = preload("res://scripts/weather/puddles.gdshader")
	puddles.set_shader_parameter("patches", cloud_material.get_shader_parameter("clouds"))
	var drop := SphereMesh.new()
	drop.radius = 0.022
	drop.height = 0.065
	drop.radial_segments = 4
	drop.rings = 1
	drop.material = StandardMaterial3D.new()
	drop.material.albedo_color = Color("b7d9f0")
	for i in 12:
		var burst := CPUParticles3D.new()
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = 4
		burst.mesh = drop
		burst.lifetime = 0.25
		burst.direction = Vector3.UP
		burst.spread = 48.0
		burst.initial_velocity_min = 0.8
		burst.initial_velocity_max = 1.6
		add_child(burst)
		splashes.append(burst)


func _wet_step() -> void:
	if not indoor_id:
		street_audio.footfall(player.position, wetness)


func _splash(delta: float) -> void:
	if indoor_id or rain_strength <= 0.0:
		return
	splash_timer -= delta * rain_strength
	if splash_timer > 0.0:
		return
	splash_timer = 0.025
	var hit := _find_floor(player.position + Vector3(randf_range(-7, 6), 1, randf_range(-10, 10)))
	if hit.is_empty():
		return
	var burst: CPUParticles3D = splashes.pop_front()
	burst.position = hit.position
	burst.restart()
	splashes.append(burst)


func _update_streets(delta: float) -> void:
	if WorldClock.paused:
		return
	var moisture := move_toward(wetness, rain_strength, delta / (6.0 if rain_strength > wetness else 24.0))
	if moisture != wetness:
		var was_wet := wetness > 0.0
		wetness = moisture
		puddles.set_shader_parameter("wetness", wetness)
		_apply_street_wetness(was_wet != (wetness > 0.0))

	wind_time += delta
	if indoor_id:
		return
	street_wind.drift(player.position, wind_time, rain_strength, wetness)
	# Bend from the trunk base. Spatial phase carries gusts down the street.
	var amplitude := lerpf(0.006, 0.027, rain_strength)
	for tree: Node3D in _street_map().tree_bases:
		var phase := wind_time * 2.1 - tree.position.z * 0.32 + tree.position.x * 0.12
		var sway := sin(phase) + 0.35 * sin(phase * 2.3)
		tree.basis = Basis(Vector3.RIGHT, sway * amplitude) * _street_map().tree_bases[tree]


func _apply_street_wetness(update_pass := true) -> void:
	var tint := Color.WHITE.lerp(Color("abbacb"), wetness)
	var roughness := lerpf(0.9, 0.24, wetness)
	var specular := lerpf(0.5, 0.85, wetness)
	for surface: StandardMaterial3D in _street_map().street_materials:
		if update_pass:
			surface.next_pass = puddles if wetness > 0.0 else null
		surface.albedo_color = tint
		surface.roughness = roughness
		surface.metallic_specular = specular


func _update_time() -> void:
	var minute := int(WorldClock.hour * 60)
	if minute == displayed_minute and clock_paused == WorldClock.paused:
		return
	_apply_schedules()
	displayed_minute = minute
	clock_paused = WorldClock.paused
	var elevation := sin((WorldClock.hour - 6.0) * PI / 12.0)
	var daylight := smoothstep(-0.18, 0.25, elevation)
	var noon := smoothstep(0.0, 0.5, elevation)
	var phase := "Ban ngày" if elevation > 0.25 else "Ban đêm"
	if elevation >= -0.18 and elevation <= 0.25:
		phase = "Bình minh" if WorldClock.hour < 12 else "Hoàng hôn"
	var area := str(districts.SPECS[districts.current].title) if districts.current else "New Delsta"
	$Interface/HUD/Content/Title.text = area + " · %02d:%02d · %s · %s%s" % [
		minute / 60, minute % 60, phase, WEATHER_NAMES[weather], " · Dừng giờ" if clock_paused else ""]
	var sun: DirectionalLight3D = $Sun
	var sky: Environment = $WorldEnvironment.environment
	var sunlight := Color("ffac70").lerp(Color.WHITE, noon)
	sun.light_color = Color("91b3fa").lerp(sunlight, daylight)
	sky.ambient_light_color = Color("91abe0").lerp(Color("d9e6f5"), daylight)
	sky.background_color = Color("12192e").lerp(Color("715c65").lerp(Color("718699"), noon), daylight)
	sky.fog_light_color = Color("202c50").lerp(Color("ffb887").lerp(Color("7a8792"), noon), daylight)
	cloud_material.set_shader_parameter("horizon", sky.background_color)
	indoor_environment.ambient_light_energy = lerpf(0.52, 0.8, daylight)
	for lamp in street_lamps:
		lamp.visible = daylight < 1.0
		lamp.light_energy = (1.0 - daylight) * float(lamp.get_meta("night_energy", 5.0))
	for material: ShaderMaterial in _street_map().daylight_materials:
		material.set_shader_parameter("daylight", daylight)


func _apply_schedules() -> void:
	if speaker:
		return
	for resident: Resident in schedules:
		var hours := schedules[resident]
		# Modular time also covers shifts that cross midnight.
		var active := fposmod(WorldClock.hour - hours.x, 24.0) < posmod(hours.y - hours.x, 24)
		if weather in [Weather.HEAVY_RAIN, Weather.STORM]:
			if resident in rain_shelters:
				active = false
			elif rain_shelters.values().has(resident):
				var shift := schedules[rain_shelters.find_key(resident)]
				active = active or (WorldClock.hour >= shift.x and WorldClock.hour < shift.y)
		if resident.visible != active:
			resident.stop_chat()
			_set_active(resident, active)
			resident.reset_physics_interpolation()


func _build_rooms() -> Dictionary:
	var transforms := {}
	indoor_environment = $WorldEnvironment.environment.duplicate()
	indoor_environment.background_color = Color("100e14")
	indoor_environment.fog_enabled = false
	for id: int in DOORS:
		if id in HOMES:
			continue
		# Undo the imported 0.5 scale around the sill, keeping the street entrance fixed.
		var pivot: Vector3 = DOORS[id]
		transforms[id] = Transform3D(Basis.from_scale(Vector3.ONE * ROOM_SCALE), pivot * (1.0 - ROOM_SCALE))
		var marker := Label3D.new()
		marker.text = "E"
		marker.font_size = 52
		marker.pixel_size = 0.009
		marker.modulate = Color("ffe2a2")
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.position = DOORS[id] + Vector3(-1.15, 2.35, 0)
		map.add_child(marker)
		var room := Node3D.new()
		room.name = "Room%d" % id
		rooms[id] = room
		add_child(room)
		_set_active(room, false)
		# The camera-facing wall is cut away in the source mesh.
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.2, 6, 18 * ROOM_SCALE)
		shape.shape = box
		wall.position = DOORS[id] + Vector3(-0.15, 2, 0)
		room.add_child(wall)
		wall.add_child(shape)
		var lamp := OmniLight3D.new()
		lamp.position = DOORS[id] + Vector3(2.4, 3.2, 0)
		lamp.light_color = Color(1.0, 0.76, 0.52)
		lamp.omni_range = 10
		room.add_child(lamp)
	return transforms


func _build_homes() -> void:
	# Create NPC anchors now. Furnish each interior only on its first visit.
	for id: int in HOMES:
		var spec: Dictionary = HOMES[id]
		var layout: int = spec.layout
		var door: Vector3 = DOORS[id]
		var room := HomeInterior.new()
		room.name = "RoomH%02d" % id
		rooms[id] = room
		add_child(room)
		_set_active(room, false)
		var origin: Vector3 = map.component_transform(layout).origin + door - DOORS[layout]
		origin.y = door.y
		room.setup(id, origin, door)
		if id in HomeInterior.UPPER_BEDS:
			var suite := HomeInterior.new()
			suite.name = "Suite%02d" % id
			upper_rooms[id] = suite
			add_child(suite)
			_set_active(suite, false)
			suite.setup(id, origin, door)


func _set_active(branch: Node3D, active: bool) -> void:
	branch.visible = active
	branch.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


func _street_map() -> Node3D:
	return districts.maps[districts.current] if districts.current else map


func _register_foreground(branch: Node3D) -> void:
	var occluders: Dictionary[MeshInstance3D, AABB] = {}
	for mesh: MeshInstance3D in branch.find_children("*", "MeshInstance3D", true, false):
		var model := mesh.get_parent() as Node3D
		var path := model.scene_file_path if model else ""
		var architectural := "/Building/" in path or "_Tree_" in path or "_Pillar_" in path or "_Wall_" in path or "_Aqueduct_" in path
		var box := mesh.global_transform * mesh.get_aabb()
		if "_Stairs_" in path or "_Stairs_" in mesh.name or not mesh.visible:
			continue
		if box.size.y > 4.0 and (architectural or (box.size.x < 20 and box.size.z < 20)):
			occluders[mesh] = box.grow(0.2)
	foreground[branch] = occluders


func _set_street_active(active: bool) -> void:
	_set_active(map, active and districts.current == 0)
	_set_active($Outskirts, active and districts.current == 0)
	_set_active(districts.gates, active and districts.current == 0)
	street_wind.visible = active
	if districts.current:
		_set_active(_street_map(), active)


func _switch_district(id: int) -> void:
	if _changing_scene or indoor_id or id == districts.current:
		return
	_changing_scene = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_loading_area = str(districts.SPECS[id].title) if id else "New Delsta"
	loading_label.text = "Đang tải " + _loading_area + "…"
	loading.show()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var first_visit := id > 0 and not districts.maps.has(id)
	if id and not await districts.prepare(id, self):
		loading.hide()
		player.process_mode = Node.PROCESS_MODE_INHERIT
		_changing_scene = false
		_district_notice_left = 4.0
		status.text = "Không thể tải khu phố. Bạn vẫn ở khu hiện tại."
		return
	_set_street_active(false)
	if id:
		districts.return_position = player.position
	districts.current = id
	_set_street_active(true)
	spawn_position = districts.arrival(id) + Vector3.UP * 0.1 if id else districts.main_spawn
	_safe_position = spawn_position if id else districts.return_position
	_footprints.clear()
	_footprints.append(_safe_position)
	_restore_player(_safe_position)
	GameMenu.destination = ""
	GameMenu.landmarks.clear()
	displayed_minute = -1
	_update_time()
	_apply_street_wetness()
	var approaches: Array[Vector3] = []
	if first_visit:
		approaches.append(districts.arrival(id))
		for point: Vector3 in districts.SPECS[id].link.slice(0, 2):
			approaches.append(point + districts.SPECS[id].offset)
	await _warm_street(approaches)
	loading.hide()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_changing_scene = false
	print("DISTRICT_READY id=", id, " spawn=", player.position)


func _warm_street(approaches: Array[Vector3]) -> void:
	_update_lighting()
	if DisplayServer.get_name() == "headless":
		return
	# Activate the destination's colliders and prepare the first capsule/floor query
	# while the loading panel still covers both physics and rendering startup.
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.test_move(player.global_transform, Vector3.DOWN * player.floor_snap_length)
	var gameplay_fov := camera.fov
	var gameplay_position := camera.position
	if not approaches.is_empty():
		camera.fov = 65
		for point: Vector3 in approaches:
			camera.position = _camera_position(point)
			await RenderingServer.frame_post_draw
	camera.fov = gameplay_fov
	camera.position = gameplay_position
	# Include particle startup and the restored gameplay view while input is disabled.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _nearby_door() -> int:
	var nearest := 0
	var distance := 2.6
	for id: int in DOORS:
		if districts.current:
			if districts.has_home(id):
				var approach: Vector3 = player.position - districts.door_position(id)
				if absf(approach.y) < 0.8 and approach.length() < 1.65 and approach.dot(districts.door_front(id)) > -0.15:
					return id
			continue
		if id in HOMES:
			continue
		var offset: Vector3 = player.position - DOORS[id]
		if absf(offset.z) > 1.15 or absf(offset.y) > 1.0 or offset.x > 0.4:
			continue
		if offset.length() < distance:
			nearest = id
			distance = offset.length()
	return nearest


func _switch_room(id: int) -> void:
	if id:
		street_return = player.position + Vector3.UP * 0.05
		_set_street_active(false)
		if id in HOMES:
			var layout: int = HOMES[id].layout
			rooms[id].furnish(rooms[layout], DOORS[layout])
		_set_active(rooms[id], true)
		_safe_position = DOORS[id] + Vector3(0.48, 0.08, 0)
	else:
		_set_active(upper_rooms[indoor_id] if upstairs else rooms[indoor_id], false)
		upstairs = false
		_set_street_active(true)
		_safe_position = street_return
	indoor_id = id
	rain.visible = not id
	downpour.visible = not id
	camera.environment = indoor_environment if id else null
	_footprints.clear()
	_restore_player(_safe_position)


func _populate_streets() -> void:
	_add_resident("2210_CtyYf001_Fml", Vector3(-23, 2.8, 23.5), "Mira · Người bán hoa", [
		"Hôm nay cô cũng mang hoa lên Đền Tro à?",
		"Lạ thật. Sáng nào tôi cũng thấy một bó hoa mới trước cổng, dù đền đã đóng cửa cả năm."], 0, 0, 0, Vector2i(6, 18))
	_add_resident("2200_CtyYm001_Mle", Vector3(-27, 2.8, 28), "Tân · Người đưa thư", [
		"Tôi có một lá thư gửi cho người giữ đền. Cô có gặp ông ấy thì nhắn ông ghé qua nhé."], 5, 1.5, 0, Vector2i(6, 19))
	_add_resident("6008_Cat_A", Vector3(-23.5, 2.8, 22.5), "Mèo mướp", ["Meo…", "Nó dụi đầu vào vỏ kiếm rồi lại ngáp dài."])
	_add_resident("2240_CtySm001_Mle", Vector3(-21, 2.8, 29), "Ông thợ đồng hồ", [
		"Đồng hồ nhà tôi cứ đến nửa đêm là ngừng chạy. Cả ba chiếc cùng một lúc."], 0, 0, 0, Vector2i(9, 20))
	_add_resident("2260_CtyCm001_Cld", Vector3(-19, 2.8, 26), "Sóc", [
		"Chị thấy con mèo của em đâu không? Nó thích ngủ cạnh cô bán hoa lắm!"], 3, 1.8, 0, Vector2i(8, 18))
	_add_resident("2250_CtySf001_Fml", Vector3(13, 4, 25), "Bà bán trà", [
		"Ngồi nghỉ một chút đi, con. Qua mấy bậc thang này ai cũng thở dốc."], 2, 0.65, 0, Vector2i(6, 17))
	_add_resident("2840_KenKuSoldier_Mle", Vector3(20, 4, 28), "Lính tuần thành", [
		"Cứ theo trục giữa quảng trường là tới Đền Tro.",
		"Nếu nghe tiếng chuông sau lưng, cứ đi tiếp. Đừng quay lại."], 4, 1.15, 0, Vector2i(6, 20))

	_add_resident("2840_KenKuSoldier_Mle", Vector3(-27, 2.8, 29), "Lính tuần thành", [
		"Ca đêm tôi tuần tra phố dưới. Sáng ra tôi lại lên quảng trường."], 4, 0.9, 0, Vector2i(20, 6))


func _populate_rooms() -> void:
	# X/Z measured from each room mesh origin, on the ground floor.
	_add_resident("2250_CtySf001_Fml", Vector3(5.3, 0, 1.6), "Bà Liên · Thợ dệt", [
		"Cháu đứng nép sang bên cho bà lấy chút nắng nhé. Sợi chỉ này mảnh lắm.",
		"Khăn trên bàn là của người giữ đền. Ông ấy đặt từ mùa đông năm ngoái."], 0.65, 0.5, 4847)
	_add_resident("2201_CtyYm002_Mle", Vector3(6.2, 0, 4), "Duy · Người chép sách", [
		"Tờ giấy trên bàn còn ướt mực. Cô cẩn thận tay áo.",
		"Tôi chép sổ khách trọ cũ. Đêm nào cũng có người ký tên bằng một dấu tro."], 1.3, 0.75, 4848)
	_add_resident("2210_CtyYf001_Fml", Vector3(5.2, 0, 3.4), "An · Chủ nhà trọ", [
		"Phòng cuối hành lang có cửa sổ nhìn thẳng lên đền.",
		"Khách cứ trả phòng trước bình minh. Họ bảo có người gõ vào kính."], 0.65, 0.6, 4849)
	_add_resident("2200_CtyYm001_Mle", Vector3(4.5, 0, 9.5), "Kha · Lữ khách", [
		"Tôi đã đi ba ngày để tới đây. Đêm nay chỉ mong ngủ được một giấc."], 1.4, 0.9, 4849)
	_add_resident("2240_CtySm001_Mle", Vector3(3.4, 0, 3.2), "Bác Lâm · Thợ rèn", [
		"Lưỡi kiếm này từng qua lửa đền, phải không?",
		"Nhìn đường vân sát sống kiếm này. Chỉ có tro ở đó mới để lại màu xanh ấy."], 0.55, 0.55, 4851, Vector2i(7, 20))
	_add_resident("2250_CtySf001_Fml", Vector3(4.1, 0, 6.2), "Cô Mộc · Chủ tiệm", [
		"Lá bạc hà bên trái, hoa khô bên phải. Đừng nhầm hai túi giống nhau nhé!"], 0.45, 0.65, 4850, Vector2i(6, 21))
	_add_resident("2201_CtyYm002_Mle", Vector3(11.8, 0, 7.15), "Vinh · Chủ quán", [
		"Cô tìm người giữ đền à? Hỏi người ngồi bên bàn gần cửa ấy."], 0.55, 0.8, 4846)
	_add_resident("2210_CtyYf001_Fml", Vector3(6.1, 0, 6.5), "Mai · Phục vụ", [
		"Nhường đường một chút nhé, súp còn nóng đấy!"], 2.6, 1.2, 4846, Vector2i(12, 2))
	_add_resident("2210_CtyYf001_Fml", Vector3(3.2, 0, 5.3), "Mira · Người bán hoa", [
		"Tôi mang hoa còn lại đến nhà trọ. Mùi oải hương giúp khách dễ ngủ."], 0, 0, 4849, Vector2i(18, 6))
	_add_resident("2200_CtyYm001_Mle", Vector3(7.8, 0, 4.0), "Tân · Người đưa thư", [
		"Tôi vẫn chưa tìm được ai nhận lá thư gửi lên đền."], 0, 0, 4846, Vector2i(19, 1))
	_add_resident("2200_CtyYm001_Mle", Vector3(4.1, 0, 2.3), "Tân · Người đưa thư", [
		"Tôi về nhà nghỉ một chút. Sáu giờ sáng lại phải đi phát thư rồi."], 0, 0, 4848, Vector2i(1, 6))
	_add_resident("2260_CtyCm001_Cld", Vector3(2.6, 0, 3.5), "Sóc", [
		"Bà Liên bảo em cuộn chỉ cho xong rồi mới được nghe chuyện ma!"], 0.55, 0.75, 4847, Vector2i(18, 8))
	_add_resident("2240_CtySm001_Mle", Vector3(3.6, 0, 4.1), "Ông thợ đồng hồ", [
		"Duy đang tra sổ cũ giúp tôi. Có lẽ chiếc đồng hồ đầu tiên bị hỏng cũng từng ở đền."], 0, 0, 4848, Vector2i(20, 9))
	# Chair on the right of the table by the entrance.
	var seat: Vector3 = map.component_transform(4504).origin
	_spawn_resident(rooms[4846], seat, "2200_CtyYm001_Mle", "Hải · Khách quen", [
		"Tôi từng uống cùng ông giữ đền ngay bàn này.",
		"Hôm qua có người trả hết nợ cho ông ấy. Một đứa bé mang theo cả túi tiền cổ."], 0, 0, Vector2i.ZERO, true)


func _add_resident(folder: String, point: Vector3, title: String, lines: PackedStringArray,
		radius := 0.0, speed := 0.0, room_id := 0, hours := Vector2i.ZERO) -> void:
	if room_id:
		var layout: int = HOMES[room_id].layout if room_id in HOMES else room_id
		var location: Vector3 = map.component_transform(layout).origin + point + DOORS[room_id] - DOORS[layout]
		location.y = DOORS[room_id].y
		_spawn_resident(rooms[room_id], location, folder, title, lines, radius, speed, hours)
		return
	var hit := _find_floor(point)
	if hit.is_empty():
		push_warning("Không tìm thấy mặt đường cho " + title)
		return
	_spawn_resident(map, hit.position, folder, title, lines, radius, speed, hours)


func _spawn_resident(parent: Node3D, location: Vector3, folder: String, title: String,
		lines: PackedStringArray, radius: float, speed: float, hours: Vector2i, seated := false) -> void:
	var resident := Resident.new()
	resident.position = location
	resident.title = title
	resident.lines = lines
	resident.setup(player, folder, radius, speed, seated)
	parent.add_child(resident)
	residents.append(resident)
	if hours != Vector2i.ZERO:
		schedules[resident] = hours


func _street_chat(delta: float) -> void:
	if speaker:
		return
	chat_delay -= delta
	if chat_delay > 0.0:
		return
	chat_delay = 3.0
	for first in residents:
		if not first.is_visible_in_tree() or first.title == "Mèo mướp" or first.position.distance_to(player.position) > 10:
			continue
		for other in residents:
			if other == first or not other.is_visible_in_tree() or other.title == "Mèo mướp":
				continue
			if first.position.distance_to(other.position) > 5 or absf(first.position.y - other.position.y) > 1:
				continue
			var eye := Vector3.UP * 1.1
			var ray := PhysicsRayQueryParameters3D.create(first.position + eye, other.position + eye, 1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			var exchange := ["Đường còn trơn đấy.", "Ừ, đi chậm thôi."] if wetness > 0.2 else ["Có nghe chuông đền không?", "Từ sáng vẫn im ắng."]
			first.chat(other.position, exchange[0], false)
			other.chat(first.position, exchange[1], true)
			chat_delay = randf_range(18, 32)
			return


func _nearby() -> Resident:
	var closest: Resident
	var distance := 2.6 if indoor_id else 2.0
	for resident in residents:
		if not resident.is_visible_in_tree():
			continue
		var gap := player.position.distance_to(resident.position)
		if gap < distance:
			closest = resident
			distance = gap
	return closest


func _end_dialogue() -> void:
	if speaker:
		speaker.talking = false
		speaker = null
		_apply_schedules()
		dialogue.get_parent().hide()


func _at_stairs() -> bool:
	if indoor_id not in upper_rooms:
		return false
	if upstairs:
		return _at_exit()
	return player.position.distance_to(rooms[indoor_id].get_node("Stairs").position) < 1.65


func _change_floor() -> void:
	var ground: Node3D = rooms[indoor_id]
	var suite: HomeInterior = upper_rooms[indoor_id]
	var layout: int = HOMES[indoor_id].layout
	suite.furnish(rooms[layout], DOORS[layout], true)
	upstairs = not upstairs
	_set_active(ground, not upstairs)
	_set_active(suite, upstairs)
	var landing: Marker3D = suite.get_node("Entrance") if upstairs else ground.get_node("Stairs")
	_safe_position = landing.position + Vector3.UP * 0.08
	_footprints.clear()
	_restore_player(_safe_position)


func _at_exit() -> bool:
	return player.position.distance_to(DOORS[indoor_id]) < 1.65


func _near_forest() -> bool:
	return not indoor_id and districts.current == 0 and player.position.distance_to(forest_gate) < 2.5


func _interact() -> void:
	if not indoor_id and not speaker:
		var gate: int = districts.nearby(player.position)
		if gate >= 0:
			_switch_district(gate)
			return
	if not speaker and _near_forest():
		_changing_scene = true
		if GameMenu.travel_to_area("Rừng Bạc", player.health) != OK:
			_changing_scene = false
			status.text = "Không thể đến Rừng Bạc"
		return
	if not speaker and _at_stairs():
		_change_floor()
		return
	if indoor_id and _at_exit() and not speaker:
		_switch_room(0)
		return
	var door := 0 if indoor_id else _nearby_door()
	if door and not speaker:
		_switch_room(door)
		return
	if speaker:
		line_index += 1
		if line_index >= speaker.lines.size():
			_end_dialogue()
			return
	else:
		speaker = _nearby()
		if not speaker:
			return
		for resident in residents:
			resident.stop_chat()
		speaker.talking = true
		line_index = 0
	dialogue.text = speaker.title + "\n" + speaker.lines[line_index]
	dialogue.get_parent().show()


func _build_street_edge() -> void:
	var walls := StaticBody3D.new()
	walls.name = "StreetEdge"
	map.add_child(walls)
	_border(walls, STREET_EDGE)
	for island in STREET_ISLANDS:
		_border(walls, island)


func _border(walls: StaticBody3D, edge: Array) -> void:
	for i in edge.size():
		var a: Vector2 = edge[i - 1]
		var b: Vector2 = edge[i]
		var center := (a + b) * 0.5
		var size := (b - a).abs()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x + 0.4, 40.0, size.y + 0.4)
		var collider := CollisionShape3D.new()
		collider.shape = box
		collider.position = Vector3(center.x, 5.0, center.y)
		walls.add_child(collider)


func _show_loading_progress(loaded: int, total: int) -> void:
	loading_label.text = "Đang tải %s… %d%%" % [_loading_area, roundi(100.0 * loaded / maxi(total, 1))]


func _find_floor(point: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point - Vector3.UP * 30.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y < cos(player.floor_max_angle if is_instance_valid(player) else PI / 4.0):
		return {}
	return hit


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or _changing_scene:
		return
	if indoor_id and player.position.y < DOORS[indoor_id].y - 0.5:
		_restore_player(DOORS[indoor_id] + Vector3(0.48, 0.08, 0))
		return
	if not indoor_id and districts.current and not districts.safe_ground(player.global_position):
		_restore_player(_safe_position)
		status.text = "Mép nước · Quay lại lối đi"
		return
	if player.global_position.y < _street_map().bounds.position.y - 4.0:
		_restore_player(_safe_position)
		return
	_street_chat(delta)
	_splash(delta)
	_previous_floor_height = _floor_height
	var point := Vector2(player.position.x, player.position.z)
	if not indoor_id and districts.current == 0 and TEMPLE_GATE.has_point(point) and point.x >= 40.0 and _can_travel():
		_travel_to_temple()
		return
	if player.is_on_floor():
		if not player.get("is_jumping"):
			# Critically damp height independently of the sprite's stair/roll offsets.
			# Preserve vertical velocity when a tread changes the target height.
			var rate := 10.0
			var error := _floor_height - player.global_position.y
			var change := (_floor_velocity + rate * error) * delta
			var decay := exp(-rate * delta)
			_floor_height = player.global_position.y + (error + change) * decay
			_floor_velocity = (_floor_velocity - rate * change) * decay
		_safe_elapsed += delta
		if _safe_elapsed >= 0.5 and not player.get("is_jumping") and not player.get("is_rolling"):
			var ground: RayCast3D = player.get_node("GroundProbe")
			if ground.is_colliding() and ground.get_collision_normal().y >= cos(player.floor_max_angle):
				_safe_position = player.global_position + Vector3.UP * 0.05
				if _footprints.is_empty() or _footprints.back().distance_to(_safe_position) >= 2.0:
					_footprints.append(_safe_position)
					if _footprints.size() > 12:
						_footprints.pop_front()
			_safe_elapsed = 0.0
	else:
		_safe_elapsed = 0.0
		_floor_velocity = 0.0


func _update_lighting() -> void:
	var shade := cloud_cover if not indoor_id else 0.0
	var daylight := smoothstep(-0.18, 0.25, sin((WorldClock.hour - 6.0) * PI / 12.0))
	$Sun.light_energy = lerpf(0.24, 1.1, daylight) * (1.0 - 0.68 * shade)
	$WorldEnvironment.environment.ambient_light_energy = indoor_environment.ambient_light_energy * (1.0 - 0.22 * shade)


func _process(delta: float) -> void:
	if not is_instance_valid(player) or _changing_scene:
		return
	_update_weather(delta)
	_update_streets(delta)
	street_audio.ambience(delta, player.position, rain_strength, indoor_id != 0)
	$Storm.update_storm(delta, rain_strength, indoor_id != 0, weather == Weather.STORM)
	_update_time()
	_update_lighting()
	var follow := player.get_global_transform_interpolated().origin
	follow.y = lerpf(_previous_floor_height, _floor_height, Engine.get_physics_interpolation_fraction())
	camera.global_position = _camera_position(follow)
	var workshop_approach := follow.x >= -24.0 and follow.x <= -18.0 and follow.z < 16.0
	var extension := not indoor_id and (districts.current > 0 or workshop_approach or follow.z < 13 or follow.z > 87 or follow.x < -55)
	if extension or viewing_extension:
		for branch: Node3D in foreground:
			# Loaded districts and interiors stay in memory while their street is hidden.
			if not branch.is_visible_in_tree():
				continue
			var occluders: Dictionary = foreground[branch]
			for mesh: MeshInstance3D in occluders:
				var visible := not extension or (occluders[mesh] as AABB).intersects_segment(camera.global_position, follow + Vector3.UP) == null
				if mesh.visible != visible:
					mesh.visible = visible
		viewing_extension = extension
	if _district_notice_left > 0.0:
		_district_notice_left = maxf(0.0, _district_notice_left - delta)
		status.text = "Không thể tải khu phố. Bạn vẫn ở khu hiện tại."
		return
	if speaker and (not _can_travel() or player.position.distance_to(speaker.position) > (3.1 if indoor_id else 2.5)):
		_end_dialogue()
	if speaker:
		status.text = "E · Tiếp tục" if line_index + 1 < speaker.lines.size() else "E · Kết thúc"
		return
	if not indoor_id:
		var gate: int = districts.nearby(player.position)
		if gate >= 0:
			status.text = "E · " + (str(districts.SPECS[gate].title) if gate else "Trở về New Delsta")
			return
	if _at_stairs():
		status.text = ROOM_NAMES[indoor_id] + (" · E · Xuống tầng" if upstairs else " · E · Lên tầng")
		return
	if indoor_id and _at_exit():
		status.text = ROOM_NAMES[indoor_id] + " · E · Ra phố"
		return
	var door := 0 if indoor_id else _nearby_door()
	if door and _can_travel():
		status.text = "E · Vào " + ROOM_NAMES[door]
		return
	if _near_forest():
		status.text = "E · Đi tới Rừng Bạc"
		if GameMenu.road_stage == GameMenu.Road.OPEN:
			status.text += "    Shift+T · Đi nhanh tới Làng Đèn"
		return
	var nearby := _nearby()
	if nearby and _can_travel():
		status.text = "E · Trò chuyện với " + nearby.title
		return
	if indoor_id:
		status.text = ROOM_NAMES[indoor_id] + (" · Tầng hai · Về cửa để xuống" if upstairs else " · Về cửa để ra phố")
		return
	var point := Vector2(follow.x, follow.z)
	if districts.current == 0 and TEMPLE_GATE.has_point(point):
		status.text = "Đi tiếp qua cổng để vào Đền Tro"
		return
	for road: Rect2 in CLOSED_ROADS:
		if road.has_point(point):
			status.text = "Lối này chưa mở"
			return
	var cooldown: Timer = player.get_node("RollCooldown")
	status.text = "Đang lăn" if player.get("is_rolling") else (
		"Lăn · hồi %.1f s" % cooldown.time_left if not cooldown.is_stopped() else "")


func _camera_position(follow: Vector3) -> Vector3:
	if indoor_id:
		var focus: Vector3 = DOORS[indoor_id].lerp(follow, 0.5)
		focus += Vector3(1.8, 0.95, 0)
		if indoor_id in HOMES:
			var centre: Vector3 = rooms[indoor_id].origin + Vector3(4.8, 1.3, 3 if HOMES[indoor_id].layout == 4847 else 5)
			focus = centre.lerp(follow + Vector3.UP, 0.18)
			return focus + Basis(Vector3.UP, CAMERA_YAW) * EXPLORATION_CAMERA.FOLLOW_OFFSET * 0.66
		return focus + Basis(Vector3.UP, CAMERA_YAW) * EXPLORATION_CAMERA.FOLLOW_OFFSET * 0.8
	if districts.current:
		return districts.camera_focus(follow) + Basis(Vector3.UP, CAMERA_YAW) * EXPLORATION_CAMERA.FOLLOW_OFFSET
	# Stop tracking before the player reaches the outermost visible paving.
	follow.x = clampf(follow.x, -83.0, 35.0)
	follow.z = clampf(follow.z, -25.0, 119.0)
	return follow + Basis(Vector3.UP, CAMERA_YAW) * EXPLORATION_CAMERA.FOLLOW_OFFSET


func _snap_camera() -> void:
	_previous_floor_height = _floor_height
	_floor_velocity = 0.0
	camera.global_position = _camera_position(Vector3(player.global_position.x, _floor_height, player.global_position.z))
	camera.reset_physics_interpolation()


func _restore_player(point: Vector3) -> void:
	_end_dialogue()
	player.call("reset_movement")
	player.global_position = point
	player._spawn_transform.origin = point
	player.reset_physics_interpolation()
	_floor_height = point.y
	_safe_elapsed = 0.0
	_snap_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit_game"):
		get_tree().quit()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(player) and not _changing_scene and not player.get("is_dead"):
		if event.is_action_pressed("reset_player"):
			if indoor_id:
				_switch_room(0)
				if event is InputEventKey and event.shift_pressed:
					return
			_safe_position = spawn_position
			if event is InputEventKey and event.shift_pressed:
				# Skip recent points in the same tight corner, even after standing still.
				while not _footprints.is_empty():
					var point: Vector3 = _footprints.pop_back()
					if point.distance_to(player.global_position) >= 3.0:
						_safe_position = point
						break
			else:
				_footprints.clear()
			_restore_player(_safe_position)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("lantern_travel") and GameMenu.road_stage == GameMenu.Road.OPEN:
			if not speaker and _near_forest() and _can_travel():
				get_viewport().set_input_as_handled()
				if GameMenu.travel_to_area("Làng Đèn", player.health) != OK:
					status.text = "Không thể tới Làng Đèn"
		elif event.is_action_pressed("interact") and _can_travel():
			_interact()
			get_viewport().set_input_as_handled()


func _can_travel() -> bool:
	return not _changing_scene and player.is_on_floor() and not player.get("is_dead") \
		and not player.get("is_rolling") and not player.get_node("AttackAnimation").is_playing()


func _travel_to_temple() -> void:
	_changing_scene = true
	temple_return_position = TEMPLE_DOORSTEP
	_enter_temple.call_deferred()


func _enter_temple() -> void:
	GameMenu.remember_temple_entry(self)
	var error := GameMenu.travel_to_area("Đền Tro", GameMenu.temple_entry.health)
	if error != OK:
		GameMenu.temple_entry.clear()
		_changing_scene = false
		temple_return_position = Vector3.INF
		status.text = "Không thể đến Đền Tro"
		push_error("Không thể vào đền: " + error_string(error))
