@tool
extends EditorScenePostImport

const TERRAIN := preload("res://assets/materials/natural_map/terrain.tres")
const ROCK := preload("res://assets/materials/natural_map/rock.tres")
const WATER := preload("res://assets/materials/natural_map/stream.tres")
const WATERFALL := preload("res://assets/materials/natural_map/waterfall.tres")
const TREE := preload("res://assets/models/city/broadleaf_tree.glb")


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
	_add_forest(scene)
	return scene


func _add_forest(scene: Node) -> void:
	var placements: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/city_forest.json"))
	var source := TREE.instantiate() as Node3D
	for child in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if "Curb" in str(mesh.name):
			continue
		var geometry: Mesh = mesh.mesh.duplicate()
		for surface in range(geometry.get_surface_count()):
			geometry.surface_set_material(surface, mesh.get_active_material(surface))
		var local := mesh.transform
		var ancestor := mesh.get_parent()
		while ancestor != source and ancestor is Node3D:
			local = ancestor.transform * local
			ancestor = ancestor.get_parent()
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = geometry
		multimesh.instance_count = placements.size()
		for i in range(placements.size()):
			var p: Array = placements[i]
			var basis := Basis(Vector3.UP, float(p[4])).scaled(Vector3.ONE * float(p[3]))
			multimesh.set_instance_transform(i, Transform3D(basis, Vector3(p[0],p[1],p[2])) * local)
		var batch := MultiMeshInstance3D.new()
		batch.name = "Forest" + str(mesh.name)
		batch.multimesh = multimesh
		scene.add_child(batch)
		batch.owner = scene
	source.free()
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
