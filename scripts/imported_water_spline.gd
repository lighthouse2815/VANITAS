extends RefCounted
## Deform water, stairs and hanging ropes using their supplied spline endpoints.


static func _vector(value: Dictionary) -> Vector3:
	return Vector3(float(value.get("X", 0)), float(value.get("Y", 0)), float(value.get("Z", 0)))


static func deform(source: Mesh, spec: Dictionary, axis: String, up: Dictionary) -> ArrayMesh:
	var forward: int = {"ESplineMeshAxis::X": 0, "ESplineMeshAxis::Y": 1, "ESplineMeshAxis::Z": 2}.get(axis, 0)
	var lateral := (forward + 1) % 3
	var vertical := (forward + 2) % 3
	var curve := Curve3D.new()
	var default_tangent := {"X": 100, "Y": 0, "Z": 0}
	curve.add_point(_vector(spec.get("StartPos", {})), Vector3.ZERO, _vector(spec.get("StartTangent", default_tangent)) / 3.0)
	curve.add_point(_vector(spec.get("EndPos", default_tangent)), -_vector(spec.get("EndTangent", default_tangent)) / 3.0)
	var low := INF
	var high := -INF
	for surface in source.get_surface_count():
		for point: Vector3 in source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var native := Vector3(point.x, point.z, point.y) * 100.0
			low = minf(low, native[forward])
			high = maxf(high, native[forward])
	if high <= low:
		push_error("Water spline mesh has no extent along its forward axis")
		return null
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in vertices.size():
			var point := Vector3(vertices[index].x, vertices[index].z, vertices[index].y) * 100.0
			var t := inverse_lerp(low, high, point[forward])
			var direction := (curve.sample(0, minf(1.0, t + 0.001)) - curve.sample(0, maxf(0.0, t - 0.001))).normalized()
			var side := _vector(up).cross(direction).normalized()
			var normal := direction.cross(side).normalized()
			var roll := lerpf(float(spec.get("StartRoll", 0)), float(spec.get("EndRoll", 0)), t)
			var across := cos(roll) * side - sin(roll) * normal
			var above := sin(roll) * side + cos(roll) * normal
			var start_scale: Dictionary = spec.get("StartScale", {"X": 1, "Y": 1})
			var end_scale: Dictionary = spec.get("EndScale", {"X": 1, "Y": 1})
			var offset := _vector(spec.get("StartOffset", {})).lerp(_vector(spec.get("EndOffset", {})), t)
			var deformed := curve.sample(0, t) + across * (point[lateral] * lerpf(float(start_scale.X), float(end_scale.X), t) + offset.x)
			deformed += above * (point[vertical] * lerpf(float(start_scale.Y), float(end_scale.Y), t) + offset.y)
			vertices[index] = Vector3(deformed.x, deformed.z, deformed.y) * 0.01
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = null
		arrays[Mesh.ARRAY_TANGENT] = null
		# These water shaders use UV0. Cooked Unreal custom channels are unused.
		for channel in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES):
			arrays[channel] = null
		var temporary := ArrayMesh.new()
		temporary.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if temporary.get_surface_count() == 0:
			return null
		var tool := SurfaceTool.new()
		tool.create_from(temporary, 0)
		tool.generate_normals()
		tool.generate_tangents()
		tool.commit(result)
		result.surface_set_material(surface, source.surface_get_material(surface))
	return result
