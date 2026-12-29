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
const CYPRESS_SHADOW := preload("res://assets/materials/cypress_leaves_shadow.tres")
const CYPRESS_MID := preload("res://assets/materials/cypress_leaves_mid.tres")
const CYPRESS_SUN := preload("res://assets/materials/cypress_leaves_sun.tres")
const PLANTER_SHADOW := preload("res://assets/materials/planter_leaves_shadow.tres")
const PLANTER_MID := preload("res://assets/materials/planter_leaves_mid.tres")
const PLANTER_SUN := preload("res://assets/materials/planter_leaves_sun.tres")
const PALM_BARK := preload("res://assets/materials/palm_bark.tres")
const PALM_FROND_MID := preload("res://assets/materials/palm_frond_mid.tres")
const PALM_FROND_SUN := preload("res://assets/materials/palm_frond_sun.tres")
const COURT_PAVING := preload("res://assets/materials/court/paving.tres")
const COURT_STONE := preload("res://assets/materials/court/stone.tres")
const COURT_TRIM := preload("res://assets/materials/court/trim.tres")
const COURT_ROCK := preload("res://assets/materials/court/rock.tres")
const COURT_MOSS := preload("res://assets/materials/court/moss.tres")


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		for index in range(instance.mesh.get_surface_count()):
			var material := instance.mesh.surface_get_material(index)
			if material == null:
				continue
			match material.resource_name:
				"CourtPaving":
					instance.set_surface_override_material(index, COURT_PAVING)
				"CourtStone":
					instance.set_surface_override_material(index, COURT_STONE)
				"CourtTrim":
					instance.set_surface_override_material(index, COURT_TRIM)
				"CourtRock":
					instance.set_surface_override_material(index, COURT_ROCK)
				"CourtMoss":
					instance.set_surface_override_material(index, COURT_MOSS)
				"CarvedStone":
					instance.set_surface_override_material(index, STONE)
				"Masonry":
					instance.set_surface_override_material(index, MASONRY)
				"CityStone":
					instance.set_surface_override_material(index, COURT_STONE if get_source_file().ends_with("/cathedral.glb") else CITY_STONE)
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
				"CypressShadow":
					instance.set_surface_override_material(index, CYPRESS_SHADOW)
				"CypressMid":
					instance.set_surface_override_material(index, CYPRESS_MID)
				"CypressSun":
					instance.set_surface_override_material(index, CYPRESS_SUN)
				"PlanterShadow":
					instance.set_surface_override_material(index, PLANTER_SHADOW)
				"PlanterMid":
					instance.set_surface_override_material(index, PLANTER_MID)
				"PlanterSun":
					instance.set_surface_override_material(index, PLANTER_SUN)
				"PalmBark":
					instance.set_surface_override_material(index, PALM_BARK)
				"PalmFrondMid":
					instance.set_surface_override_material(index, PALM_FROND_MID)
				"PalmFrondSun":
					instance.set_surface_override_material(index, PALM_FROND_SUN)
		# The natural landscape replaces the old separate rock pedestals.
		if scene.name == &"cathedral_court" and instance.name in [&"CourtRock", &"CourtMoss"]:
			instance.hide()
	return scene
