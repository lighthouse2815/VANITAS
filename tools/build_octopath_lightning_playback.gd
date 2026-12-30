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
	var effect := Node3D.new()
	effect.name = "LightningMeshPlayback"
	effect.set_script(load("res://scripts/octopath_lightning_playback.gd"))
	effect.set_meta("source", recipe.source)
	effect.set_meta("partial_conversion", true)
	var delays := PackedFloat32Array()
	var duration := 0.0
	var particles_total := 0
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
			effect.add_child(particles)
			particles.owner = effect
			delays.append(float(event.time))
			duration = maxf(duration, float(event.time) + float(spec.lifetime_max))
			particles_total += particles.amount
		instance.free()
	effect.set("start_times", delays)
	effect.set("duration", duration)
	var packed := PackedScene.new()
	var path := args[0].get_base_dir().path_join("playback.tscn")
	if packed.pack(effect) != OK or ResourceSaver.save(packed, path) != OK:
		quit(1)
		return
	effect.free()
	var reloaded := (load(path) as PackedScene).instantiate()
	print("Playback built/reloaded: ", reloaded.get_child_count(), " batches, ", particles_total, " particles, duration ", duration)
	reloaded.free()
	quit()
