extends Node3D

var cloth := ShaderMaterial.new()
var leaves: CPUParticles3D
var dust: CPUParticles3D
var city_map: Node3D


func _ready() -> void:
	if city_map == null:
		city_map = get_parent()
	cloth.shader = preload("res://scripts/weather/banner.gdshader")
	var panel := QuadMesh.new()
	panel.size = Vector2(0.82, 1.65)
	panel.subdivide_width = 5
	panel.subdivide_depth = 12
	panel.material = cloth
	for entry: Dictionary in city_map.data.models:
		if not entry.model.ends_with("Castle_A_Flag_NoFlag.gltf"):
			continue
		var flag := MeshInstance3D.new()
		flag.mesh = panel
		var bracket: Transform3D = city_map.component_transform(int(entry.node))
		flag.transform = bracket * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.05, -1.325, -0.66))
		add_child(flag)
	leaves = _particles(true)
	dust = _particles(false)


func _particles(leaf: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radial_segments = 5
	grain.rings = 2
	grain.radius = 0.036 if leaf else 0.014
	grain.height = 0.17 if leaf else 0.028
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.material = mat
	p.mesh = grain
	p.amount = 48 if leaf else 145
	p.lifetime = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7, 1.6 if leaf else 0.25, 12)
	p.direction = Vector3.BACK
	p.spread = 14.0
	p.gravity = Vector3(0, -0.85 if leaf else 0.03, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.4
	p.angular_velocity_min = -240
	p.angular_velocity_max = 240
	p.color_ramp = Gradient.new()
	var tint := Color("d69646") if leaf else Color("ead1a2")
	p.color_ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	p.color_ramp.colors = PackedColorArray([Color(tint, 0), tint, tint, Color(tint, 0)])
	add_child(p)
	return p


func drift(point: Vector3, wind_time: float, rain: float, wetness: float) -> void:
	var gust := 0.58 + 0.22 * sin(wind_time * 2.1) + rain * 0.8
	cloth.set_shader_parameter("gust", gust)
	leaves.position = point + Vector3(0, 3.2, -4)
	leaves.speed_scale = gust
	dust.position = point + Vector3(0, 0.32, -3)
	dust.color.a = 0.48 * (1.0 - smoothstep(0.0, 0.35, maxf(wetness, rain)))
	dust.emitting = dust.color.a > 0.0
