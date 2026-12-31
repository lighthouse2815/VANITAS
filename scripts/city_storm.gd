extends DirectionalLight3D
## Outdoor lightning and storm ambience for New Delsta.

@onready var rain: AudioStreamPlayer = $Rain
@onready var thunder: AudioStreamPlayer = $Thunder
var next_flash := 0.0
var thunder_delay := -1.0


func _ready() -> void:
	rain.stream = _storm_sound(false)
	thunder.stream = _storm_sound(true)
	next_flash = randf_range(5.0, 12.0)


func update_storm(delta: float, strength: float, indoors: bool, lightning: bool) -> void:
	visible = not indoors
	var shelter := 0.22 if indoors else 1.0
	rain.volume_linear = strength * shelter * 0.42
	thunder.volume_linear = shelter * 0.78
	if strength > 0.0 and not rain.playing:
		rain.play()
	elif strength == 0.0 and rain.playing:
		rain.stop()

	light_energy = move_toward(light_energy, 0.0, delta * 8.0)
	if thunder_delay >= 0.0:
		thunder_delay -= delta
		if thunder_delay < 0.0:
			thunder.pitch_scale = randf_range(0.85, 1.12)
			thunder.play()
	if not lightning or strength < 0.85 or WorldClock.paused:
		return
	next_flash -= delta
	if next_flash <= 0.0:
		next_flash = randf_range(11.0, 24.0)
		thunder_delay = randf_range(0.8, 3.2)
		light_energy = remap(thunder_delay, 0.8, 3.2, 2.1, 0.85)


# Build short PCM buffers once. Rain mixes a soft hiss with resonant droplets,
# while thunder uses low-frequency noise with a sharp attack and a long tail.
func _storm_sound(rumble: bool) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var frames := sound.mix_rate * (5 if rumble else 7)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	var low := 0.0
	var deep := 0.0
	var drop := 0.0
	var frequency := 0.0
	var phase := 0.0
	for i in frames:
		var noise := rng.randf_range(-1.0, 1.0)
		var sample: float
		if rumble:
			var t := float(i) / sound.mix_rate
			low += 0.055 * (noise - low)
			deep += 0.025 * (low - deep)
			var envelope := smoothstep(0.0, 0.035, t) * exp(-0.94 * t)
			sample = (deep * 5.5 + low * exp(-5.0 * t)) * envelope * (1.0 + 0.25 * sin(13.0 * t))
		else:
			low += 0.32 * (noise - low)
			if rng.randf() < 0.003:
				drop = rng.randf_range(0.06, 0.3)
				frequency = rng.randf_range(0.24, 1.1)
			phase += frequency
			drop *= 0.992
			sample = 0.26 * low + 0.045 * noise + drop * sin(phase)
		pcm.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767))
	sound.data = pcm
	if not rumble:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = frames
	return sound
