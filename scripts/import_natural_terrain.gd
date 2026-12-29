@tool
extends EditorScenePostImport

const TERRAIN := preload("res://assets/materials/natural_map/terrain.tres")
const ROCK := preload("res://assets/materials/natural_map/rock.tres")
const WATER := preload("res://assets/materials/natural_map/stream.tres")
const WATERFALL := preload("res://assets/materials/natural_map/waterfall.tres")


func _post_import(scene: Node) -> Object:
	for child in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.name == &"LandscapeCollision":
			mesh.hide()
			mesh.create_trimesh_collision()
		elif str(mesh.name).begins_with("LandscapeWaterfall"):
			mesh.material_override = WATERFALL
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif str(mesh.name).begins_with("LandscapeWater"):
			mesh.material_override = WATER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif str(mesh.name).begins_with("LandscapeOutcrop"):
			mesh.material_override = ROCK
			mesh.create_trimesh_collision()
		else:
			mesh.material_override = TERRAIN
	_add_tree_colliders(scene)
	return scene


func _add_tree_colliders(scene: Node) -> void:
	var placements: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/city_forest.json"))
	var trunks := StaticBody3D.new()
	trunks.name = "ForestTrunks"
	scene.add_child(trunks)
	trunks.owner = scene
	for p in placements:
		var shape := CylinderShape3D.new()
		shape.radius = .32 * float(p[3])
		shape.height = 2.0 * float(p[3])
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(p[0],float(p[1])+shape.height*.5,p[2])
		trunks.add_child(collider)
		collider.owner = scene
