extends Node3D

var windows: StandardMaterial3D = preload("res://assets/materials/city_windows.tres")
var lanterns: StandardMaterial3D = preload("res://assets/materials/city_lantern.tres")

@onready var sun: DirectionalLight3D = $Sun
@onready var moon: DirectionalLight3D = $Moon
@onready var environment: Environment = $WorldEnvironment.environment
@onready var sky_material: ProceduralSkyMaterial = environment.sky.sky_material


func _process(_delta: float) -> void:
	var angle := (WorldClock.hour - 6.0) * PI / 12.0
	var elevation := sin(angle)
	var daylight := smoothstep(-0.12, 0.25, elevation)
	var high_sun := smoothstep(0.1, 0.75, elevation)
	sun.rotation = Vector3(-angle, -0.55, 0.0)
	sun.light_energy = daylight * lerpf(0.78, 1.0, high_sun)
	sun.light_color = Color(1.0, 0.72, 0.46).lerp(Color(1.0, 0.94, 0.83), high_sun)
	sun.visible = elevation > -0.1
	moon.rotation = Vector3(-angle - PI, -0.55, 0.0)
	moon.light_energy = (1.0 - daylight) * 0.4
	moon.visible = daylight < 1.0
	environment.ambient_light_color = Color(0.36, 0.46, 0.65).lerp(Color(0.74, 0.79, 0.87), daylight)
	environment.ambient_light_energy = lerpf(0.44, 0.64, daylight)
	var horizon := Color(0.7, 0.34, 0.18).lerp(Color(0.68, 0.79, 0.87), high_sun)
	sky_material.sky_top_color = Color(0.012, 0.025, 0.07).lerp(Color(0.25, 0.47, 0.7), daylight)
	sky_material.sky_horizon_color = Color(0.06, 0.085, 0.15).lerp(horizon, daylight)
	sky_material.ground_horizon_color = sky_material.sky_horizon_color
	environment.fog_light_color = sky_material.sky_horizon_color
	var night := 1.0 - smoothstep(-0.04, 0.18, elevation)
	windows.emission_energy_multiplier = night * 1.7
	windows.albedo_color = Color(0.3, 0.42, 0.48).lerp(Color(0.95, 0.66, 0.28), night)
	lanterns.emission_energy_multiplier = lerpf(0.3, 2.0, night)
	for lamp in get_tree().get_nodes_in_group("city_lamps"):
		lamp.visible = night > 0.02
		lamp.light_energy = night * 2.6
