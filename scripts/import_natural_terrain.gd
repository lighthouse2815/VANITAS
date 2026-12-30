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
	return scene
