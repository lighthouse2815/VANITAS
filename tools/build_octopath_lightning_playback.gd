extends SceneTree


func _initialize() -> void:
	call_deferred("build")


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		push_error("Provide a proposal recipe.json")
		quit(1)
		return
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var source_layout: bool = recipe.get("source_layout", false)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(recipe.get("sample_seed", 20261231))
	var effect := Node3D.new()
	effect.name = "LightningMeshPlayback"
	effect.set_script(load("res://scripts/octopath_lightning_playback.gd"))
	effect.set_meta("source", recipe.source)
	effect.set_meta("partial_conversion", true)
	var delays := PackedFloat32Array()
	var duration := 0.0
	var particles_total := 0
	var rotations := Animation.new()
	for spec: Dictionary in recipe.emitters:
		var instance: Node3D = load(spec.scene).instantiate()
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() != 1:
			push_error("Expected one source mesh")
			quit(1)
			return
		var mesh := meshes[0] as MeshInstance3D
		if mesh.mesh.get_surface_count() != 1:
			push_error("Expected one source surface")
			quit(1)
			return
		var material := mesh.get_surface_override_material(0).duplicate() as ShaderMaterial
		material.set_shader_parameter("use_particle_color", true)
		var draw_mesh := mesh.mesh.duplicate() as ArrayMesh
		draw_mesh.surface_set_material(0, material)
		var ramp := Gradient.new()
		var offsets := PackedFloat32Array()
		var colors := PackedColorArray()
		for point: Dictionary in spec.ramp:
			offsets.append(float(point.time))
			colors.append(Color(point.color[0], point.color[1], point.color[2], point.color[3]))
		ramp.offsets = offsets
		ramp.colors = colors
		var events: Array[Dictionary] = []
		for burst: Dictionary in spec.bursts:
			events.append({"time": float(spec.delay) + float(burst.time), "count": int(burst.count)})
		if float(spec.rate) > 0.0:
			var time := 1.0 / float(spec.rate)
			while time < float(spec.duration):
				events.append({"time": float(spec.delay) + time, "count": 1})
				time += 1.0 / float(spec.rate)
		var bounds := mesh.get_aabb()
		var factor := float(recipe.presentation_size_metres) / bounds.size[bounds.size.max_axis_index()]
		if source_layout:
			var individual_events: Array[Dictionary] = []
			for event in events:
				for index in range(int(event.count)):
					individual_events.append({"time": event.time, "count": 1})
			events = individual_events
		for event in events:
			var particles := CPUParticles3D.new()
			particles.name = "%s_%d" % [spec.name, delays.size()]
			particles.emitting = false
			particles.one_shot = true
			particles.explosiveness = 1.0
			particles.amount = int(event.count)
			particles.lifetime = float(spec.lifetime_max)
			particles.lifetime_randomness = 1.0 - float(spec.lifetime_min) / float(spec.lifetime_max)
			particles.gravity = Vector3.ZERO
			particles.initial_velocity_min = 0.0
			particles.initial_velocity_max = 0.0
			particles.mesh = draw_mesh
			particles.color_ramp = ramp
			particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			particles.scale = Vector3.ONE * factor
			particles.position = -bounds.get_center() * factor + Vector3.UP * 1.6
			if source_layout:
				particles.scale = Vector3.ONE
				particles.position = Vector3.ZERO
				particles.local_coords = true
				particles.split_scale = true
				particles.scale_amount_min = 1.0
				particles.scale_amount_max = 1.0
				var initial := sample_vector(spec.initial_size, rng)
				var growth: Dictionary = spec.size_over_life
				var growth_sample := sample_vector(growth, rng)
				# Match UE Viewer's glTF export: swap Y/Z; sizes are unitless.
				for axis in range(3):
					var source_axis: int = [0, 2, 1][axis]
					var curve := Curve.new()
					var knots: Array[float] = [0.0, 1.0]
					if growth.kind == "curve" and float(growth.scale) > 0.0:
						for index in range(growth.values.size()):
							var time := float(growth.bias) + index / float(growth.scale)
							if time > 0.0 and time < 1.0:
								knots.append(time)
					knots.sort()
					for time in knots:
						var multiplier := growth_sample[source_axis]
						if growth.kind == "curve":
							multiplier = curve_vector(growth, time)[source_axis]
						var value := initial[source_axis] * multiplier
						curve.max_value = maxf(curve.max_value, value)
						curve.min_value = minf(curve.min_value, value)
						curve.add_point(Vector2(time, value), 0.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
					particles.set(["scale_curve_x", "scale_curve_y", "scale_curve_z"][axis], curve)
				if spec.has("local_location"):
					var location: Dictionary = spec.local_location
					var low := sample_vector(location, null)
					var high := low
					if location.kind == "uniform":
						high = Vector3(location.to[0], location.to[1], location.to[2])
					var center := (low + high) * 0.5
					var extents := (high - low).abs() * 0.5
					particles.position = Vector3(center.x, center.z, center.y) * 0.01
					particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
					particles.emission_box_extents = Vector3(extents.x, extents.z, extents.y) * 0.01
			if recipe.get("source_rotation", false):
				# Keep particle pivots fixed when node rotation animates the mesh.
				var extents := particles.emission_box_extents
				if particles.emission_shape == CPUParticles3D.EMISSION_SHAPE_BOX:
					particles.position += Vector3(rng.randf_range(-extents.x, extents.x), rng.randf_range(-extents.y, extents.y), rng.randf_range(-extents.z, extents.z))
				if spec.has("cylinder"):
					var cylinder: Dictionary = spec.cylinder
					var angle := rng.randf_range(0.0, TAU)
					var radius := sqrt(rng.randf()) * float(cylinder.radius_cm) * 0.01
					var center: Array = cylinder.center_cm
					particles.position += Vector3(cos(angle) * radius + float(center[0]) * 0.01, float(center[2]) * 0.01 + rng.randf_range(-0.5, 0.5) * float(cylinder.height_cm) * 0.01, sin(angle) * radius + float(center[1]) * 0.01)
				particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
				var turns := sample_vector(spec.initial_rotation, rng)
				particles.rotation_order = EULER_ORDER_YZX
				particles.rotation = Vector3(turns.x, -turns.z, turns.y) * TAU
				if spec.has("rotation_rate"):
					var rate := sample_vector(spec.rotation_rate, rng)
					var track := rotations.add_track(Animation.TYPE_VALUE)
					rotations.track_set_path(track, NodePath(str(particles.name) + ":rotation:y"))
					rotations.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
					var start := float(event.time)
					var finish := start + float(spec.lifetime_max)
					rotations.track_insert_key(track, 0.0, particles.rotation.y)
					rotations.track_insert_key(track, start, particles.rotation.y)
					rotations.track_insert_key(track, finish, particles.rotation.y - rate.z * TAU * float(spec.lifetime_max))
			effect.add_child(particles)
			particles.owner = effect
			delays.append(float(event.time))
			duration = maxf(duration, float(event.time) + float(spec.lifetime_max))
			particles_total += particles.amount
		instance.free()
	effect.set("start_times", delays)
	effect.set("duration", duration)
	if rotations.get_track_count() > 0:
		rotations.length = duration
		var library := AnimationLibrary.new()
		library.add_animation("rotation", rotations)
		var player := AnimationPlayer.new()
		player.name = "RotationPlayer"
		player.add_animation_library("", library)
		effect.add_child(player)
		player.owner = effect
	var packed := PackedScene.new()
	var path := args[0].get_base_dir().path_join("playback.tscn")
	if packed.pack(effect) != OK or ResourceSaver.save(packed, path) != OK:
		quit(1)
		return
	effect.free()
	var reloaded := (load(path) as PackedScene).instantiate()
	print("Playback built/reloaded: ", delays.size(), " particle batches, ", particles_total, " particles, duration ", duration)
	reloaded.free()
	quit()


func sample_vector(distribution: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	if distribution.kind == "curve":
		return curve_vector(distribution, 0.0)
	var result := Vector3.ZERO
	for axis in range(3):
		var low := float(distribution.from[axis])
		var high := float(distribution.to[axis])
		result[axis] = low if rng == null else rng.randf_range(minf(low, high), maxf(low, high))
	return result


func curve_vector(distribution: Dictionary, time: float) -> Vector3:
	var x := clampf((time - float(distribution.bias)) * float(distribution.scale), 0.0, distribution.values.size() - 1)
	var first := int(x)
	var second := mini(first + 1, distribution.values.size() - 1)
	var result := Vector3.ZERO
	for axis in range(3):
		result[axis] = lerpf(float(distribution.values[first][axis]), float(distribution.values[second][axis]), x - first)
	return result
