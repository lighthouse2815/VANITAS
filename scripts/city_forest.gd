extends Node3D

const TREE := preload("res://assets/models/city/broadleaf_tree.glb")
@export_file("*.json") var placements_path: String = "res://assets/data/city_forest.json"


func _ready() -> void:
	var placements: Array = JSON.parse_string(FileAccess.get_file_as_string(placements_path))
	# Older terrain imports baked colliders from a previous placement list.
	# Build both visuals and collision from the current data, even with that cache.
	for previous in get_parent().find_children("ForestTrunks", "StaticBody3D", true, false):
		previous.queue_free()
	var trunks := StaticBody3D.new()
	trunks.name = "ForestTrunks"
	add_child(trunks)
	var cells := {}
	for p in placements:
		var shape := CylinderShape3D.new()
		shape.radius = 0.32 * float(p[3])
		shape.height = 2.0 * float(p[3])
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(p[0], float(p[1]) + shape.height * 0.5, p[2])
		trunks.add_child(collider)
		var cell := Vector2i(floori(float(p[0]) / 24.0), floori(float(p[2]) / 24.0))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(p)
	# Merge the tree's small branches/leaf meshes by their existing material.
	var source := TREE.instantiate() as Node3D
	var surfaces := {}
	for child in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if "Curb" in str(mesh.name):
			continue
		var local := mesh.transform
		var ancestor := mesh.get_parent()
		while ancestor != source and ancestor is Node3D:
			local = ancestor.transform * local
			ancestor = ancestor.get_parent()
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface)
			if not surfaces.has(material):
				var builder := SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				builder.set_material(material)
				surfaces[material] = builder
			surfaces[material].append_from(mesh.mesh, surface, local)
	var geometry := ArrayMesh.new()
	for builder in surfaces.values():
		builder.commit(geometry)
	source.free()
	# Build buffers with the active renderer: headless imports cannot retain them.
	# Spatial cells let Godot cull forest outside the narrow gameplay camera.
	for cell in cells:
		var trees: Array = cells[cell]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = geometry
		multimesh.instance_count = trees.size()
		for i in range(trees.size()):
			var p: Array = trees[i]
			var basis := Basis(Vector3.UP, float(p[4])).scaled(Vector3.ONE * float(p[3]))
			multimesh.set_instance_transform(i, Transform3D(basis, Vector3(p[0], p[1], p[2])))
		var batch := MultiMeshInstance3D.new()
		batch.name = "Forest_%d_%d" % [cell.x, cell.y]
		batch.multimesh = multimesh
		add_child(batch)
