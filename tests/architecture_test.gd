extends SceneTree

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# Ray contacts captured from the original CSG scenes before replacing their visuals.
	var fixtures := {
		"column": [Vector3(0, 0, 0.55), Vector3(0, 0.22, 0.45), Vector3(0, 0.5, 0.43), Vector3(0, 1.75, 0.38), Vector3(0, 3, 0.43), Vector3(0, 3.3, 0.5)],
		"archway": [Vector3(3.08, 0.18, 0.55), Vector3(3.08, 2, 0), Vector3(0, 5.25, 0), Vector3(2.5, 4.4, 0)],
	}
	for asset in fixtures:
		var scene := load("res://scenes/" + asset + ".tscn") as PackedScene
		if scene == null:
			_check(false, "Architecture scene loads: " + asset)
			continue
		var instance := scene.instantiate() as Node3D
		root.add_child(instance)
		for frame in range(6):
			await physics_frame
		var model := instance.get_node("Model") as Node3D
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		_check(meshes.size() == 1, "Only the selected Blender asset is imported: " + asset)
		for mesh_node in meshes:
			var mesh_instance := mesh_node as MeshInstance3D
			var bounds := mesh_instance.transform * mesh_instance.get_aabb()
			_check(bounds.size.y > 3.4 and bounds.size.y < 5.7, "Imported model has upright meter-scale geometry: " + asset)
			_check(bounds.position.y >= -0.13, "Imported model stays on its original base: " + asset)
			var uses_shared_stone := false
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_active_material(surface)
				if material != null and material.resource_path == "res://assets/materials/limestone.tres":
					uses_shared_stone = true
			_check(uses_shared_stone, "Imported model reuses Godot's stone material: " + asset)
		for contact in fixtures[asset]:
			var expected: Vector3 = contact
			var hit := _ray(expected.x, expected.y)
			_check(not hit.is_empty() and hit.position.distance_to(expected) < 0.002, "Original collision contact is preserved: %s %s" % [asset, expected])
		if asset == "archway":
			_check(_ray(0, 1.5).is_empty(), "Arch opening stays clear for the player")
		instance.queue_free()
		await process_frame
	print("Architecture tests: %d/%d passed." % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _ray(x: float, y: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, y, 3), Vector3(x, y, -3))
	return root.world_3d.direct_space_state.intersect_ray(query)


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
