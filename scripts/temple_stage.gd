extends Node3D

const TITLES := ["The Ordinary Boy", "Authority of Sloth", "Breaking Point", "Unending Despair"]
const COLORS := [Color("ffb75e"), Color("bb64ff"), Color("ff383e"), Color("fa3889")]
@onready var boss = $"../Enemies/AshWraith"
@onready var player = $"../Player"
@onready var camera: Camera3D = $"../CameraRig/Camera3D"
@onready var interface: CanvasLayer = $"../Interface"
@onready var normal_fov := camera.fov
var phase := 0
var screen := ColorRect.new()
var post := ShaderMaterial.new()
var banner: TextureRect
var zoom: Tween
var time_left := 0.0
var old_speed := 1.0
var flash := 0.0
var ending := false


func _ready() -> void:
	post.shader = preload("res://assets/shaders/temple_impact.gdshader")
	screen.material = post
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(screen)
	interface.move_child(screen, 0)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.hide()
	boss.phase_changed.connect(_change_phase)
	boss.impact.connect(_impact)
	player.perfect_dodge.connect(func(): _impact(player.global_position, true))
	player.perfect_parry.connect(func(): _impact(player.global_position, true))


func cut_in(title: String, duration := 0.8) -> void:
	if is_instance_valid(banner):
		banner.queue_free()
	banner = TextureRect.new()
	var strip := AtlasTexture.new()
	strip.atlas = preload("res://assets/characters/subaru_portrait.png")
	strip.region = Rect2(0, phase * 256 + 4, 1536, 248)
	banner.texture = strip
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(banner)
	var view := get_viewport().get_visible_rect().size
	banner.size = Vector2(view.x, minf(view.y * 0.23, view.x / 6.0))
	banner.position = Vector2(-view.x, view.y * 0.06)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", int(view.y * 0.037))
	label.add_theme_constant_override("outline_size", 8)
	label.modulate = COLORS[phase].lightened(0.35)
	banner.add_child(label)
	label.position = Vector2(view.x * 0.035, banner.size.y * 0.59)
	var slide := banner.create_tween()
	slide.tween_property(banner, "position:x", 0.0, 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	slide.tween_interval(duration)
	slide.tween_property(banner, "position:x", view.x, 0.18).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	slide.tween_callback(banner.queue_free)


func _change_phase(index: int) -> void:
	phase = index
	post.set_shader_parameter("tint", COLORS[phase])
	post.set_shader_parameter("pressure", phase * 0.22)
	cut_in(TITLES[phase])
	if phase == 0:
		return
	screen.show()
	if phase == 1:
		boss.sound_played.emit(preload("res://assets/audio/subaru/shamak.ogg"))
	elif phase == 3:
		boss.sound_played.emit(preload("res://assets/audio/subaru/heart.ogg"))
	var bowls := $"../Room/Braziers".get_children()
	for i in bowls.size():
		var flame: MeshInstance3D = bowls[i].get_node("Flames")
		var light: OmniLight3D = bowls[i].get_node("Firelight")
		flame.material_override = flame.mesh.material.duplicate()
		flame.material_override.set_shader_parameter("cursed", 1.0)
		light.light_color = Color("b256ff")
		if i < phase - 1:
			flame.hide()
			light.hide()
	create_tween().tween_property($"../Sun", "light_color", COLORS[phase].lightened(0.33), 1.0)
	if not has_node("Rifts"):
		_build_arena()
	$Rifts.material_override.set_shader_parameter("tint", COLORS[phase])
	$Rifts.material_override.set_shader_parameter("strength", 0.3 + 0.2 * phase)
	$Ash.gravity = Vector3.UP * phase * 0.45
	$Ash.color = COLORS[phase].lightened(0.4)
	$Watchers.visible = phase >= 2
	$Hands.visible = phase >= 3


func _build_arena() -> void:
	var floor_fx := MeshInstance3D.new()
	floor_fx.name = "Rifts"
	var plane := PlaneMesh.new()
	plane.size = Vector2(27, 23)
	floor_fx.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/temple_rifts.gdshader")
	floor_fx.material_override = mat
	floor_fx.position.y = 0.045
	floor_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_fx)
	var ash := CPUParticles3D.new()
	ash.name = "Ash"
	ash.amount = 45 if OS.has_feature("web") else 165
	ash.lifetime = 4.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(13, 0.1, 11)
	ash.direction = Vector3.UP
	ash.initial_velocity_min = 0.2
	ash.initial_velocity_max = 1.0
	var fleck := BoxMesh.new()
	fleck.size = Vector3(0.04, 0.065, 0.035)
	fleck.material = player._glow_material(Color.WHITE)
	fleck.material.vertex_color_use_as_albedo = true
	ash.mesh = fleck
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ash)
	for group in ["Watchers", "Hands"]:
		var wall := Node3D.new()
		wall.name = group
		add_child(wall)
		for i in 8:
			var left := i % 2 == 0
			var pos := Vector3(-11.8 if left else 11.8, 1.8 + i%3, -7 + (i/2)*5)
			var item := Sprite3D.new()
			item.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.flip_h = not left
			if group == "Watchers":
				item.texture = boss.MAGIC
				item.hframes = 4
				item.vframes = 4
				item.frame = 2
				item.scale.y = 0.38
				item.pixel_size = 0.013
			else:
				item.texture = preload("res://assets/characters/invisible_providence.png")
				item.pixel_size = 0.024
				pos.y -= 1.2
			wall.add_child(item)
			item.position = pos
			var crawl := item.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			crawl.tween_property(item, "position", pos + Vector3(1.3 if left else -1.3, 0.55, 0), 1.3 + i * 0.2)
			crawl.tween_property(item, "position", pos, 1.5)


func zoom_to(fov: float, seconds: float) -> void:
	if zoom:
		zoom.kill()
	zoom = create_tween().set_trans(Tween.TRANS_SINE)
	zoom.tween_property(camera, "fov", fov, 0.24)
	zoom.tween_interval(seconds)
	zoom.tween_property(camera, "fov", normal_fov, 0.32)


func _impact(at: Vector3, dodge := false) -> void:
	if ending or time_left > 0.0 or flash > 0.2:
		return
	screen.show()
	flash = 0.58 if dodge else 0.8
	post.set_shader_parameter("focus", camera.unproject_position(at) / get_viewport().get_visible_rect().size)
	old_speed = Engine.time_scale
	Engine.time_scale = old_speed * (0.35 if dodge else 0.08)
	time_left = 0.28 if dodge else 0.065
	if dodge:
		zoom_to(normal_fov - 3.0, 0.08)


func _process(delta: float) -> void:
	if time_left > 0.0:
		time_left -= delta / maxf(Engine.time_scale, 0.001)
		if time_left <= 0.0:
			Engine.time_scale = old_speed
	if flash > 0.0:
		flash = move_toward(flash, 0.0, delta * 5.0)
		post.set_shader_parameter("flash", flash)
		if flash == 0.0 and phase == 0 and not ending:
			screen.hide()


func _exit_tree() -> void:
	if time_left > 0.0:
		Engine.time_scale = old_speed


func finale() -> void:
	ending = true
	phase = 3
	if zoom:
		zoom.kill()
	if time_left <= 0.0:
		old_speed = Engine.time_scale
	time_left = 0.8
	Engine.time_scale = old_speed * 0.25
	flash = 0.0
	screen.show()
	post.set_shader_parameter("focus", Vector2(0.5, 0.53))
	post.set_shader_parameter("flash", 0.0)
	post.set_shader_parameter("tint", COLORS[3])
	var rig: Node3D = camera.get_parent()
	var center: Vector3 = boss.global_position + Vector3.UP * 1.1
	var shot := create_tween().set_parallel().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	shot.tween_property(rig, "global_position", center, 0.95)
	shot.tween_property(camera, "fov", 10.5, 1.25)
	shot.tween_method(func(v: float): post.set_shader_parameter("grey", v), 0.0, 0.87, 0.85)
	shot.tween_method(func(v: float): post.set_shader_parameter("pressure", v), 0.5, 0.95, 1.3)
	boss.sound_played.emit(preload("res://assets/audio/subaru/heart.ogg"))
	await get_tree().create_timer(0.85, false, false, true).timeout
	cut_in("Return by Death", 0.85)
	boss.sound_played.emit(preload("res://assets/audio/subaru/clock.ogg"))
	await get_tree().create_timer(0.95, false).timeout
	boss._power(boss.Power.RETURN, center)
	var claw: Sprite3D = boss._effect(self, center + Vector3.UP * 0.4, boss.MAGIC, boss.Magic.GRIP, 3.8)
	claw.render_priority = 4
	claw.frame = 13
	claw.modulate.a = 0.0
	var crush := claw.create_tween()
	crush.tween_property(claw, "modulate:a", 0.82, 0.48)
	crush.tween_callback(claw.set_frame.bind(14))
	crush.tween_callback(boss.sound_played.emit.bind(preload("res://assets/audio/subaru/shatter.ogg")))
	crush.tween_method(func(v: float): post.set_shader_parameter("fracture", v), 0.0, 1.0, 0.16)
	crush.tween_callback(claw.set_frame.bind(15))
	crush.tween_property(claw, "modulate:a", 0.0, 0.42)
	crush.tween_callback(claw.queue_free)
	await get_tree().create_timer(1.48, false).timeout
