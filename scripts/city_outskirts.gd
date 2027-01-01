extends Node3D
## Street planting beds and distant scenery. Coordinates are in world metres.

const RAIL := preload("res://assets/octopath/Environment/Resource/Modular/EnvMdr_City_B/StaticMesh/EnvMdrMD_City_B_Casino_Fence_A.gltf")
const LAMP_PATH := "res://assets/octopath/Environment/Resource/Object/EnvObj_Lamppost/StaticMesh/EnvObjMD_Lamppost_A_"
const LAMP_BASE := preload(LAMP_PATH + "Base.gltf")
const LAMP_POLE := preload(LAMP_PATH + "Pole.gltf")
const LAMP_LANTERN := preload(LAMP_PATH + "Lamp.gltf")
const STONE_PATH := "res://assets/octopath/Environment/Resource/Modular/EnvMdr_City_A/Texture/EnvMdrTX_City_A_"
const WALL := preload(STONE_PATH + "Wall_A_cl.png")
const GRASS := preload("res://assets/octopath/Environment/Resource/Landscape/EnvLsc_City/Texture/EnvLndTX_Cty_Grd_Grass_cl.png")
const GARDEN_PATH := "res://assets/octopath/Environment/Resource/Modular/EnvMdr_Garden_A/StaticMesh/EnvMdrMD_Garden_A_"
const SHRUB := preload(GARDEN_PATH + "Bush_B.gltf")
const ROSE := preload(GARDEN_PATH + "Bush_A_Rose.gltf")
const BENCH := preload("res://assets/models/octopath_town/bench.tscn")
const PLANTER := preload("res://assets/models/octopath_town/planter.tscn")

const WORKSHOP_X_MIN := -23.0
const WORKSHOP_X_MAX := 21.0
const WORKSHOP_FLOOR_MIN := -1.97
const WORKSHOP_FLOOR_MAX := 0.14
const TREE_PATH := "res://assets/octopath/Environment/Resource/Field/"
const GROVE_TREES := [
	preload(TREE_PATH + "EnvFld_Tree_E/StaticMesh/EnvFldMD_Tree_E_MB_LOD0_Painted.gltf"),
	preload(TREE_PATH + "EnvFld_Tree_C/StaticMesh/EnvFldMD_Tree_C_MA_Painted.gltf"),
	preload(TREE_PATH + "EnvFld_Tree_I/StaticMesh/EnvFldMD_Tree_I_L_Painted.gltf"),
]

var _street: StandardMaterial3D
var _dark_stone: StandardMaterial3D
var _wall := StandardMaterial3D.new()
var _earth := StandardMaterial3D.new()


func build(street: StandardMaterial3D, dark_stone: StandardMaterial3D) -> void:
	setup_materials(street, dark_stone)
	_fill_tree_beds()
	# A continuous lower district and stone plinths beneath the elevated streets.
	_terrace(-104, 190, -83, 175, -5.2, true)
	_terrace(-80, -29, -24, 15, -4.15)
	_terrace(-74, -12, 62, 90, -3.15)
	_terrace(8, 24, -20, 9, -0.15)
	_terrace(29, 74, 5, 48, 3.46)
	_terrace(-10, 33, 82, 120, 3.3)

	_districts()
	_garden_terraces()
	_plant_outskirts()
	for x in range(-70, -19, 2):
		_place_rail(Vector3(x, -3.15, 73), 0.0)
		if (x + 70) % 10 == 0:
			_place_lamp(Vector3(x, -3.15, 73.5), -90.0)


func setup_materials(street: StandardMaterial3D, dark_stone: StandardMaterial3D) -> void:
	_street = street
	_dark_stone = dark_stone
	_set_stone(_wall, WALL, Color(0.63, 0.63, 0.60), 0.25)
	_set_stone(_earth, GRASS, Color(0.59, 0.66, 0.54), 0.29)


func _set_stone(material: StandardMaterial3D, texture: Texture2D, tint: Color, tiling: float) -> void:
	material.albedo_texture = texture
	material.albedo_color = tint
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * tiling


func _fill_tree_beds() -> void:
	# The trunks sit off-centre in 2 m square openings in the 3.65 m pavement.
	var beds := StaticBody3D.new()
	beds.name = "TreeBeds"
	add_child(beds)
	var soil := BoxMesh.new()
	soil.size = Vector3(2.04, 0.4, 2.04)
	var moss := preload("res://assets/materials/court/moss.tres").duplicate() as StandardMaterial3D
	moss.albedo_color = Color(0.36, 0.27, 0.22)
	soil.material = moss
	var shape := BoxShape3D.new()
	shape.size = soil.size
	for center: Vector2 in [
		Vector2(25, 16), Vector2(25, 19.5), Vector2(25, 36.5), Vector2(25, 40), Vector2(25, 43.5),
		Vector2(-6, 62.5), Vector2(-6, 66), Vector2(-6, 69.5), Vector2(-6, 73), Vector2(-6, 76.5),
		Vector2(-1, 79), Vector2(3, 79), Vector2(7, 79), Vector2(11, 79),
	]:
		var bed := MeshInstance3D.new()
		bed.mesh = soil
		bed.position = Vector3(center.x, 3.61 - soil.size.y * 0.5, center.y)
		beds.add_child(bed)
		var floor_shape := CollisionShape3D.new()
		floor_shape.shape = shape
		floor_shape.position = bed.position
		beds.add_child(floor_shape)


func _terrace(x0: float, x1: float, z0: float, z1: float, top: float, planted := false) -> void:
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(x1 - x0, top + 14.0, z1 - z0)
	box.material = _wall
	slab.mesh = box
	slab.position = Vector3(x0 + x1, top - 14.0, z0 + z1) * 0.5
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)

	var ground := PlaneMesh.new()
	ground.size = Vector2(x1 - x0, z1 - z0)
	ground.material = _earth if planted else _dark_stone
	var top_surface := MeshInstance3D.new()
	top_surface.mesh = ground
	top_surface.position.y = box.size.y * 0.5 + 0.002
	top_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.add_child(top_surface)


func _garden_terraces() -> void:
	# Low garden terraces soften the lower edge of the promenade. Keep the
	# center of the view open around the well and the two street entrances.
	_terrace(-87, -83, 11, 69, -3.65, true)
	_terrace(-91, -87, 14, 66, -4.45, true)
	for z in [16, 19, 27, 32, 46, 51, 59, 64]:
		_place(SHRUB, Vector3(-85.7, -3.65, z), 0).scale = Vector3.ONE * 1.35
	for z in [21, 30, 49, 57, 63]:
		_place(ROSE, Vector3(-89, -4.45, z), 0).scale = Vector3.ONE * 1.3
	# Break up the tall retaining wall below the upper loop with an orchard
	# at a middle elevation. Both terraces are outside the walking boundary.
	_terrace(-17, -11, 97, 125, 0.75, true)
	_terrace(-23, -17, 101, 126, -2.15, true)
	_grove(Vector3(-15, 0.75, 107), [
		Vector2(0, -7), Vector2(1.25, 3), Vector2(-0.7, 12),
	], 0.67)
	for z in [102, 106, 113, 118, 122]:
		_place(SHRUB, Vector3(-19.5, -2.15, z), 0).scale = Vector3.ONE * 1.25
	# The upper loop frames a small enclosed garden. Leave an open view between
	# the original buildings and put the taller plants at the far end.
	_terrace(-0.7, 9.7, 102, 113.75, 2.7, true)
	_terrace(0.35, 8.6, 109, 113, 3.05, true)
	_grove(Vector3(4.2, 3.05, 111), [
		Vector2(-2.5, -0.3), Vector2(2.5, 0.3),
	], 0.51)
	for x in [0.7, 2.4, 4.1, 5.8, 7.5, 9.1]:
		_place(ROSE, Vector3(x, 2.7, 104), 90)
	for x in [1.2, 7.8]:
		_place(SHRUB, Vector3(x, 2.7, 108), 90)
	_place(BENCH, Vector3(8.2, 3.67, 121.9), 180)
	# The workshop street overlooks a lower green court. Use staggered clusters
	# in the court, leaving the scenery at each end of the ramp visible.
	_grove(Vector3(-7, -5.2, -11), [
		Vector2(-8, 2), Vector2(-3, -1), Vector2(2, 2), Vector2(7, -3),
		Vector2(11, 2), Vector2(12, -5),
	], 0.89)
	for z in [-15.6, -13, -8, -5]:
		_place(SHRUB, Vector3(6.5, -5.2, z), 25)


func _plant_outskirts() -> void:
	# Lower terraces frame the promenade at either end and leave the view open at the well.
	_grove(Vector3(-90, -5.2, 10), [
		Vector2(-3, -5), Vector2(1, 0), Vector2(4, 6), Vector2(-3, 12),
	], 0.6)
	_grove(Vector3(-89, -5.2, 71), [
		Vector2(3, -5), Vector2(-2, -2), Vector2(1, 4), Vector2(-2, 10), Vector2(5, 12),
	], 0.67)
	# Taller groves sit beyond the houses and screen the empty skyline.
	_grove(Vector3(-8, -5.2, -38), [
		Vector2(-26, -1), Vector2(-19, -5), Vector2(-13, 0), Vector2(-5, -5),
		Vector2(3, -2), Vector2(9, -8), Vector2(16, -2), Vector2(24, -7),
		Vector2(31, -3), Vector2(38, 1),
	], 0.97)
	_grove(Vector3(12, -5.2, 132), [
		Vector2(-23, -2), Vector2(-17, 3), Vector2(-9, 0), Vector2(-3, 7),
		Vector2(5, 1), Vector2(13, 6), Vector2(20, 0), Vector2(27, 4),
	], 1.2)
	_grove(Vector3(58, -5.2, 80), [
		Vector2(-10, -4), Vector2(-3, 2), Vector2(3, -4), Vector2(10, 4), Vector2(17, -3),
	], 1.2)


func _grove(base: Vector3, offsets: Array[Vector2], size: float) -> void:
	for i in offsets.size():
		var point := base + Vector3(offsets[i].x, 0, offsets[i].y)
		var tree := _place(GROVE_TREES[i % GROVE_TREES.size()], point, i * 71.0)
		tree.scale = Vector3.ONE * size * (0.88 + 0.12 * (i % 3))


func _place(scene: PackedScene, point: Vector3, yaw: float) -> Node3D:
	var prop := scene.instantiate() as Node3D
	prop.position = point
	prop.rotation_degrees.y = yaw
	add_child(prop)
	return prop


func _place_rail(center: Vector3, yaw: float) -> void:
	# The source spans Z = 0.25 to 2.75. Center it on the 2 m placement grid.
	var mesh_yaw := yaw + 90.0
	var offset := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(mesh_yaw)) * 1.2
	var rail := _place(RAIL, center - offset, mesh_yaw)
	rail.scale = Vector3(1.0, 0.5, 0.8)


func _place_lamp(base: Vector3, yaw: float) -> void:
	# Match the three lamppost transforms in the imported city.
	var lantern_offset := Vector3(0, 3.8, 0.85).rotated(Vector3.UP, deg_to_rad(yaw))
	_place(LAMP_BASE, base, yaw - 90.0)
	_place(LAMP_POLE, base, yaw + 90.0)
	_place(LAMP_LANTERN, base + lantern_offset, yaw - 90.0)


func _districts() -> void:
	# Residential promenade and its two approaches.
	_pave(_dark_stone, -83, -72, 11, 69, -2.85)
	_pave(_dark_stone, -72, -62, 22, 26, -2.85)
	_pave(_dark_stone, -72, -55, 56, 60, -2.85)
	_place(preload("res://assets/models/octopath_town/well.tscn"), Vector3(-81.6, -2.85, 40), 0)
	_workshop_street()
	# Two paths around the existing pair of buildings in the upper court.
	_pave(_street, 10, 20, 96, 114, 3.67)
	_pave(_street, -11, -1, 96, 114, 3.67)
	_pave(_street, -11, 20, 114, 124, 3.67)
	# Flush flagstones make the edges and the approach to each district readable.
	_edge_paving(_street, -82.8, -81.9, 11.2, 68.8, -2.85)
	_edge_paving(_street, -75.8, -74.9, 12, 68, -2.85)
	_edge_paving(_street, -72, -63, 22.2, 22.75, -2.85)
	_edge_paving(_street, -72, -56, 59.25, 59.8, -2.85)
	_edge_paving(_dark_stone, 10.2, 11.1, 96.2, 114, 3.67)
	_edge_paving(_dark_stone, -2.1, -1.2, 96.2, 114, 3.67)
	_edge_paving(_dark_stone, -10.8, 19.8, 122.9, 123.75, 3.67)
	for z in range(12, 69, 2):
		_place_rail(Vector3(-83, -2.85, z), 90)
	for z in range(97, 114, 2):
		for x in [-1, 10]:
			_place_rail(Vector3(x, 3.67, z), 90)
	for z in [12, 35, 46, 67]:
		_place_lamp(Vector3(-81.8, -2.85, z), -90)
	for z in [97, 104, 112]:
		for x in [-2, 10.6]:
			_place_lamp(Vector3(x, 3.67, z + 1.5), 0)


func _workshop_street() -> void:
	# Follow the existing road grades. The rectangular approaches meet the
	# slope at opposite ends and retain the width of the original route.
	_pave(_dark_stone, -23, -19, -18, 13.2, -1.87)
	_pave(_dark_stone, WORKSHOP_X_MIN, WORKSHOP_X_MAX, -30, -18,
		WORKSHOP_FLOOR_MIN, WORKSHOP_FLOOR_MAX)
	_pave(_dark_stone, 15, 21, -18, 2.1, 0.0)

	# A continuous stone sidewalk connects the four thresholds. The wider
	# surface below the steps marks the landing, with the middle kept clear.
	_edge_paving(_street, -22.7, 20.7, -29.8, -23.1, _workshop_height(-22.7), _workshop_height(20.7))
	_edge_paving(_street, -19, 15, -19.2, -18.25, _workshop_height(-19), _workshop_height(15))
	_edge_paving(_street, -22.8, -22.2, -18, 12.5, -1.87)
	_edge_paving(_street, 20.15, 20.8, -18, -5.4, 0.0)
	_edge_paving(_street, 15.2, 20.8, -5.4, 1.85, 0.0)
	for x in range(-18, 15, 2):
		_place_rail(Vector3(x, _workshop_height(x), -18), 0)
	for x in [-13, -2, 9]:
		_place_lamp(Vector3(x, _workshop_height(x), -19), 0)
	for x in [-12.2, -1.1, 9.9]:
		_place(PLANTER, Vector3(x, _workshop_height(x), -25.7), 0)
	_place_lamp(Vector3(20.45, 0, -3.5), 0)
	_place(BENCH, Vector3(20.4, 0, -4.65), 90)
	_place(PLANTER, Vector3(15.65, 0, -3.1), 90)


func _workshop_height(x: float) -> float:
	return lerpf(WORKSHOP_FLOOR_MIN, WORKSHOP_FLOOR_MAX,
		inverse_lerp(WORKSHOP_X_MIN, WORKSHOP_X_MAX, x))


func _pave(material: StandardMaterial3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1 := INF) -> StaticBody3D:
	if is_inf(y1):
		y1 = y0
	var body := StaticBody3D.new()
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(Vector2(x1 - x0, y1 - y0).length(), 1, z1 - z0)
	box.material = _wall
	var surface := PlaneMesh.new()
	surface.size = Vector2(box.size.x, box.size.z)
	surface.material = material
	var paving := MeshInstance3D.new()
	paving.mesh = surface
	paving.position.y = box.size.y * 0.5 + 0.002
	slab.add_child(paving)
	slab.mesh = box
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	collider.shape = shape
	body.position = Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	body.rotation.z = atan2(y1 - y0, x1 - x0)
	slab.position.y = -0.5
	collider.position = slab.position
	body.add_child(slab)
	body.add_child(collider)
	add_child(body)
	return body


func pave_link(start: Vector3, finish: Vector3, width: float) -> void:
	var delta := finish - start
	var length := Vector2(delta.x, delta.z).length()
	var yaw := -atan2(delta.z, delta.x)
	var turn := Basis(Vector3.UP, yaw)
	# Visible treads sit over a continuous walking surface so capsule sweeps
	# cannot catch a riser when approaching from the lower landing.
	var steps := maxi(2, ceili(absf(delta.y) / 0.22) + 1)
	for index in steps:
		var height := delta.y * index / (steps - 1)
		var path := _pave(_dark_stone, length * index / steps, length * (index + 1) / steps,
			-width * 0.5, width * 0.5, height)
		path.transform = Transform3D(turn, start) * path.transform
		path.collision_layer = 0
	var ramp := _pave(_dark_stone, 0.0, length, -width * 0.5, width * 0.5, 0.0, delta.y)
	ramp.transform = Transform3D(turn, start) * ramp.transform
	ramp.hide()
	for index in range(ceili(length / 2.0)):
		var point := start.lerp(finish, (index + 0.5) / ceili(length / 2.0))
		for side in [-1, 1]:
			_place_rail(point + turn * Vector3(0, 0, side * width * 0.5), rad_to_deg(yaw))


func _edge_paving(material: StandardMaterial3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1 := INF) -> void:
	if is_inf(y1):
		y1 = y0
	var stone := PlaneMesh.new()
	stone.size = Vector2(Vector2(x1 - x0, y1 - y0).length(), z1 - z0)
	stone.material = material
	var strip := MeshInstance3D.new()
	strip.mesh = stone
	strip.position = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + 0.012, (z0 + z1) * 0.5)
	strip.rotation.z = atan2(y1 - y0, x1 - x0)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
