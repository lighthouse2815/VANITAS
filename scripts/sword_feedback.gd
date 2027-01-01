extends Node

var swing := AudioStreamPlayer.new()
var impact := AudioStreamPlayer.new()
var glow := StandardMaterial3D.new()
var sparks := CPUParticles3D.new()
var shake: Tween
var _parry_slow := false
const STEEL_LIGHT := ["000000", "92dcff", "46ffe5", "b987ff", "ff9960", "ffda55"]
const STANCE_COLORS := [Color("ff632b"), Color("50baff"), Color("49efad")]
var edge := StandardMaterial3D.new()
var aura := OmniLight3D.new()
@onready var sweep: Node3D = get_parent().get_node("AttackPivot/Sweep")


func _ready() -> void:
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.emission_enabled = true
	sweep.get_node("Blade").material_override = edge
	sweep.get_node("Guard").hide()
	sweep.get_node("Grip").hide()
	aura.position = Vector3(0, 0.1, -1.25)
	sweep.add_child(aura)
	swing.stream = _sound(false)
	impact.stream = _sound(true)
	add_child(swing)
	add_child(impact)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.025, 0.13, 0.025)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffcb67")
	streak.material = glow
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 20
	sparks.lifetime = 0.24
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 155
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 5.5
	sparks.particle_flag_align_y = true
	sparks.mesh = streak
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)


func slash(heavy: bool, level: int, stance: int) -> void:
	var rank: int = GameMenu.supplies.temper
	sweep.show()
	var color: Color = STANCE_COLORS[stance]
	if rank > 0:
		color = color.lerp(Color(STEEL_LIGHT[rank]), 0.35)
	var power := (level - 1) * 0.15 + rank * 0.35
	edge.albedo_color = color.lightened(0.3)
	edge.emission = color
	edge.emission_energy_multiplier = 0.45 + power
	aura.light_color = color
	aura.omni_range = 1.8 + power
	aura.light_energy = (0.6 + power) * (1.5 if heavy else 1.0)
	create_tween().tween_property(aura, "light_energy", 0.0, 0.14).set_delay(0.2)
	glow.albedo_color = color.lightened(0.25)
	swing.pitch_scale = 0.76 if heavy else randf_range(0.94, 1.1)
	swing.play()


func execution_arc() -> void:
	# Vệt chém trả chỉ là hiệu ứng, không tạo thêm hitbox.
	var arc := sweep.get_parent().get_node("Trail").duplicate() as MeshInstance3D
	get_parent().add_child(arc)
	arc.global_transform = sweep.get_parent_node_3d().global_transform
	arc.show()
	arc.rotation.y += 0.55
	arc.rotation.z = -0.48
	arc.scale = Vector3.ONE * 0.7
	var cut := arc.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	cut.tween_property(arc, "rotation:y", -1.1, 0.14).as_relative()
	cut.tween_property(arc, "scale", Vector3.ONE * 1.4, 0.14)
	cut.chain().tween_callback(arc.queue_free)


func strike(target: Node3D, heavy: bool) -> void:
	var actor := get_parent() as CharacterBody3D
	sparks.global_position = target.global_position.lerp(actor.global_position, 0.28) + Vector3.UP
	sparks.restart()
	impact.pitch_scale = 0.82 if heavy else randf_range(0.95, 1.1)
	impact.play()
	var camera := get_viewport().get_camera_3d()
	if camera and GameMenu.camera_shake:
		if shake:
			shake.kill()
		var kick := 0.1 if heavy else 0.045
		shake = create_tween()
		shake.tween_property(camera, "h_offset", kick, 0.025)
		shake.tween_property(camera, "h_offset", -kick * 0.55, 0.035)
		shake.tween_property(camera, "h_offset", 0.0, 0.065)
	# Freeze only combatants. Keep the clock, other enemies and menu independent.
	for body: Node in [actor, target]:
		if not body.is_physics_processing():
			continue
		body.set_physics_process(false)
		var animation := body.get_node_or_null("AttackAnimation") as AnimationPlayer
		if animation:
			animation.speed_scale = 0.0
		var delay := get_tree().create_timer(0.075 if heavy else 0.045, false)
		delay.timeout.connect(body.set_physics_process.bind(true))
		if animation:
			delay.timeout.connect(animation.set.bind("speed_scale", 1.0))


func _sound(hit: bool) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(2 * int(sound.mix_rate * 0.34))
	var low := 0.0
	var rng := RandomNumberGenerator.new()
	for i in pcm.size() / 2:
		var t := float(i) / sound.mix_rate
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * (0.12 + 0.28 * sin(PI * t / 0.34))
		var sample := low * 0.52 * exp(-420 * (t - 0.12) * (t - 0.12))
		if hit:
			sample = noise * 0.45 * exp(-62 * t) + 0.31 * sin(690 * t) * exp(-28 * t)
			sample += (sin(9320 * t) + sin(15400 * t)) * 0.11 * exp(-15 * t)
		pcm.encode_s16(i * 2, int(clampf(sample, -1, 1) * 32767))
	sound.data = pcm
	return sound


func slow_parry() -> void:
	if Engine.time_scale != 1.0:
		return
	_parry_slow = true
	Engine.time_scale = 0.35
	get_tree().create_timer(0.28, false, false, true).timeout.connect(_restore_speed)


func _restore_speed() -> void:
	if _parry_slow and is_equal_approx(Engine.time_scale, 0.35):
		Engine.time_scale = 1.0
	_parry_slow = false


func _exit_tree() -> void:
	_restore_speed()
