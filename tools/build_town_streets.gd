extends SceneTree
## Existing landscape remains the walking collider. Meshes follow its height grid.
var terrain: Dictionary


func _initialize() -> void:
	call_deferred("build")


func height_at(x: float, z: float) -> float:
	var samples: Array = terrain.height_samples
	var step := float(terrain.sample_step)
	var ix := clampf((x + 150.0) / step, 0.0, samples.size() - 1.001)
	var iz := clampf((z + 150.0) / step, 0.0, samples.size() - 1.001)
	var i := int(ix)
	var j := int(iz)
	return lerpf(lerpf(samples[j][i], samples[j][i + 1], ix - i), lerpf(samples[j + 1][i], samples[j + 1][i + 1], ix - i), iz - j)


func ribbon(points: Array, width: float, lift: float, material: Material) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for segment in range(points.size() - 1):
		var from := Vector2(points[segment][0], points[segment][1])
		var to := Vector2(points[segment + 1][0], points[segment + 1][1])
		var direction := (to - from).normalized()
		var side := Vector2(-direction.y, direction.x) * width * 0.5
		var count := maxi(1, ceili(from.distance_to(to) / 0.5))
		var across := maxi(1, ceili(width / 0.5))
		for index in range(count):
			var a := from.lerp(to, float(index) / count)
			var b := from.lerp(to, float(index + 1) / count)
			for strip in range(across):
				var left := -1.0 + 2.0 * float(strip) / across
				var right := -1.0 + 2.0 * float(strip + 1) / across
				var corners := [a + side * left, a + side * right, b + side * left, b + side * right]
				for corner in [0, 2, 1, 1, 2, 3]:
					var p: Vector2 = corners[corner]
					surface.set_uv(p * 0.25)
					surface.add_vertex(Vector3(p.x, height_at(p.x, p.y) + lift, p.y))
	surface.generate_normals()
	return surface.commit()


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		quit(1)
		return
	terrain = JSON.parse_string(FileAccess.get_file_as_string("res://art_source/natural_city_geometry.json"))
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var root := Node3D.new()
	root.name = "TownStreets"
	var paving := load("res://assets/materials/court/flagstones.tres") as Material
	var cobbles := load("res://assets/materials/court/cobbles.tres") as Material
	for road: Dictionary in layout.roads:
		var sidewalk_width := float(road.get("sidewalk_width", 1.1))
		var road_material := paving if road.get("surface", "cobbles") == "flagstones" else cobbles
		# Stone entries stay below the through road at intersections.
		var road_lift := 0.045 if road_material == paving else 0.065
		for sidewalk in [true, false]:
			var mesh := MeshInstance3D.new()
			mesh.name = str(road.name) + ("Sidewalk" if sidewalk else "Road")
			mesh.mesh = ribbon(road.points, float(road.width) + (sidewalk_width * 2.0 if sidewalk else 0.0), 0.025 if sidewalk else road_lift, paving if sidewalk else road_material)
			root.add_child(mesh)
			mesh.owner = root
	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, args[0].get_base_dir().path_join("streets.tscn")) != OK:
		quit(1)
		return
	root.free()
	print("Town streets built: ", layout.roads.size(), " connections with sidewalks")
	quit()
