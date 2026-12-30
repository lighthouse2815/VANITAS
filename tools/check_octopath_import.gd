extends SceneTree
## Resource import check; run after godot --headless --editor --path . --import.

var checked: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("check_library")


func check_library() -> void:
	check_directory("res://assets/octopath")
	var report := {"checked": checked, "failures": failures}
	var file := FileAccess.open("res://assets/octopath/import-check.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t") + "\n")
	print("Octopath import: ", checked, " resources; ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)


func check_directory(path: String) -> void:
	for directory in DirAccess.get_directories_at(path):
		check_directory(path.path_join(directory))
	for filename in DirAccess.get_files_at(path):
		if filename.get_extension().to_lower() not in ["png", "hdr", "gltf", "tscn", "tres", "wav", "ogg", "ogv", "ttf", "otf", "jpg", "jpeg"]:
			continue
		var resource_path := path.path_join(filename)
		var resource := ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		checked += 1
		if resource == null:
			failures.append(resource_path)
		elif resource is PackedScene:
			var instance: Node = resource.instantiate()
			if instance == null:
				failures.append(resource_path)
			else:
				instance.free()
