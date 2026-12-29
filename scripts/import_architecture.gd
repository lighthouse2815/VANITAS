@tool
extends EditorScenePostImport

const STONE := preload("res://assets/materials/limestone.tres")
const MASONRY := preload("res://assets/materials/stone.tres")


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		for index in range(instance.mesh.get_surface_count()):
			var material := instance.mesh.surface_get_material(index)
			if material == null:
				continue
			match material.resource_name:
				"CarvedStone":
					instance.set_surface_override_material(index, STONE)
				"Masonry":
					instance.set_surface_override_material(index, MASONRY)
	return scene
