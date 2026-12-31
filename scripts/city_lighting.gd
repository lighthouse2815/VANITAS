extends Node3D

const SHADOWED_LAMP_COUNT := 2

var windows: StandardMaterial3D = preload("res://assets/materials/city_windows.tres")
var lanterns: StandardMaterial3D = preload("res://assets/materials/city_lantern.tres")
var water_materials: Array[ShaderMaterial] = [
	preload("res://assets/materials/natural_map/stream.tres"),
	preload("res://assets/materials/natural_map/waterfall.tres"),
]
var style_mode: int = 1 # 0 = HD-2D Pixel 2x, 1 = HD-2D Diorama HD, 2 = Post off

@onready var sun: DirectionalLight3D = $Sun
@onready var moon: DirectionalLight3D = $Moon
@onready var environment: Environment = $WorldEnvironment.environment
@onready var sky_material: ProceduralSkyMaterial = environment.sky.sky_material
@onready var player: Node3D = $"../Player"
@onready var post_rect: ColorRect = get_node_or_null("../HD2DPostLayer/PostRect")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_apply_style_mode()
	# The large landscape still receives every light and casts sunlight shadows.
	# Local lamp shadow maps only need architecture, props and characters.
	for mesh: MeshInstance3D in get_parent().get_node("NaturalLandscape").find_children("LandscapeSurface", "MeshInstance3D", true, false):
		mesh.layers = 4
	for lamp: OmniLight3D in get_tree().get_nodes_in_group("city_lamps"):
		lamp.shadow_caster_mask = 1
	for light in [sun, moon]:
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		light.directional_shadow_split_1 = 0.45
	# River UVs follow the mesh path; round pools and the ocean use world tiling.
	for child in get_parent().get_node("NaturalLandscape").find_children("LandscapeWater*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if "Pool" in str(mesh.name) or "Ocean" in str(mesh.name):
			var water := mesh.material_override.duplicate() as ShaderMaterial
			water.set_shader_parameter("fade_uv_edges", false)
			water.set_shader_parameter("world_uv", true)
			mesh.material_override = water
			water_materials.append(water)
	# Replace only the fountain's water surfaces; keep its stone atlas intact.
	var fountain_water := water_materials[0].duplicate() as ShaderMaterial
	fountain_water.set_shader_parameter("fade_uv_edges", false)
	fountain_water.set_shader_parameter("world_uv", true)
	fountain_water.set_shader_parameter("opacity", 0.92)
	water_materials.append(fountain_water)
	for child in get_parent().get_node("Fountain").find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material != null and material.resource_path.ends_with("/environment/materials/water.tres"):
				mesh.set_surface_override_material(surface, fountain_water)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_V:
		style_mode = (style_mode + 1) % 3
		_apply_style_mode()
		get_viewport().set_input_as_handled()


func _apply_style_mode() -> void:
	if post_rect == null or post_rect.material is not ShaderMaterial:
		return
	var mat := post_rect.material as ShaderMaterial
	if style_mode == 2:
		mat.set_shader_parameter("enabled", false)
		sun.shadow_opacity = 0.95
		sun.shadow_blur = 1.0
	else:
		mat.set_shader_parameter("enabled", true)
		mat.set_shader_parameter("blur_strength", 1.0 if style_mode == 0 else 0.90)
		mat.set_shader_parameter("vignette_strength", 0.28 if style_mode == 0 else 0.16)
		sun.shadow_opacity = 0.78
		sun.shadow_blur = 2.1
		if style_mode == 0:
			mat.set_shader_parameter("pixel_size", 2.0)
			mat.set_shader_parameter("color_levels", 28.0)
			mat.set_shader_parameter("dither_strength", 0.022)
		else:
			mat.set_shader_parameter("pixel_size", 1.0)
			mat.set_shader_parameter("color_levels", 0.0)
			mat.set_shader_parameter("dither_strength", 0.0)


func _process(_delta: float) -> void:
	var angle := (WorldClock.hour - 6.0) * PI / 12.0
	var elevation := sin(angle)
	var daylight := smoothstep(-0.12, 0.25, elevation)
	var high_sun := smoothstep(0.1, 0.75, elevation)
	var post_active := style_mode != 2
	for water in water_materials:
		water.set_shader_parameter("daylight", daylight)
	sun.rotation = Vector3(-angle, PI - 0.55, 0.0)
	sun.light_energy = daylight * (lerpf(0.62, 0.94, high_sun) if post_active else lerpf(0.82, 1.1, high_sun))
	sun.light_color = Color(1.0, 0.63, 0.36).lerp(Color(1.0, 0.88, 0.70), high_sun)
	sun.visible = elevation > -0.1
	moon.rotation = Vector3(-angle - PI, PI - 0.55, 0.0)
	moon.light_energy = (1.0 - daylight) * 0.13
	moon.light_color = Color(0.58, 0.70, 0.78)
	moon.visible = daylight < 1.0
	environment.ambient_light_color = Color(0.34, 0.44, 0.51).lerp(
		Color(0.52, 0.62, 0.69) if post_active else Color(0.58, 0.68, 0.76), daylight
	)
	environment.ambient_light_energy = lerpf(0.36, 0.30 if post_active else 0.25, daylight)
	environment.tonemap_exposure = lerpf(0.90, 0.90 if post_active else 0.96, daylight)
	environment.adjustment_contrast = 1.10 if post_active else 1.0
	environment.adjustment_saturation = 0.90 if post_active else 1.0
	environment.glow_bloom = lerpf(0.10, 0.05, daylight) if post_active else 0.0
	environment.glow_hdr_threshold = lerpf(0.85, 1.05, daylight) if post_active else 0.9
	var horizon := Color(0.75, 0.49, 0.31).lerp(Color(0.71, 0.79, 0.80), high_sun)
	sky_material.sky_top_color = Color(0.008, 0.018, 0.030).lerp(Color(0.32, 0.51, 0.63), daylight)
	sky_material.sky_horizon_color = Color(0.024, 0.042, 0.054).lerp(horizon, daylight)
	sky_material.ground_horizon_color = sky_material.sky_horizon_color
	environment.fog_light_color = Color(0.055, 0.10, 0.13).lerp(Color(0.57, 0.64, 0.64), daylight)
	environment.fog_depth_begin = 55.0
	environment.fog_depth_end = lerpf(170.0, 145.0, daylight)
	if post_active and post_rect != null and post_rect.material is ShaderMaterial:
		var mat := post_rect.material as ShaderMaterial
		mat.set_shader_parameter("bloom_strength", lerpf(0.20, 0.18, daylight))
		mat.set_shader_parameter("split_tone_amount", lerpf(0.48, 0.75, daylight))
		mat.set_shader_parameter("shadow_tint", Vector3(0.055, 0.10, 0.13))
		mat.set_shader_parameter("highlight_tint", Vector3(1.06, 1.0, 0.89))
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var center := player.get_global_transform_interpolated().origin + Vector3.UP
			var point := camera.unproject_position(center)
			var edge_x := camera.unproject_position(center + camera.global_basis.x * 1.15)
			var edge_y := camera.unproject_position(center + camera.global_basis.y * 1.35)
			var size := get_viewport().get_visible_rect().size
			mat.set_shader_parameter("sharp_focus", Vector4(
				point.x / size.x, point.y / size.y,
				absf(edge_x.x - point.x) / size.x, absf(edge_y.y - point.y) / size.y
			))
	var night := 1.0 - smoothstep(-0.04, 0.18, elevation)
	windows.emission_energy_multiplier = night * 1.8
	windows.albedo_color = Color(0.22, 0.32, 0.4).lerp(Color(1.0, 0.57, 0.2), night)
	lanterns.emission_energy_multiplier = lerpf(0.15, 3.4, night)
	var seconds := Time.get_ticks_msec() * 0.001
	var lamps := get_tree().get_nodes_in_group("city_lamps")
	lamps.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position)
	)
	for index in range(lamps.size()):
		var lamp := lamps[index] as OmniLight3D
		lamp.visible = night > 0.02
		lamp.shadow_enabled = night > 0.02 and index < SHADOWED_LAMP_COUNT
		var phase: float = lamp.global_position.x * 0.41 + lamp.global_position.z * 0.23
		lamp.light_energy = night * 4.6 * (1.0 + 0.025 * sin(seconds * 1.7 + phase))
	for window_light in get_tree().get_nodes_in_group("city_window_lights"):
		window_light.visible = night > 0.02
		window_light.light_energy = night * 1.2 * float(window_light.get_meta("night_energy_scale", 1.0))
