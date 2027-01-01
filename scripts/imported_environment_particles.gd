extends Node3D
## Environment emitters using the supplied meshes, textures and Cascade parameters.

var world: Node3D
var emitters: Array[Dictionary] = []


func _vector(values: Array, metres := true) -> Vector3:
	return Vector3(float(values[0]), float(values[2]), float(values[1])) * (0.01 if metres else 1.0)


func _sample(rows: Array, at: float) -> Array:
	var x := at * (rows.size() - 1)
	var a := floori(x)
	var b := mini(a + 1, rows.size() - 1)
	var result := []
	for index in rows[a].size():
		result.append(lerpf(float(rows[a][index]), float(rows[b][index]), x - a))
	return result


func build(map: Node3D) -> void:
	world = map
	for system: Dictionary in world.data.get("particles", []):
		for spec: Dictionary in system.emitters:
			var particles := CPUParticles3D.new()
			particles.name = "Emitter%d_%s" % [int(system.node), str(spec.name)]
			particles.transform = world.component_transform(int(system.node))
			particles.local_coords = bool(spec.local)
			particles.lifetime = maxf(0.05, float(spec.lifetime[1]))
			particles.lifetime_randomness = 1.0 - float(spec.lifetime[0]) / particles.lifetime
			particles.amount = clampi(ceili(maxf(float(spec.rate) * particles.lifetime, float(spec.burst))), 1, 1024)
			particles.preprocess = minf(3.0, particles.lifetime)
			particles.emitting = false
			particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mesh: Mesh
			var mesh_particle := spec.has("mesh")
			if mesh_particle:
				var model := (load(str(spec.mesh)) as PackedScene).instantiate()
				var meshes := model.find_children("*", "MeshInstance3D", true, false)
				mesh = meshes[0].mesh.duplicate()
				model.free()
			else:
				var quad := QuadMesh.new()
				var size := (_vector(spec.size[0]) + _vector(spec.size[1])) * 0.5
				quad.size = Vector2(maxf(0.01, size.x), maxf(0.01, size.z))
				mesh = quad
			var material := StandardMaterial3D.new()
			if not str(spec.texture).is_empty():
				material.albedo_texture = load(str(spec.texture))
			material.vertex_color_use_as_albedo = true
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if spec.additive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if spec.additive else BaseMaterial3D.BLEND_MODE_MIX
			if not mesh_particle:
				material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				material.particles_anim_h_frames = maxi(1, int(spec.atlas[0]))
				material.particles_anim_v_frames = maxi(1, int(spec.atlas[1]))
				particles.anim_speed_min = 1.0 / particles.lifetime
				particles.anim_speed_max = particles.anim_speed_min
			var draw_material: Material = material
			if spec.get("bird", false) or spec.get("alpha_from_red", false) or not mesh_particle:
				var shaded := ShaderMaterial.new()
				shaded.shader = preload("res://assets/shaders/imported_particle.gdshader")
				shaded.set_shader_parameter("bird", bool(spec.get("bird", false)))
				shaded.set_shader_parameter("alpha_from_red", bool(spec.get("alpha_from_red", false)))
				shaded.set_shader_parameter("billboard", not mesh_particle)
				shaded.set_shader_parameter("alpha_from_rgb", not mesh_particle and not spec.get("alpha_from_red", false))
				shaded.set_shader_parameter("atlas", Vector2(float(spec.atlas[0]), float(spec.atlas[1])))
				shaded.set_shader_parameter("glow", 1.0 if spec.additive else 0.0)
				if material.albedo_texture:
					shaded.set_shader_parameter("color_texture", material.albedo_texture)
				draw_material = shaded
			if mesh is ArrayMesh:
				for surface in mesh.get_surface_count():
					mesh.surface_set_material(surface, draw_material)
			else:
				mesh.material = draw_material
			particles.mesh = mesh
			if mesh_particle:
				particles.scale_amount_min = maxf(0.001, float(spec.size[0][0]))
				particles.scale_amount_max = maxf(particles.scale_amount_min, float(spec.size[1][0]))
			var from := _vector(spec.velocity[0])
			var to := _vector(spec.velocity[1])
			particles.direction = (from + to).normalized() if not (from + to).is_zero_approx() else Vector3.UP
			particles.initial_velocity_min = minf(from.length(), to.length())
			particles.initial_velocity_max = maxf(from.length(), to.length())
			particles.spread = rad_to_deg(from.angle_to(to)) * 0.5 if not from.is_zero_approx() and not to.is_zero_approx() else 0.0
			particles.gravity = (_vector(spec.gravity[0]) + _vector(spec.gravity[1])) * 0.5
			particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			particles.emission_box_extents = (_vector(spec.location[1]) - _vector(spec.location[0])).abs() * 0.5
			particles.position += particles.basis * ((_vector(spec.location[0]) + _vector(spec.location[1])) * 0.5)
			if spec.has("cylinder"):
				particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
				particles.emission_ring_radius = maxf(0.01, float(spec.cylinder.radius))
				particles.emission_ring_inner_radius = 0.0
				particles.emission_ring_height = float(spec.cylinder.height)
				particles.emission_ring_axis = Vector3.UP
				particles.position += particles.basis * _vector(spec.cylinder.center)
			particles.angular_velocity_min = float(spec.rotation_rate[0])
			particles.angular_velocity_max = float(spec.rotation_rate[1])
			particles.color_ramp = Gradient.new()
			for index in 16:
				var at := float(index) / 15.0
				var tint := _sample(spec.color, at)
				var alpha := _sample(spec.alpha, at)
				var color := Color(tint[0], tint[1], tint[2], clampf(float(alpha[0]), 0.0, 1.0))
				if index == 0 or index == 15:
					particles.color_ramp.set_color(0 if index == 0 else particles.color_ramp.get_point_count() - 1, color)
				else:
					particles.color_ramp.add_point(at, color)
			particles.scale_amount_curve = Curve.new()
			for index in 8:
				var at := float(index) / 7.0
				var scale := _sample(spec.scale, at)
				particles.scale_amount_curve.max_value = maxf(particles.scale_amount_curve.max_value, float(scale[0]))
				particles.scale_amount_curve.add_point(Vector2(at, maxf(0.0, float(scale[0]))))
			add_child(particles)
			emitters.append({"node": particles, "weather": system.weather})


func _process(_delta: float) -> void:
	if world == null:
		return
	var city: Node = world.get_parent().get_parent() if world.get_parent().name == "Districts" else world
	var player := city.get_node_or_null("Player") as Node3D
	var player_position := player.global_position if player != null else Vector3.ZERO
	var rain := float(city.rain_strength) if city.has_node("Outskirts") else 0.0
	var poison_rain := bool(world.get_meta("poison_rain", false))
	for entry: Dictionary in emitters:
		var particles: CPUParticles3D = entry.node
		var active: bool = entry.weather == "always" or (entry.weather == "rain" and rain > 0.0) or (entry.weather == "poison" and poison_rain)
		var emitting: bool = active and (player == null or particles.global_position.distance_squared_to(player_position) < 55.0 * 55.0)
		if particles.emitting != emitting:
			particles.emitting = emitting
