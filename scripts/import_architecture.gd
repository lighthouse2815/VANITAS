@tool
extends EditorScenePostImport

const STONE := preload("res://assets/materials/limestone.tres")
const MASONRY := preload("res://assets/materials/stone.tres")
const CITY_STONE := preload("res://assets/materials/city_stone.tres")
const WINDOWS := preload("res://assets/materials/city_windows.tres")
const LANTERN := preload("res://assets/materials/city_lantern.tres")
const CITY_ROOF := preload("res://assets/materials/city_roof.tres")
const CITY_PLASTER := preload("res://assets/materials/city_plaster.tres")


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
				"CityStone":
					instance.set_surface_override_material(index, CITY_STONE)
				"WindowGlow":
					instance.set_surface_override_material(index, LANTERN if scene.name == &"street_lamp" else WINDOWS)
				"BlueSlate":
					instance.set_surface_override_material(index, CITY_ROOF)
				"WarmPlaster":
					instance.set_surface_override_material(index, CITY_PLASTER)
	return scene
