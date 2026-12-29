@tool
extends EditorScenePostImport

const STONE := preload("res://assets/materials/limestone.tres")
const MASONRY := preload("res://assets/materials/stone.tres")
const CITY_STONE: Material = preload("res://assets/materials/city_stone.tres")
const WINDOWS := preload("res://assets/materials/city_windows.tres")
const LANTERN := preload("res://assets/materials/city_lantern.tres")
const CITY_ROOF: Material = preload("res://assets/materials/city_roof.tres")
const CITY_PLASTER: Material = preload("res://assets/materials/city_plaster.tres")
const CITY_FOLIAGE: Material = preload("res://assets/materials/city_foliage.tres")
const CITY_WOOD: Material = preload("res://assets/materials/city_wood.tres")
const TERRACE_STONE := preload("res://assets/materials/terraced/stone.tres")
const TERRACE_TRIM := preload("res://assets/materials/terraced/trim.tres")
const TERRACE_PLASTER := preload("res://assets/materials/terraced/plaster.tres")
const TERRACE_ROOF := preload("res://assets/materials/terraced/roof.tres")
const TERRACE_TIMBER := preload("res://assets/materials/terraced/timber.tres")
const BROADLEAF_BARK := preload("res://assets/materials/broadleaf_bark.tres")
const BROADLEAF_LEAVES_SHADOW := preload("res://assets/materials/broadleaf_leaves_shadow.tres")
const BROADLEAF_LEAVES_MID := preload("res://assets/materials/broadleaf_leaves_mid.tres")
const BROADLEAF_LEAVES_SUN := preload("res://assets/materials/broadleaf_leaves_sun.tres")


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
					instance.set_surface_override_material(index, LANTERN if scene.name in [&"street_lamp", &"ornate_lamp"] else WINDOWS)
				"TerraceStone":
					instance.set_surface_override_material(index, TERRACE_STONE)
				"TerraceTrim":
					instance.set_surface_override_material(index, TERRACE_TRIM)
				"TerracePlaster":
					instance.set_surface_override_material(index, TERRACE_PLASTER)
				"TerraceRoof":
					instance.set_surface_override_material(index, TERRACE_ROOF)
				"TerraceTimber":
					instance.set_surface_override_material(index, TERRACE_TIMBER)
				"BlueSlate":
					instance.set_surface_override_material(index, CITY_ROOF)
				"WarmPlaster":
					instance.set_surface_override_material(index, CITY_PLASTER)
				"FoliageDark", "Leaves", "FoliageLight", "Cypress foliage", "Crown puff":
					instance.set_surface_override_material(index, CITY_FOLIAGE)
				"DarkTimber":
					instance.set_surface_override_material(index, CITY_WOOD)
				"BroadleafBark":
					instance.set_surface_override_material(index, BROADLEAF_BARK)
				"BroadleafLeavesShadow":
					instance.set_surface_override_material(index, BROADLEAF_LEAVES_SHADOW)
				"BroadleafLeavesMid":
					instance.set_surface_override_material(index, BROADLEAF_LEAVES_MID)
				"BroadleafLeavesSun":
					instance.set_surface_override_material(index, BROADLEAF_LEAVES_SUN)
	return scene
