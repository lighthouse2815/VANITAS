extends Node
## Opt-in grading experiment. Source values are kept separate from LDR adaptation.

@export_file("*.json") var profile_path: String
var profile: Dictionary
var material: ShaderMaterial
@onready var clock: Node = get_node("/root/WorldClock")


func _ready() -> void:
	profile = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
	# Apply after the existing day/night light controller.
	process_priority = 10
	material = get_parent().get_node("HD2DPostLayer/PostRect").material as ShaderMaterial


func sample_curve(keys: Array, frame: float) -> float:
	if frame <= float(keys[0].t):
		return float(keys[0].v)
	for index in range(keys.size() - 1):
		var a: Dictionary = keys[index]
		var b: Dictionary = keys[index + 1]
		if frame < float(b.t):
			var t := inverse_lerp(float(a.t), float(b.t), frame)
			if a.mode == "RCIM_Constant":
				t = 0.0
			elif a.mode == "RCIM_Cubic":
				t = smoothstep(0.0, 1.0, t)
			return lerpf(float(a.v), float(b.v), t)
	return float(keys[-1].v)


func sample_track(path: String, frame: float) -> Vector4:
	var curves: Array = profile.tracks[path]
	var result := Vector4.ONE
	for index in curves.size():
		result[index] = sample_curve(curves[index], frame)
	return result


func _process(_delta: float) -> void:
	# These hour assignments are authored, not decoded from the native TimeZone manager.
	var hours := [0.0, 5.5, 6.5, 11.0, 16.5, 18.0, 20.0, 24.0]
	var frames := [400000.0, 400000.0, 0.0, 200000.0, 200000.0, 600000.0, 400000.0, 400000.0]
	var segment := 0
	var hour: float = clock.hour
	while segment < hours.size() - 2 and hour > hours[segment + 1]:
		segment += 1
	var weight := smoothstep(hours[segment], hours[segment + 1], hour)
	var values := {}
	for path: String in profile.tracks:
		values[path] = sample_track(path, frames[segment]).lerp(sample_track(path, frames[segment + 1]), weight)
	material.set_shader_parameter("reference_saturation", values["Settings.ColorSaturation"])
	material.set_shader_parameter("reference_shadow_gamma", values["Settings.ColorGammaShadows"])
	var kelvin: float = values["Settings.WhiteTemp"].x
	# Kelvin -> RGB photographic white balance approximation, normalized to D65.
	var temperature := kelvin / 100.0
	var rgb := Vector3(1.0, 1.0, 1.0)
	if temperature > 66.0:
		rgb.x = clampf(329.698727446 * pow(temperature - 60.0, -0.1332047592) / 255.0, 0.0, 1.0)
		rgb.y = clampf(288.1221695283 * pow(temperature - 60.0, -0.0755148492) / 255.0, 0.0, 1.0)
	else:
		rgb.y = clampf((99.4708025861 * log(temperature) - 161.1195681661) / 255.0, 0.0, 1.0)
		rgb.z = clampf((138.5177312231 * log(maxf(temperature - 10.0, 1.0)) - 305.0447927307) / 255.0, 0.0, 1.0)
	var balance := Vector3(1.0, 0.9965, 0.9806) / rgb.max(Vector3.ONE * 0.01)
	material.set_shader_parameter("reference_white_balance", balance / balance.y)
	# Source HDR bloom cannot be copied into an LDR screen shader directly.
	material.set_shader_parameter("bloom_strength", float(values["Settings.BloomIntensity"].x) * 0.035)
	material.set_shader_parameter("reference_bloom_threshold", float(profile.bloom_threshold) + 0.50)
	material.set_shader_parameter("vignette_strength", float(profile.vignette) * 0.65)
	material.set_shader_parameter("reference_exposure", pow(2.0, float(profile.exposure_bias) * 0.35))
	material.set_shader_parameter("blur_strength", 1.0)
