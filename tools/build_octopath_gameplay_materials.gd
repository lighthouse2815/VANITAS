extends "res://tools/build_octopath_materials.gd"
## Retain the existing market GLB geometry/transforms and add recovered normals.


func _initialize() -> void:
	call_deferred("build_market")


func build_market() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/") or DirAccess.dir_exists_absolute(args[0]):
		push_error("Provide a new proposal directory")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output.path_join("materials"))
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/octopath/material_adaptations/normals/manifest.json"))
	for filename in ["EnvObjMD_Barrel_A_Back", "EnvObjMD_Box_A", "EnvObjMD_Flower_C_Wallplanter_Red", "EnvObjMD_Flower_C_Wallplanter_Yellow"]:
		var source: String = "res://assets/models/octopath_props/" + filename + ".glb"
		var instance: Node3D = load(source).instantiate()
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() != 1 or meshes[0].mesh.get_surface_count() != 1:
			push_error("Expected one market mesh/surface")
			quit(1)
			return
		var mesh := meshes[0] as MeshInstance3D
		var original := mesh.mesh.surface_get_material(0) as StandardMaterial3D
		var upgraded: StandardMaterial3D
		for entry: Dictionary in manifest.models:
			if str(entry.source).get_file() != filename + ".gltf":
				continue
			for binding: Dictionary in entry.bindings:
				var recovered := load("res://assets/octopath/material_adaptations/normals/materials/" + str(binding.material) + ".tres") as StandardMaterial3D
				if recovered == null or not recovered.normal_enabled or not str(binding.material).begins_with(original.resource_name + "_"):
					continue
				upgraded = original.duplicate() as StandardMaterial3D
				upgraded.normal_enabled = true
				upgraded.normal_texture = recovered.normal_texture
				upgraded.normal_scale = recovered.normal_scale
		if upgraded == null:
			push_error("No matching source normal for " + filename)
			quit(1)
			return
		var path := output.path_join("materials/" + filename + ".tres")
		if ResourceSaver.save(upgraded, path) != OK:
			quit(1)
			return
		material_paths[filename] = path
		material_kinds[filename] = "normal"
		var relative := str(instance.get_path_to(mesh))
		var bindings: Array[Dictionary] = [{"path": "Model/" + relative, "name": str(mesh.name), "index": mesh.get_index(), "surface": 0, "expected_surfaces": 1, "material": filename}]
		write_wrapper(output.path_join(filename + ".tscn"), source, bindings)
		instance.free()
		var reloaded: Node3D = load(output.path_join(filename + ".tscn")).instantiate()
		var adapted := reloaded.get_node("Model/" + relative) as MeshInstance3D
		var material := adapted.get_active_material(0) as StandardMaterial3D
		if material == null or not material.normal_enabled or material.albedo_texture != original.albedo_texture:
			push_error("Market material failed reload validation")
			quit(1)
			return
		reloaded.free()
	print("Market wrappers built/reloaded: 4; original GLB and albedo retained")
	quit()
