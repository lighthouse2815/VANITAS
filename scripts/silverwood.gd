extends Node3D

const CANOPY := preload("res://assets/octopath/Environment/Resource/Field/EnvFld_Tree_E/StaticMesh/EnvFldMD_Tree_E_MB_LOD0_Painted.gltf")
var rock := preload("res://assets/materials/court/rock.tres").duplicate() as StandardMaterial3D
const LAND := "res://assets/octopath/Environment/Resource/Landscape/"
const TREE := preload("res://assets/octopath/Environment/Resource/Field/EnvFld_Tree_B/StaticMesh/EnvFldMD_Tree_A_Forest_LA.gltf")
const BRUSH := preload("res://assets/octopath/Environment/Resource/Field/EnvFld_Grass_B/StaticMesh/EnvFldMD_Grass_B_Forest_MA.gltf")
const STONE := preload("res://assets/octopath/Environment/Resource/Landscape/EnvLsc_Common/StaticMesh/EnvLscMD_Rock_F.gltf")
const BRIDGE := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Bridge/StaticMesh/EnvObjMD_Bridge_A.gltf")
const ENTRANCE := preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Outdoor_Entrance_A.gltf")
const LAMP := preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Snow_Seidoukikan_A/StaticMesh/EnvBdgMD_Snow_Seidoukikan_A_LampPost_A.gltf")
const FLOWER := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Flower/StaticMesh/EnvObjMD_Flower_A_Purple_C.gltf")
const POT := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Flower/StaticMesh/EnvObjMD_Flower_B_Pot_BigYellow.gltf")
const WAGON := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Carriagge/StaticMesh/EnvObjMD_Carriage_Wagon.gltf")
const FENCE := preload("res://assets/octopath/Environment/Resource/Modular/EnvMdr_Forest_A/StaticMesh/EnvMdrMD_Forest_A_Fence_A_Loop_A.gltf")
const POST := preload("res://assets/octopath/Environment/Resource/Modular/EnvMdr_Forest_A/StaticMesh/EnvMdrMD_Forest_A_Fence_A_Post_A.gltf")
const BARREL := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Barrel/StaticMesh/EnvObjMD_Barrel_A.gltf")
const CRATE := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Box/StaticMesh/EnvObjMD_Box_A.gltf")
const SIGN := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Bulletinboard/StaticMesh/EnvObjMD_Bulletinboard_A_brown.gltf")
const HOUSES := [
	preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Outdoor_House_A.gltf"),
	preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Outdoor_House_B.gltf"),
	preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Outdoor_House_D.gltf"),
]
const Resident := preload("res://scripts/city_resident.gd")
@onready var player: CharacterBody3D = $Player
@onready var guide := Resident.new()
const ENEMY := preload("res://scenes/enemy.tscn")
const CREATURES := "res://assets/octopath/animations/Enemy/Resource/KS/"
const SHOPS := ["Tiệm thuốc", "Nhà trọ", "Lò rèn"]
const OFFERS := ["Mua một bình thuốc · 4 vàng", "Nghỉ 6 giờ và hồi đầy máu · 3 vàng", "Xem trang bị và mài kiếm"]
const GOODS := [
	preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Flower/StaticMesh/EnvObjMD_Flower_B_Pot_Red.gltf"),
	preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Bed/StaticMesh/EnvObjMD_Bed_A.gltf"),
	preload("res://assets/octopath/Environment/Resource/Object/EnvObj_Smith/StaticMesh/EnvObjMD_Smith_Kanadoko.gltf"),
]
var frontier := preload("res://scripts/frontier.gd").new()
var doors: Array[Vector3] = []
var merchants: Array[Resident] = []
const CHEST := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_TreasureBox/StaticMesh/EnvObjMD_Treasure_A_Close.gltf")
const OPEN_CHEST := preload("res://assets/octopath/Environment/Resource/Object/EnvObj_TreasureBox/StaticMesh/EnvObjMD_Treasure_A_Open_Coin.gltf")
var chest: Node3D
const HUNT := Vector3(-19, 0, 10)
const WOLF := "0600_WlfSnw_S_A"
var hunt_lamp: Node3D
var hunt_started := false
var wolves_left := 0
var road_lamps: Array[Node3D] = []
var beacon := OmniLight3D.new()
var wetness := 0.0
var message := ""
var message_time := 0.0
var sunbeams := ShaderMaterial.new()
var stream := preload("res://assets/materials/natural_map/stream.tres").duplicate() as ShaderMaterial
var falls := preload("res://assets/materials/natural_map/waterfall.tres").duplicate() as ShaderMaterial


func _light_shafts() -> void:
	sunbeams.shader = preload("res://assets/shaders/city_light_shafts.gdshader")
	sunbeams.set_shader_parameter("shaft_mask", preload("res://assets/octopath/Environment/Resource/Sky/Texture/T_GodRay_Mask01.png"))
	for point in [Vector2(-24, 1), Vector2(-19, -3), Vector2(-12, 2), Vector2(-7, -4), Vector2(3, 0), Vector2(16, 0)]:
		var beam := MeshInstance3D.new()
		var strip := QuadMesh.new()
		strip.size = Vector2(4, 17)
		strip.material = sunbeams
		beam.mesh = strip
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation.z = -0.38
		beam.position = Vector3(point.x + 3, _height(point.x, point.y) + 7.5, point.y)
		add_child(beam)


# Keep the river crossing, village foundations and spawn on level ground.
func _height(x: float, z: float) -> float:
	if x > 55.0:
		return 0.0
	var inland := smoothstep(3.1, 8.0, absf(x))
	var ridge := 3.4 * smoothstep(10.0, 19.0, -z)
	if x > 0:
		return inland * (1.25 + ridge + smoothstep(20.0, 26.0, x) * smoothstep(0.0, 7.0, -z))
	var hill := smoothstep(-23.0, -15.0, x) * (1.35 + 0.56 * sin(z * 0.45))
	return inland * (hill + ridge + 1.6 * smoothstep(5.0, 13.0, z))


func _bend(z: float) -> float:
	return smoothstep(1.7, 6.0, absf(z - 3.0)) * (1.1 * sin(z * 0.42) - 0.45)


func _waterfall() -> void:
	var curtain := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.8, 5.2)
	quad.flip_faces = true
	quad.material = falls
	curtain.mesh = quad
	curtain.position = Vector3(_bend(-13), 2.0, -11.75)
	curtain.rotation.x = PI
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curtain)
	var spray := CPUParticles3D.new()
	var foam := SphereMesh.new()
	foam.radius = 0.085
	foam.height = 0.12
	foam.radial_segments = 5
	foam.rings = 2
	foam.material = StandardMaterial3D.new()
	foam.material.albedo_color = Color("b4e4db")
	spray.mesh = foam
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position = Vector3(curtain.position.x, -0.27, curtain.position.z + 0.2)
	spray.amount = 180
	spray.lifetime = 0.65
	spray.preprocess = 0.65
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(1.95, 0.04, 0.4)
	spray.direction = Vector3(0, 1, 0.6)
	spray.spread = 35
	spray.initial_velocity_min = 0.8
	spray.initial_velocity_max = 2.7
	add_child(spray)
	for i in 7:
		_rock(Vector3(i * 1.7 - 5, -0.4, -17), 1.9 + 0.15 * sin(i))
	for side in [-1, 1]:
		_rock(Vector3(_bend(-13) + side * 4.05, -0.65, -14.1), 1.45)
		_rock(Vector3(_bend(-13) + side * 1.8, -0.82, -12.2), 0.44)


func _terrain(side: int, ground: Material) -> void:
	# Side zero is the water ribbon. The banks share its bend and bridge alignment.
	var plane := PlaneMesh.new()
	plane.size = Vector2(44 if side else 6.6, 90)
	plane.subdivide_width = 87 if side else 1
	plane.subdivide_depth = 179
	plane.center_offset = Vector3(25 * side, 0, -5)
	var arrays := plane.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		var v := vertices[i]
		if not side:
			vertices[i] = Vector3(v.x + _bend(v.z), -0.3, v.z)
			uv[i].y = -v.z * 0.13
			continue
		var shore := absf(v.x) < 3.01
		v.x += _bend(v.z) * (1.0 - smoothstep(3.0, 8.0, absf(v.x)))
		vertices[i] = v
		if shore:
			vertices[i].x -= side * 0.22
			vertices[i].y = -0.8
			continue
		vertices[i].y = _height(v.x, v.z)
		normals[i] = Vector3(_height(v.x - 0.5, v.z) - _height(v.x + 0.5, v.z),
			1, _height(v.x, v.z - 0.5) - _height(v.x, v.z + 0.5)).normalized()
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bank := MeshInstance3D.new()
	bank.mesh = mesh
	bank.material_override = ground
	add_child(bank)
	if side:
		bank.create_trimesh_collision()
	else:
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	for marker in [$Village, $Cave, $CityExit, $DaLam]:
		marker.position.y = _height(marker.position.x, marker.position.z)
	match GameMenu.pending_save.get("area", ""):
		"Làng Đèn":
			player.position = Vector3(12, _height(12, 3) + 0.1, 3)
		"Hang Tro":
			player.position = $Mouth.position + Vector3(0, 0.1, -1)
	var saved_area: String = GameMenu.pending_save.get("area", "")
	GameMenu.pending_save = {}
	player.reset_physics_interpolation()
	player.floor_snap_length = 0.35
	_light_shafts()
	$CameraRig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 371
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://scripts/silverwood_ground.gdshader")
	ground.set_shader_parameter("grass", preload(LAND + "EnvLsc_Forest/Texture/EnvLndTX_Fst_Grd_Grass_cl.png"))
	ground.set_shader_parameter("trail", preload(LAND + "EnvLsc_Forest/Texture/EnvLndTX_Fst_Grd_HardSand_cl.png"))
	rock.albedo_texture = preload(LAND + "EnvLsc_Cave/Texture/LndTX_Cave_Wal_VarticalRock_cl.png")
	for i in 90:
		var edge := Vector3(rng.randf_range(-43, 43), 0, rng.randf_range(-37, -17))
		if i % 3 == 0:
			edge = Vector3(-32 if i % 2 else 32, 0, rng.randf_range(-17, 16))
		_place(CANOPY, edge, rng.randf_range(1.4, 2.7)).rotation.y = rng.randf_range(0, TAU)
		_rock(edge, rng.randf_range(1.4, 2.0))
	for side in [-1, 1]:
		_terrain(side, ground)
		_block(Vector3(29 * side, 3, 0), Vector3(1, 12, 34), null)
		_block(Vector3(0, 3, 16 * side), Vector3(60, 12, 1), null)
		for row in range(-32, 32):
			var z := row * 0.5 + 0.25
			if absf(z - 3) > 1.5:
				_block(Vector3(_bend(z) + 3.28 * side, 1, z), Vector3(0.25, 5, 0.55), null)
		_block(Vector3(0, 1, 3 + side * 1.6), Vector3(6.6, 5, 0.25), null)
	_block(Vector3(0, -0.3, 3), Vector3(7.1, 0.62, 3.2), null)
	_place(BRIDGE, Vector3(0, 0, 3), 0.83).rotation.y = PI / 2
	_terrain(0, stream)
	_waterfall()
	for i in 80:
		var z := rng.randf_range(-23, 17)
		if absf(z - 3) < 2.0:
			continue
		var bank := Vector3(_bend(z) + (3.32 if i % 2 else -3.32), -0.45, z)
		_rock(bank, rng.randf_range(0.16, 0.45))
		_place(BRUSH, Vector3(bank.x, 0, z), rng.randf_range(0.5, 1.0))
	for i in 130:
		var x := rng.randf_range(-31, 31)
		var z := rng.randf_range(-20, 18)
		if absf(x - _bend(z)) < 3.7 or absf(z - 3) < 2.6 or (x > 0 and z > -13 and z < 9):
			continue
		var tree := _place(TREE if i % 4 == 0 and z < -5 else CANOPY, Vector3(x, 0, z), rng.randf_range(0.52, 0.95))
		tree.rotation.y = rng.randf_range(0, TAU)
		if Vector2(x - HUNT.x, z - HUNT.z).length() < 5.0:
			tree.queue_free()
			continue
		if z > 5:
			tree.scale *= 0.3
		_block(Vector3(x, 0.8, z), Vector3(0.45, 2, 0.45), null)
	for i in 14:
		var ledge := Vector3(-27 + i * 1.55, -0.8, -12 + 1.5 * sin(i * 0.65))
		_rock(ledge, 1.1 + 0.25 * cos(i))
		_block(ledge + Vector3.UP * 2, Vector3(2, 5, 2.3), null)
	for i in 200:
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-13, 13)
		if absf(x - _bend(z)) > 3.5 and absf(z - 3) > 1.6 and (x < 0 or z > 5 or x > 21):
			_place(BRUSH, Vector3(x, 0, z), rng.randf_range(0.5, 1.3)).rotation.y = rng.randf_range(0, TAU)
	for i in 3:
		var x := 7 + i * 6
		var z := -6.0 - i % 2 * 1.6
		_block(Vector3(x, -0.62, z), Vector3(5.3, 1.24, 5.1), rock)
		_place(HOUSES[i], Vector3(x, 0, z), 0.94).rotation.y = PI / 2
		_place(ENTRANCE, Vector3(x, 0, z + 2.45), 0.94).rotation.y = PI / 2
		_block(Vector3(x, 2, z), Vector3(5, 5, 4.5), null)
		_place(LAMP, Vector3(x - 2, 0, -2), 0.8)
		_light(Vector3(x - 2, 2.4, -2), Color("ffb566"))
		_place(POT, Vector3(x + 1.2, 0, z + 2.9), 0.8).rotation.y = PI / 2
		_open_house(i, Vector3(x, _height(x, z), z + 3.55))
	_furnish_trail(rng)
	hunt_lamp = _place(LAMP, HUNT, 1.15)
	_light(HUNT + Vector3.UP * 2, Color("94dbff"))
	_spawn_enemy("Sói rừng", WOLF, Vector3(-15, 0, 3), 1.45, 45, 3.5)
	_spawn_enemy("Slime suối", "1170_SlmRvr_M_A", Vector3(-7, 0, 6), 1.15, 30, 1.8)
	if not GameMenu.skeleton_slain:
		var guard := _spawn_enemy("Lính xương", "1310_SklDng_M_A", Vector3(105, 0, 2.5), 1.95, 75, 2.4)
		guard.died.connect(_collect_flint)
	# The unlit lantern marks the village end of the bridge.
	var lantern := _place(LAMP, Vector3(4.2, 0, 1.2), 1.2)
	beacon.position = Vector3.UP * 1.9
	beacon.light_color = Color("ffbd64")
	beacon.omni_range = 7
	beacon.light_energy = 5
	beacon.visible = GameMenu.lantern_rewarded
	lantern.add_child(beacon)
	var glow := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	glow.tween_property($DaLam/Lantern, "light_energy", 1.8, 0.65)
	glow.tween_property($DaLam/Lantern, "light_energy", 0.85, 0.95)
	for x in [-5.5, -14.0, -22.5]:
		var lamp := _place(LAMP, Vector3(x, 0, 1.5), 1.1)
		var flame := OmniLight3D.new()
		flame.name = "Flame"
		flame.position.y = 1.9
		flame.light_color = Color("ffad47")
		flame.light_energy = 5.5
		flame.omni_range = 7.5
		lamp.add_child(flame)
		var hint := Label3D.new()
		hint.name = "Marker"
		hint.position.y = 2.7
		hint.text = "E · " + GameMenu.ROAD_NAMES[road_lamps.size()]
		hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hint.pixel_size = 0.007
		lamp.add_child(hint)
		road_lamps.append(lamp)
	_update_road()
	guide.position = $Village.position
	guide.setup(player, "2250_CtySf001_Fml", 1.2, 0.65)
	add_child(guide)
	# A cutaway cavern sits outside the outdoor camera range.
	var soil := rock.duplicate() as StandardMaterial3D
	soil.albedo_texture = preload(LAND + "EnvLsc_Cave/Texture/LndTX_Cave_Grd_Soil_cl.png")
	_block(Vector3(90, -1, 0), Vector3(22, 2, 20), soil)
	for side in [-1, 1]:
		# Side passages open between z = 0 and z = 5.
		_block(Vector3(90 + 10 * side, 2, -5), Vector3(2, 6, 10), rock)
		_block(Vector3(90 + 10 * side, 2, 7), Vector3(2, 6, 4), null)
		_block(Vector3(90 + 15 * side, -1, 2.5), Vector3(12, 2, 7), soil)
		_block(Vector3(90 + 15 * side, 1, -0.5), Vector3(12, 5, 1), rock)
		_block(Vector3(90 + 15 * side, 1, 5.5), Vector3(12, 5, 1), null)
		_block(Vector3(90 + 20 * side, 1, 2.5), Vector3(1, 5, 7), rock)
		for i in 7:
			_rock(Vector3(90 + (10 + i * 1.6) * side, -0.55, -1.4), 1.15)
		_crystals(Vector3(90 + 12 * side, 0, 0.8), Color("5ddfff"))
		_crystals(Vector3(90 + 18 * side, 0, 0.8), Color("c770ff"))
		_block(Vector3(90, 1, 9 * side), Vector3(22, 5, 1), rock if side < 0 else null)
		_block(Vector3(24 + side * 2, 1, -10), Vector3(2, 5, 4), rock)
		_block(Vector3(90 + side * 6, 1, -3), Vector3(2, 4, 3), rock)
		_light(Vector3(90 + side * 4, 2, 1), Color("629bff"))
	for i in 16:
		_rock(Vector3(80 + i * 1.4, -0.4, -9), rng.randf_range(1.3, 2.1))
		if i < 7:
			_rock(Vector3(90 + (10 if i % 2 else -10), -0.35, i - 8), 1.2)
		_rock(Vector3(21 + (i % 5) * 1.8, -0.4, -12 - i * 0.32), rng.randf_range(1.4, 2.3))
	for side in [-1, 1]:
		_rock(Vector3(24 + side * 2.7, -0.3, -9), 1.2)
	_rock(Vector3(24, 2.95, -10), 1.35)
	_block(Vector3(24, 3.5, -10), Vector3(6, 2, 4), rock)
	_block(Vector3(24, 1, -11), Vector3(3, 5, 1), rock)
	_light(Vector3(90, 2, -6), Color("ff945c"))
	chest = _place(OPEN_CHEST if GameMenu.chest_open else CHEST, Vector3(72, 0, 2), 1.15)
	chest.rotation.y = PI / 2
	if GameMenu.boss_slain:
		$Wraith.queue_free()
	else:
		$Wraith.died.connect(_boss_reward)
	for marker in [$CityExit, $Cave, $Mouth]:
		var label := Label3D.new()
		label.text = "E · " + str({$CityExit: "New Delsta", $Cave: "Hang Tro", $Mouth: "Ra rừng"}[marker])
		label.position.y = 2.6
		label.pixel_size = 0.009
		label.no_depth_test = true
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.add_child(label)

	add_child(frontier)
	if frontier.CENTERS.has(saved_area):
		frontier.visit(saved_area)


func _near_hunt() -> bool:
	return not GameMenu.wolf_slain and not hunt_started and player.position.distance_to(hunt_lamp.position) < 2.5


func _start_hunt() -> void:
	hunt_started = true
	wolves_left = 2
	message = "Săn Bạch Lang · Đợt 1/2 · Hạ hai sói canh đèn"
	message_time = 3.0
	for side in [-1, 1]:
		var wolf := _spawn_enemy("Sói canh đèn", WOLF, HUNT + Vector3(side * 3, 0, 1), 1.3, 50, 3.2)
		wolf.detect_range = 7.0
		wolf.died.connect(_wolf_down)


func _wolf_down() -> void:
	wolves_left -= 1
	if wolves_left == 0:
		_summon_alpha.call_deferred()


func _summon_alpha() -> void:
	var alpha := _spawn_enemy("Bạch Lang", WOLF, HUNT + Vector3(0, 0, 3), 2.1, 140, 3.4)
	alpha.boss = true
	alpha.attack_damage = 20
	alpha.detect_range = 8.0
	alpha.leash_range = 10.0
	alpha.died.connect(_finish_hunt)
	message = "Săn Bạch Lang · Đợt 2/2 · Coi chừng khi nó còn nửa máu!"
	message_time = 3.0


func _finish_hunt() -> void:
	GameMenu.wolf_slain = true
	player.gold += 25
	player.potions += 2
	message = "+25 vàng · +2 thuốc · Đã mở Nanh Sói tại lò rèn Làng Đèn"
	message_time = 4.0


func _spawn_enemy(title: String, folder: String, point: Vector3, height: float, hp: int, speed: float) -> CharacterBody3D:
	var enemy := ENEMY.instantiate() as CharacterBody3D
	var prefix := CREATURES + folder + "/EnmTX_" + folder.substr(5)
	enemy.equip_creature(load(prefix + "_Bidl_RS.tres"), load(prefix + "_Batk_RS.tres"), height)
	enemy.title = title
	enemy.max_health = hp
	enemy.chase_speed = speed
	enemy.attack_damage = roundi(hp * 0.25)
	enemy.detect_range = 5.0
	enemy.leash_range = 7.0
	enemy.patrol_radius = 1.8
	enemy.floor_snap_length = 0.35
	enemy.position = point + Vector3.UP * (_height(point.x, point.z) + 0.08)
	enemy.died.connect(func():
		player.gold += 5
		player.gain_experience(ceili(hp / 2.0))
	)
	add_child(enemy)
	return enemy


func empower_elite(enemy: CharacterBody3D) -> void:
	var trait_id := randi_range(0, 2)
	var aura := OmniLight3D.new()
	aura.position.y = 1.0
	aura.omni_range = 3.6
	aura.light_energy = 3.0
	aura.light_color = [Color("ff4856"), Color("49ebff"), Color("e79bff")][trait_id]
	enemy.add_child(aura)
	enemy.title += " · " + ["Cuồng kích", "Thần tốc", "Thiết giáp"][trait_id]
	match trait_id:
		0:
			enemy.attack_damage += 5
		1:
			enemy.chase_speed *= 1.35
		2:
			enemy.max_health = roundi(enemy.max_health * 1.45)
			enemy.health = enemy.max_health
	enemy._update_health_label()
	enemy.died.connect(func():
		GameMenu.supplies.cores += 1
		message = "Tinh anh · +1 lõi · Đổi tại bảng hội [O]"
		message_time = 2.5
	)


func _collect_flint() -> void:
	GameMenu.skeleton_slain = true
	message = "Nhặt được đá lửa · +5 vàng"
	message_time = 3.0


func _update_road() -> void:
	for i in road_lamps.size():
		road_lamps[i].get_node("Flame").visible = GameMenu.road_stage > i + 1
		road_lamps[i].get_node("Marker").visible = GameMenu.road_stage == i + 1


func _near_road_lamp() -> bool:
	var i := GameMenu.road_stage - 1
	return i >= 0 and i < road_lamps.size() and player.position.distance_to(road_lamps[i].position) < 2.3


func _light_road() -> void:
	message_time = 3.0
	if WorldClock.hour >= 6 and WorldClock.hour < 18:
		message = "Chờ trời tối · Nhấn N để chuyển tới 18 giờ."
		return
	GameMenu.road_stage += 1
	_update_road()
	message = GameMenu.road_objective()
	if GameMenu.destination == "Đèn cần thắp":
		GameMenu.destination = ""


func _talk_to_keeper() -> void:
	message_time = 5.0
	if GameMenu.road_stage == GameMenu.Road.RETURN:
		GameMenu.road_stage = GameMenu.Road.OPEN
		player.gold += 20
		message = "Dạ Lâm · Đường rừng sáng rồi. Cầm lấy 20 vàng này. Nhấn Shift+T để về New Delsta."
	elif GameMenu.lantern_rewarded:
		if GameMenu.road_stage == GameMenu.Road.LOCKED:
			GameMenu.road_stage = GameMenu.Road.BRIDGE
			_update_road()
			message = "Dạ Lâm · Sau hoàng hôn, hãy thắp ba đèn từ bên kia cầu về phía thành phố.  [M]"
		else:
			message = "Dạ Lâm · " + GameMenu.road_objective()
	elif not GameMenu.lantern_started:
		message = "Dạ Lâm · Đèn đầu cầu tắt ba đêm rồi. Cô hỏi bà lão trước nhà trọ xem sao."
	else:
		message = "Dạ Lâm · " + GameMenu.lantern_objective()


func _talk_to_elder() -> void:
	message_time = 4.0
	if GameMenu.lantern_rewarded:
		message = "Bà lão · Đèn lại sáng rồi. Ta có thể đón người đi rừng về."
	elif not GameMenu.lantern_started:
		GameMenu.lantern_started = true
		message = "Bà lão · Đèn dẫn đường đã tắt. Tìm bấc đèn và đá lửa trong Hang Tro giúp ta nhé!  [J]"
	elif GameMenu.chest_open and GameMenu.skeleton_slain and GameMenu.boss_slain:
		GameMenu.lantern_rewarded = true
		beacon.show()
		player.max_health += GameMenu.LANTERN_BONUS
		player.health += GameMenu.LANTERN_BONUS
		player.health_changed.emit(player.health, player.max_health)
		message = "Đèn soi lối về · Nhận Bùa Đèn · +15 sinh lực tối đa"
	else:
		message = GameMenu.lantern_objective()


func _crystals(point: Vector3, tint: Color) -> void:
	var gem := CylinderMesh.new()
	gem.radial_segments = 5
	gem.top_radius = 0
	gem.bottom_radius = 0.34
	gem.height = 2.1
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.65
	gem.material = material
	for side in [-1, 0, 1]:
		var shard := MeshInstance3D.new()
		shard.mesh = gem
		shard.rotation.z = side * 0.38
		shard.scale.y = 1.0 if side == 0 else 0.6
		shard.position = point + Vector3(-side * 0.45, shard.scale.y, 0)
		add_child(shard)
	_light(point + Vector3.UP * 1.4, tint)


func _boss_reward() -> void:
	GameMenu.boss_slain = true
	player.gain_experience(80)
	player.gold += 30
	message = "Đã hạ Chúa Tro · +30 vàng"
	message_time = 3.0


func _open_house(i: int, door: Vector3) -> void:
	doors.append(door)
	var sign := Label3D.new()
	sign.position = door + Vector3.UP * 2.4
	sign.text = SHOPS[i]
	sign.pixel_size = 0.008
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)
	var x := 150 + 40 * i
	var interior := preload("res://assets/octopath/Environment/Resource/Building/EnvBdg_Forest_A/StaticMesh/EnvBdgMD_Forest_A_Indoor_House_A.gltf")
	_place(interior, Vector3(x - 4, 0, 0), 1).rotation.y = PI / 2
	_block(Vector3(x, -0.25, 0), Vector3(8, 0.5, 10), null)
	for side in [-1, 1]:
		_block(Vector3(x + 4 * side, 1, 0), Vector3(0.4, 5, 10), null)
		_block(Vector3(x, 1, 5 * side), Vector3(8, 5, 0.4), null)
	_place(GOODS[i], Vector3(x + 2.3, 0, -2), 1)
	_place(CRATE, Vector3(x - 2.6, 0, -3), 1)
	_place(BARREL, Vector3(x - 2.6, 0, -1.8), 0.9)
	_block(Vector3(x + 2.4, 1, -2), Vector3(2.3, 2.2, 1.8), null)
	_block(Vector3(x - 2.6, 1, -2.5), Vector3(1.1, 2.2, 2.4), null)
	_light(Vector3(x, 3, 0), Color("ffcf90"))
	var merchant := Resident.new()
	merchant.position = Vector3(x, 0, -1)
	merchant.setup(player, ["2250_CtySf001_Fml", "2210_CtyYf001_Fml", "2240_CtySm001_Mle"][i], 1.0, 0.6)
	add_child(merchant)
	merchants.append(merchant)


func room_index() -> int:
	return roundi((player.position.x - 150) / 40) if player.position.x > 130 and player.position.x < 240 else -1


func _door_index() -> int:
	for i in doors.size():
		if player.position.distance_to(doors[i]) < 1.65:
			return i
	return -1


func _closed(i: int) -> bool:
	return i != 1 and (WorldClock.hour < 6 or WorldClock.hour >= 21)


func _trade(i: int) -> void:
	message_time = 2.0
	if _closed(i):
		message = "Đã đóng cửa · Mở từ 6 đến 21 giờ"
		return
	if i == 2:
		message_time = 0.0
		GameMenu.open_forge()
		return
	var price: int = [4, 3][i]
	if player.gold < price:
		message = "Bạn không đủ vàng."
		return
	player.gold -= price
	match i:
		0:
			player.potions += 1
			message = "Đã mua thuốc · Tổng %d bình" % player.potions
		1:
			WorldClock.hour = fposmod(WorldClock.hour + 6.0, 24.0)
			player.health = player.max_health
			player.health_changed.emit(player.health, player.max_health)
			message = "Đã hồi đầy sinh lực · %02d giờ" % int(WorldClock.hour)


func _furnish_trail(rng: RandomNumberGenerator) -> void:
	for start in [Vector3(-21, 0, 0), Vector3(-11, 0, 0), Vector3(9, 0, 5.6), Vector3(17, 0, 5.6)]:
		for i in 4:
			var point: Vector3 = start + Vector3.RIGHT * i
			_place(POST, point, 0.85)
			if i < 3:
				_place(FENCE, point, 1.0).rotation.y = PI / 2
				_block(point + Vector3(0.5, 0.52, 0), Vector3(1, 1.1, 0.2), null)
	_place(WAGON, Vector3(17, 0, -0.55), 0.63).rotation.y = 1.3
	_block(Vector3(17, 1, -0.55), Vector3(3.1, 2, 1.65), null)
	for point in [Vector3(9, 0, -3), Vector3(14.7, 0, -3.8), Vector3(21, 0, -2.8)]:
		_place(BARREL, point, 0.83)
		_place(CRATE, point + Vector3.LEFT * 0.8, 0.72).rotation.y = 0.22
		_block(point + Vector3(-0.4, 0.47, 0), Vector3(1.55, 1.0, 0.85), null)
	for x in [-25, -5, 22]:
		_place(SIGN, Vector3(x, 0, 0.6), 0.85).rotation.y = PI / 2
		_block(Vector3(x, 0.85, 0.6), Vector3(1.4, 1.8, 0.26), null)
		var label := Label3D.new()
		label.text = "← New Delsta    ·    Làng Đèn →" if x < 0 else "↑ Hang Tro"
		label.position = Vector3(x, _height(x, 0.6) + 2.15, 0.6)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.007
		add_child(label)
	for i in 36:
		var x := rng.randf_range(-27, 26)
		if absf(x) < 4:
			continue
		var z := rng.randf_range(5.5, 8.0) if i % 2 else rng.randf_range(-1.0, 0.5)
		for j in 4:
			var point := Vector3(x + rng.randf_range(-0.65, 0.65), 0, z + rng.randf_range(-0.4, 0.4))
			_place(FLOWER, point, rng.randf_range(0.7, 1.6)).rotation.y = PI / 2
	# Small caps grow in clusters along the shaded edge of the path.
	var stem := CylinderMesh.new()
	stem.top_radius = 0.035
	stem.bottom_radius = 0.055
	stem.height = 0.2
	stem.radial_segments = 6
	var cap := SphereMesh.new()
	cap.is_hemisphere = true
	cap.radius = 0.16
	cap.height = 0.135
	cap.radial_segments = 8
	cap.rings = 3
	cap.material = StandardMaterial3D.new()
	cap.material.albedo_color = Color("be4827")
	for x in [-22, -16, -9, -6]:
		for i in 5:
			var point := Vector3(x + rng.randf_range(-0.6, 0.6), 0, rng.randf_range(0, 1))
			var size := rng.randf_range(0.55, 1.4)
			for part in [stem, cap]:
				var piece := MeshInstance3D.new()
				piece.mesh = part
				piece.position = point + Vector3.UP * (_height(point.x, point.z) + size * (0.1 if part == stem else 0.2))
				piece.scale = Vector3.ONE * size
				add_child(piece)


func _rock(point: Vector3, size: float) -> void:
	var stone := _place(STONE, point, size)
	for mesh: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = rock


func _place(scene: PackedScene, point: Vector3, size: float) -> Node3D:
	var model := scene.instantiate() as Node3D
	if scene == BRUSH or scene == FLOWER or scene == POT:
		model.add_to_group("spell_plants")
	model.position = point + Vector3.UP * _height(point.x, point.z)
	model.scale = Vector3.ONE * size
	add_child(model)
	return model


func _block(point: Vector3, size: Vector3, material: Material, solid := true) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.position = point + Vector3.UP * _height(point.x, point.z)
	add_child(block)
	if material:
		var visual := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		box.material = material
		visual.mesh = box
		block.add_child(visual)
	if solid:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		block.add_child(shape)
	return block


func _light(point: Vector3, tint: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = point + Vector3.UP * _height(point.x, point.z)
	lamp.light_color = tint
	lamp.omni_range = 9
	lamp.light_energy = 6 if point.x > 60 else 1.2
	add_child(lamp)


func _process(_delta: float) -> void:
	if player.position.y < -3:
		player.reset_movement()
		player.position = Vector3(-4, 0.1, 3)
		player.reset_physics_interpolation()
	var room := room_index()
	var indoor := room >= 0 or player.position.x >= 520
	var cave := player.position.x > 60 and player.position.x < 130
	message_time -= _delta
	for i in merchants.size():
		merchants[i].visible = not _closed(i)
	var day := smoothstep(-0.15, 0.3, sin((WorldClock.hour - 6) * PI / 12))
	$Sun.light_energy = 0.0 if cave or indoor else 0.1 + day
	$WorldEnvironment.environment.ambient_light_energy = 0.52 if cave else 0.35 + day * 0.4
	var region := frontier.area()
	var focus := player.get_global_transform_interpolated().origin
	if region == frontier.depths.NAME:
		focus.x = clampf(focus.x, frontier.depths.CENTER.x - 2, frontier.depths.CENTER.x + 2)
		focus.z = clampf(focus.z, -1.5, 1.5)
	elif player.position.x >= 520:
		focus = Vector3(frontier.CENTERS[frontier.area()], 0, 0)
	elif room >= 0:
		focus = Vector3(150 + 40 * room, 0, 0)
	elif cave:
		focus.x = clampf(focus.x, 73, 107)
		focus.z = clampf(focus.z, -4, 5)
	focus.y = 0.9 + _height(focus.x, focus.z)
	$WorldEnvironment.environment.background_color = Color("10101c") if cave or indoor else Color("405c61")
	var env: Environment = $WorldEnvironment.environment
	env.fog_enabled = not cave and not indoor
	if env.fog_enabled:
		var haze := Color(0.24, 0.38, 0.39)
		var depth := 36.0
		match region:
			frontier.SANDS:
				haze = Color("d7a365")
				depth = 31.5 + 2.0 * cos(Time.get_ticks_msec() * 0.0008)
			frontier.RUINS:
				haze = Color("706b99")
				depth = 30.0 + 2.0 * day
			frontier.PEAK:
				haze = Color("b0d1e9")
				depth = 33.0
			frontier.PORT:
				haze = Color("6596ac")
				depth = 36.0 - wetness * 5.0
		env.fog_light_color = haze * (0.32 + day * 0.68)
		env.fog_depth_begin = depth
		env.fog_depth_end = depth + 29.0
	$CameraRig.position = focus
	stream.set_shader_parameter("daylight", day)
	falls.set_shader_parameter("daylight", day)
	sunbeams.set_shader_parameter("strength", 0.0 if cave or indoor else day * 1.5)
	var center: Vector2 = $CameraRig/Camera3D.unproject_position(player.get_global_transform_interpolated().origin + Vector3.UP)
	center /= get_viewport().get_visible_rect().size
	$Post/Focus.material.set_shader_parameter("sharp_focus", Vector4(center.x, center.y, 0.055, 0.11))
	var zone := "Rừng Bạc" if focus.x < -3 else ("Suối Bạc" if focus.x < 3 else "Làng Đèn")
	if cave:
		zone = "Hang Tro · Đã hạ Chúa Tro" if GameMenu.boss_slain else "Hang Tro · Chúa Tro ở phía bắc"
		if not GameMenu.chest_open and player.position.distance_to(chest.position) < 2:
			zone = "E · Mở rương bí mật"
	if _near_hunt():
		zone = "E · Săn Bạch Lang · Hai đợt · Đề nghị cấp 3"
	elif hunt_started and not GameMenu.wolf_slain and player.position.distance_to(hunt_lamp.position) < 10:
		zone = "Sói canh đèn còn lại · %d" % wolves_left if wolves_left else "Bạch Lang · Đợt cuối"
	if _near_road_lamp():
		zone = "E · Thắp đèn  ·  %02d giờ  ·  %s" % [int(WorldClock.hour), GameMenu.road_objective()]
	if guide.position.distance_to(player.position) < 2.5:
		zone = "E · Bà lão  ·  Đèn soi lối về"
	if player.position.distance_to($DaLam.position) < 2.25:
		zone = "E · Dạ Lâm  ·  Người giữ đèn"
		if GameMenu.road_stage == GameMenu.Road.OPEN:
			zone += "    Shift+T · Đi nhanh về New Delsta"
	var door := _door_index()
	if door >= 0:
		zone = "E · Vào " + SHOPS[door]
	if room >= 0:
		zone = SHOPS[room] + " · %d vàng · Đi xuống cửa để ra làng" % player.gold
		if player.position.z > 2.5:
			zone = "E · Ra làng"
		elif _closed(room):
			zone = "Đã đóng cửa · Mở từ 6 đến 21 giờ"
		elif player.position.distance_to(merchants[room].position) < 2.5:
			zone = "E · " + OFFERS[room] + " · Bạn có %d vàng" % player.gold
	if region:
		zone = frontier.depths.hint("") if region == frontier.depths.NAME else region + " · M xem bản đồ"
	var stop := frontier.nearby()
	if stop:
		zone = frontier.prompt(stop)
	$Interface/Hint.text = message if message_time > 0 else zone


func _unhandled_input(event: InputEvent) -> void:
	if player.is_dead:
		return
	if event.is_action_pressed("lantern_travel"):
		if GameMenu.road_stage != GameMenu.Road.OPEN or player.position.distance_to($DaLam.position) >= 2.25:
			return
		if player.is_on_floor() and not player.is_rolling and not player.attack_animation.is_playing():
			get_viewport().set_input_as_handled()
			if GameMenu.travel_to_area("New Delsta", player.health) != OK:
				message = "Không thể về New Delsta"
				message_time = 3.0
		return
	if event.is_action_pressed("reset_player"):
		player.reset_movement()
		player.position = Vector3(-24, 0.1, 3)
	elif event.is_action_pressed("interact") and player.is_on_floor() and not player.is_rolling:
		var stop := frontier.nearby()
		if stop:
			frontier.interact(stop)
			return
		var room := room_index()
		var door := _door_index()
		if room >= 0:
			if player.position.z > 2.5:
				player.position = doors[room] + Vector3(0, 0.15, 0.6)
			elif player.position.distance_to(merchants[room].position) < 2.5:
				_trade(room)
				return
			else:
				return
		elif door >= 0:
			player.position = Vector3(150 + 40 * door, 0.1, 3.5)
		elif _near_hunt():
			_start_hunt()
			return
		elif _near_road_lamp():
			_light_road()
			return
		elif player.position.distance_to($DaLam.position) < 2.25:
			_talk_to_keeper()
			return
		elif player.position.distance_to(guide.position) < 2.5:
			_talk_to_elder()
			return
		elif not GameMenu.chest_open and player.position.distance_to(chest.position) < 2:
			GameMenu.chest_open = true
			player.gold += 18
			player.potions += 2
			message = "Rương bí mật · Bấc đèn · +18 vàng · +2 bình thuốc"
			message_time = 3.0
			chest.queue_free()
			chest = _place(OPEN_CHEST, chest.position, 1.15)
			chest.rotation.y = PI / 2
			return
		elif player.position.distance_to($CityExit.position) < 2.6:
			if GameMenu.travel_to_area("New Delsta", player.health) != OK:
				message = "Không thể về New Delsta"
				message_time = 3.0
			return
		elif player.position.distance_to($Cave.position) < 2.6:
			player.position = $Mouth.position + Vector3(0, 0.1, -1)
		elif player.position.distance_to($Mouth.position) < 2.6:
			player.position = $Cave.position + Vector3(0, 0.1, 1)
		else:
			return
		player.reset_movement()
	else:
		return
	message_time = 0
	player.reset_physics_interpolation()
	get_viewport().set_input_as_handled()
