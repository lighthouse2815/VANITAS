extends Node3D

var bird: AudioStreamWAV
var cricket: AudioStreamWAV
var next_call := 1.0
var wildlife := AudioStreamPlayer3D.new()
var step := AudioStreamPlayer3D.new()


func _ready() -> void:
	bird = _sound("bird", 0.68)
	cricket = _sound("cricket", 1.32)
	step.stream = _sound("step", 0.19)
	for source in [wildlife, step]:
		source.unit_size = 26.0
		source.max_distance = 65.0
		add_child(source)


func footfall(point: Vector3, wetness: float) -> void:
	if wetness < 0.04:
		return
	step.position = point
	step.volume_linear = 0.68 * sqrt(wetness)
	step.pitch_scale = randf_range(0.88, 1.12)
	step.play()


func ambience(delta: float, point: Vector3, rain: float, indoors: bool) -> void:
	if indoors or rain > 0.75:
		wildlife.stop()
		return
	wildlife.volume_linear = 0.32 * (1.0 - rain)
	next_call -= delta
	if next_call > 0.0:
		return
	var day := WorldClock.hour >= 5.5 and WorldClock.hour < 18.5
	wildlife.stream = bird if day else cricket
	wildlife.position = point + Vector3(randf_range(-5, 5), 4 if day else 0.3, randf_range(-12, 12))
	wildlife.pitch_scale = randf_range(0.85, 1.16)
	wildlife.play()
	next_call = randf_range(4, 12) if day else randf_range(2, 5)


# Short non-musical calls and a wet impact, synthesised once on map load.
func _sound(kind: String, duration: float) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(2 * int(duration * sound.mix_rate))
	var phase := 0.0
	var low := 0.0
	var rng := RandomNumberGenerator.new()
	for i in pcm.size() / 2:
		var t := float(i) / sound.mix_rate
		var sample := 0.0
		match kind:
			"bird":
				var chirp := fmod(t, 0.34)
				phase += TAU * (2100 + 950 * sin(chirp * 22.0) + 380 * t) / sound.mix_rate
				sample = sin(phase) * smoothstep(0, 0.03, chirp) * (1.0 - smoothstep(0.08, 0.21, chirp)) * 0.26
			"cricket":
				var pulse := fmod(t, 0.33)
				if pulse < 0.18:
					sample = sin(TAU * 4250 * t) * pow(sin(PI * pulse / 0.045), 2.0) * 0.13
			"step":
				var noise := rng.randf_range(-1, 1)
				low += 0.14 * (noise - low)
				sample = (low + sin(620 * t) * 0.48) * exp(-35 * t)
				sample += noise * 0.32 * smoothstep(0.01, 0.035, t) * exp(-18 * t)
		pcm.encode_s16(i * 2, int(clampf(sample, -1, 1) * 32767))
	sound.data = pcm
	return sound
