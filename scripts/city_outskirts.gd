extends Node3D
## Street planting beds and distant scenery. Coordinates are in world metres.

const RAIL := preload("res://assets/octopath/Environment/Resource/Modular/EnvMdr_City_B/StaticMesh/EnvMdrMD_City_B_Casino_Fence_A.gltf")
const LAMP_PATH := "res://assets/octopath/Environment/Resource/Object/EnvObj_Lamppost/StaticMesh/EnvObjMD_Lamppost_A_"
const LAMP_BASE := preload(LAMP_PATH + "Base.gltf")
const LAMP_POLE := preload(LAMP_PATH + "Pole.gltf")
const LAMP_LANTERN := preload(LAMP_PATH + "Lamp.gltf")
const STONE_PATH := "res://assets/octopath/Environment/Resource/Modular/EnvMdr_City_A/Texture/EnvMdrTX_City_A_"
const PAVING := preload(STONE_PATH + "Grd_A_Dark_cl.png")
const FLAGSTONE := preload(STONE_PATH + "Grd_B_cl.png")
const WALL := preload(STONE_PATH + "Wall_A_cl.png")

var _street := StandardMaterial3D.new()
var _border := StandardMaterial3D.new()
var _wall := StandardMaterial3D.new()


func _ready() -> void:
	_set_stone(_street, PAVING, Color(0.69, 0.68, 0.65), 0.34)
	_set_stone(_border, FLAGSTONE, Color(0.83, 0.8, 0.74), 0.38)
	_set_stone(_wall, WALL, Color(0.63, 0.63, 0.60), 0.25)
	_fill_tree_beds()
	# A continuous lower district and stone plinths beneath the elevated streets.
	_terrace(-104, 190, -83, 175, -5.2)
	_terrace(-80, -29, -24, 15, -4.15)
	_terrace(-74, -12, 62, 90, -3.15)
	_terrace(8, 24, -20, 9, -0.15)
	_terrace(29, 74, 5, 48, 3.46)
	_terrace(-10, 33, 82, 120, 3.3)

	_districts()
	for x in range(-70, -19, 2):
		_place_rail(Vector3(x, -3.15, 73), 0.0)
		if (x + 70) % 10 == 0:
			_place_lamp(Vector3(x, -3.15, 73.5), -90.0)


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


func _terrace(x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(x1 - x0, top + 14.0, z1 - z0)
	box.material = _wall
	slab.mesh = box
	slab.position = Vector3(x0 + x1, top - 14.0, z0 + z1) * 0.5
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)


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
	_pave(-83, -72, 11, 69, -2.85)
	_pave(-72, -62, 22, 26, -2.85)
	_pave(-72, -55, 56, 60, -2.85)
	_place(preload("res://assets/models/octopath_town/well.tscn"), Vector3(-81.6, -2.85, 40), 0)
	# Workshop street rises continuously to the foot of the existing stairs.
	_pave(-23, -19, -18, 13.2, -1.87)
	_pave(-23, 21, -30, -18, -1.97, 0.14)
	_pave(15, 21, -18, 2.1, 0.0)
	# Two paths around the existing pair of buildings in the upper court.
	_pave(10, 20, 96, 114, 3.67)
	_pave(-11, -1, 96, 114, 3.67)
	_pave(-11, 20, 114, 124, 3.67)
	# Flush flagstones make the edges and the approach to each district readable.
	_edge_paving(-82.8, -81.9, 11.2, 68.8, -2.85)
	_edge_paving(-75.8, -74.9, 12, 68, -2.85)
	_edge_paving(-72, -63, 22.2, 22.75, -2.85)
	_edge_paving(-72, -56, 59.25, 59.8, -2.85)
	_edge_paving(-19, 15, -19.2, -18.25, -1.778, -0.148)
	_edge_paving(-19, 15, -23.65, -23.0, -1.778, -0.148)
	_edge_paving(-22.8, -22.2, -18, 12.5, -1.87)
	_edge_paving(20.15, 20.8, -18, 0, 0)
	_edge_paving(10.2, 11.1, 96.2, 114, 3.67)
	_edge_paving(-2.1, -1.2, 96.2, 114, 3.67)
	_edge_paving(-10.8, 19.8, 122.9, 123.75, 3.67)
	for z in range(12, 69, 2):
		_place_rail(Vector3(-83, -2.85, z), 90)
	for x in range(-18, 15, 2):
		_place_rail(Vector3(x, -1.97 + (x + 23) * 2.11 / 44, -18), 0)
	for z in range(97, 114, 2):
		for x in [-1, 10]:
			_place_rail(Vector3(x, 3.67, z), 90)
	for z in [12, 35, 46, 67]:
		_place_lamp(Vector3(-81.8, -2.85, z), -90)
	for x in [-13, -2, 9]:
		_place_lamp(Vector3(x, -1.97 + (x + 23) * 2.11 / 44, -19), 0)
	for z in [97, 104, 112]:
		for x in [-2, 10.6]:
			_place_lamp(Vector3(x, 3.67, z + 1.5), 0)


func _pave(x0: float, x1: float, z0: float, z1: float, y0: float, y1 := INF) -> void:
	if is_inf(y1):
		y1 = y0
	var body := StaticBody3D.new()
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(Vector2(x1 - x0, y1 - y0).length(), 1, z1 - z0)
	box.material = _wall
	var surface := PlaneMesh.new()
	surface.size = Vector2(box.size.x, box.size.z)
	surface.material = _street
	var paving := MeshInstance3D.new()
	paving.mesh = surface
	paving.position.y = 0.002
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


func _edge_paving(x0: float, x1: float, z0: float, z1: float, y0: float, y1 := INF) -> void:
	if is_inf(y1):
		y1 = y0
	var stone := PlaneMesh.new()
	stone.size = Vector2(Vector2(x1 - x0, y1 - y0).length(), z1 - z0)
	stone.material = _border
	var strip := MeshInstance3D.new()
	strip.mesh = stone
	strip.position = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + 0.012, (z0 + z1) * 0.5)
	strip.rotation.z = atan2(y1 - y0, x1 - x0)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
