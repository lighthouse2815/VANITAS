extends SceneTree
## Resource import check; run after godot --headless --editor --path . --import.

var checked: int = 0
var failures: Array[String] = []
var visual_only: bool = false
var resource_directory: String = "res://assets/octopath"
var report_path: String = ""


func _initialize() -> void:
	visual_only = OS.get_cmdline_user_args().has("--visual-only")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--directory="):
			resource_directory = argument.trim_prefix("--directory=")
		if argument.begins_with("--report="):
			report_path = argument.trim_prefix("--report=")
	call_deferred("check_library")


func check_library() -> void:
	if not resource_directory.begins_with("res://assets/octopath") or not DirAccess.dir_exists_absolute(resource_directory):
		push_error("Invalid Octopath resource directory: " + resource_directory)
		quit(1)
		return
	check_directory(resource_directory)
	if checked == 0:
		failures.append(resource_directory + ": no resources found")
	var report := {"checked": checked, "failures": failures, "visual_only": visual_only, "directory": resource_directory}
	var report_name := "visual-import-check.json" if visual_only else "import-check.json"
	if resource_directory != "res://assets/octopath":
		report_name = "model-recovery-import-check.json"
	if report_path.is_empty():
		report_path = "res://assets/octopath/" + report_name
	if not report_path.simplify_path().begins_with("res://assets/octopath/"):
		push_error("Report must remain under assets/octopath")
		quit(1)
		return
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write import report: " + report_path)
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t") + "\n")
	print("Octopath import: ", checked, " resources; ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)


func check_directory(path: String) -> void:
	for directory in DirAccess.get_directories_at(path):
		if visual_only and path == "res://assets/octopath" and directory in ["audio", "movies"]:
			continue
		check_directory(path.path_join(directory))
	for filename in DirAccess.get_files_at(path):
		if filename.get_extension().to_lower() not in ["png", "hdr", "gltf", "tscn", "tres", "res", "gdshader", "wav", "ogg", "ogv", "ttf", "otf", "jpg", "jpeg"]:
			continue
		var resource_path := path.path_join(filename)
		var resource := ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		checked += 1
		if resource == null:
			failures.append(resource_path)
		elif resource is AudioStream:
			if resource.get_length() <= 0.0:
				failures.append(resource_path + ": empty audio")
		elif resource is SpriteFrames:
			for animation in resource.get_animation_names():
				if resource.get_animation_speed(animation) <= 0.0 or resource.get_frame_count(animation) == 0:
					failures.append(resource_path + ": empty animation or invalid FPS")
				for index in range(resource.get_frame_count(animation)):
					var texture: Texture2D = resource.get_frame_texture(animation, index)
					if texture is AtlasTexture:
						var atlas := texture as AtlasTexture
						if atlas.atlas == null or not Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region):
							failures.append(resource_path + ": frame outside atlas")
		elif resource is PackedScene:
			var instance: Node = resource.instantiate()
			if instance == null:
				failures.append(resource_path)
			else:
				instance.free()
