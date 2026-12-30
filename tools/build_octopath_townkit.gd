extends SceneTree
## Fit existing imported scenes into town prefabs; keep source mesh/UV intact.


func _initialize() -> void:
	call_deferred("build")


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		quit(1)
		return
	var specs: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var output := args[0].get_base_dir().path_join("kit")
	DirAccess.make_dir_recursive_absolute(output)
	var report: Array[Dictionary] = []
	for spec: Dictionary in specs:
		var root := Node3D.new()
		root.name = str(spec.key).to_pascal_case()
		var model := (load(spec.source) as PackedScene).instantiate() as Node3D
		model.name = "Model"
		model.rotation_degrees.y += float(spec.yaw)
		root.add_child(model)
		model.owner = root
		var bounds := AABB()
		var first := true
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var transform := Transform3D.IDENTITY
			var cursor: Node = mesh
			while cursor != root:
				if cursor is Node3D:
					transform = (cursor as Node3D).transform * transform
				cursor = cursor.get_parent()
			var box: AABB = transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		if first or bounds.size.x <= 0.0:
			push_error("Empty town asset: " + str(spec.key))
			quit(1)
			return
		var factor := float(spec.width) / maxf(bounds.size.x, bounds.size.z)
		model.scale *= factor
		model.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
		var size := bounds.size * factor
		if spec.collision != "none":
			var body := StaticBody3D.new()
			body.name = "Body"
			root.add_child(body)
			body.owner = root
			var collision := CollisionShape3D.new()
			collision.name = "Shape"
			if spec.collision == "trunk":
				var trunk := CylinderShape3D.new()
				trunk.radius = 0.25
				trunk.height = 2.0
				collision.shape = trunk
				collision.position.y = 1.0
			else:
				var box := BoxShape3D.new()
				box.size = Vector3(maxf(0.2, size.x * 0.76), minf(2.8, size.y), maxf(0.2, size.z * 0.76))
				collision.shape = box
				collision.position.y = box.size.y * 0.5
			body.add_child(collision)
			collision.owner = root
		var packed := PackedScene.new()
		if packed.pack(root) != OK or ResourceSaver.save(packed, output.path_join(str(spec.key) + ".tscn")) != OK:
			quit(1)
			return
		report.append({"key": spec.key, "source": spec.source, "size_metres": [size.x, size.y, size.z], "scale": factor})
		root.free()
	var file := FileAccess.open(output.get_base_dir().path_join("kit-report.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t") + "\n")
	print("Town kit built: ", report.size(), " prefabs with fitted pivots and optional colliders")
	quit()
