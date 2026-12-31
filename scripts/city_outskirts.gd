extends Node3D
## Street planting beds and distant scenery. Coordinates are in world metres.

const HOUSE := preload("res://assets/models/city/terraced/canal_townhouse.glb")
const TREE := preload("res://assets/models/city/cypress.glb")
const RAIL := preload("res://assets/models/city/terraced/terrace_rail.glb")
const LAMP := preload("res://assets/models/city/terraced/ornate_lamp.glb")
const PAVING := preload("res://assets/octopath/Environment/Resource/Modular/EnvMdr_City_A/Texture/EnvMdrTX_City_A_Grd_A_Dark_cl.png")

var _stone := StandardMaterial3D.new()


func _ready() -> void:
	_stone.albedo_texture = PAVING
	_stone.albedo_color = Color(0.54, 0.56, 0.58)
	_stone.roughness = 1.0
	_stone.uv1_triplanar = true
	_stone.uv1_world_triplanar = true
	_stone.uv1_scale = Vector3.ONE * 0.25
	_fill_tree_beds()
	# A continuous lower district and stone plinths beneath the elevated streets.
	_terrace(-104, 190, -83, 175, -5.2)
	_terrace(-80, -29, -24, 15, -4.15)
	_terrace(-74, -12, 62, 90, -3.15)
	_terrace(8, 24, -20, 9, -0.15)
	_terrace(29, 74, 5, 48, 3.46)
	_terrace(-10, 33, 82, 120, 3.3)

	for x in range(-70, -19, 2):
		_place(RAIL, Vector3(x, -3.15, 73), 0.0)
		if (x + 70) % 10 == 0:
			_place(LAMP, Vector3(x, -3.15, 73.5), -90.0)
	_row(Vector3(-69, -4.15, -15), 5)
	_row(Vector3(-25, -5.2, -15), 4)
	_row(Vector3(12, -0.15, -15), 2)
	_row(Vector3(-69, -3.15, 80), 7)
	_row(Vector3(-6, 3.3, 109), 5)
	for i in 5:
		_place(HOUSE, Vector3(65, 3.46, 9 + i * 8), -90.0, 1.3)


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


func _row(start: Vector3, count: int) -> void:
	var facing := 0.0 if start.z < 0 else 180.0
	for i in count:
		var point := start + Vector3.RIGHT * i * 8.0
		_place(HOUSE, point, facing, 1.0 + (i % 3) * 0.08)
		_place(TREE, point + Vector3(3.6, 0, 3 if start.z < 0 else -3), 0.0, 1.3)


func _terrace(x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(x1 - x0, top + 14.0, z1 - z0)
	box.material = _stone
	slab.mesh = box
	slab.position = Vector3(x0 + x1, top - 14.0, z0 + z1) * 0.5
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)


func _place(scene: PackedScene, point: Vector3, yaw: float, factor := 1.0) -> void:
	var prop := scene.instantiate() as Node3D
	prop.position = point
	prop.rotation_degrees.y = yaw
	prop.scale = Vector3.ONE * factor
	add_child(prop)
