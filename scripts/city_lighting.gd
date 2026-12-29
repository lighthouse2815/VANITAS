extends Node3D

const SHADOWED_LAMP_COUNT := 4

var windows: StandardMaterial3D = preload("res://assets/materials/city_windows.tres")
var lanterns: StandardMaterial3D = preload("res://assets/materials/city_lantern.tres")

@onready var sun: DirectionalLight3D = $Sun
@onready var moon: DirectionalLight3D = $Moon
@onready var environment: Environment = $WorldEnvironment.environment
@onready var sky_material: ProceduralSkyMaterial = environment.sky.sky_material
@onready var player: Node3D = $"../Player"


func _process(_delta: float) -> void:
	var angle := (WorldClock.hour - 6.0) * PI / 12.0
	var elevation := sin(angle)
	var daylight := smoothstep(-0.12, 0.25, elevation)
	var high_sun := smoothstep(0.1, 0.75, elevation)
	sun.rotation = Vector3(-angle, -0.55, 0.0)
	sun.light_energy = daylight * lerpf(0.9, 1.15, high_sun)
	sun.light_color = Color(1.0, 0.52, 0.24).lerp(Color(1.0, 0.85, 0.67), high_sun)
	sun.visible = elevation > -0.1
	moon.rotation = Vector3(-angle - PI, -0.55, 0.0)
	moon.light_energy = (1.0 - daylight) * 0.085
	moon.visible = daylight < 1.0
	environment.ambient_light_color = Color(0.28, 0.35, 0.55).lerp(Color(0.58, 0.68, 0.83), daylight)
	environment.ambient_light_energy = lerpf(0.045, 0.22, daylight)
	environment.tonemap_exposure = lerpf(0.82, 0.92, daylight)
	var horizon := Color(0.7, 0.34, 0.18).lerp(Color(0.68, 0.79, 0.87), high_sun)
	sky_material.sky_top_color = Color(0.004, 0.009, 0.025).lerp(Color(0.25, 0.47, 0.7), daylight)
	sky_material.sky_horizon_color = Color(0.012, 0.02, 0.045).lerp(horizon, daylight)
	sky_material.ground_horizon_color = sky_material.sky_horizon_color
	environment.fog_light_color = sky_material.sky_horizon_color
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
		window_light.light_energy = night * 1.2
