extends SceneTree
## Rebuild the editable atmosphere scene using native Godot resources.

const BOKEH := preload("res://assets/octopath/Effect/Resource/Textures/FxTX_Bokeh_B.png")


func _initialize() -> void:
	call_deferred("build")


func particles(parent: Node3D, name: String, amount: int, lifetime: float, extents: Vector3, minimum: float, maximum: float, position: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = BOKEH
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = material
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)])
	var field := CPUParticles3D.new()
	field.name = name
	field.position = position
	field.amount = amount
	field.lifetime = lifetime
	field.preprocess = lifetime
	field.local_coords = false
	field.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	field.emission_box_extents = extents
	field.direction = Vector3(0.8, 0.25, -0.2)
	field.spread = 100.0
	field.gravity = Vector3(0.003, 0.005, -0.002)
	field.initial_velocity_min = 0.025
	field.initial_velocity_max = 0.10
	field.scale_amount_min = minimum
	field.scale_amount_max = maximum
	field.color_ramp = fade
	field.mesh = mesh
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(field)
	field.owner = parent


func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://art_source/proposals/"):
		quit(1)
		return
	var atmosphere := Node3D.new()
	atmosphere.name = "CityAtmosphere"
	atmosphere.set_script(load("res://scripts/city_atmosphere.gd"))
	particles(atmosphere, "Dust", 160, 16.0, Vector3(8, 2.6, 5), 0.030, 0.075, Vector3(0, 2.8, 6))
	particles(atmosphere, "DistantDust", 110, 22.0, Vector3(18, 6, 9), 0.018, 0.045, Vector3(0, 4, -7))
	particles(atmosphere, "ForegroundBokeh", 18, 14.0, Vector3(9, 4, 2), 0.10, 0.20, Vector3(0, 2.5, 17))
	var shafts := Node3D.new()
	shafts.name = "Sunshafts"
	atmosphere.add_child(shafts)
	shafts.owner = atmosphere
	var shaft_material := ShaderMaterial.new()
	shaft_material.shader = load("res://assets/shaders/city_light_shafts.gdshader")
	shaft_material.set_shader_parameter("shaft_mask", load("res://assets/octopath/Environment/Resource/Sky/Texture/T_GodRay_Mask01.png"))
	for entry in [[Vector3(-15, 0.2, 0), 3.4, 16.0], [Vector3(-7, 0.2, -5), 2.4, 18.0], [Vector3(15, 0.2, 3), 4.5, 16.0], [Vector3(20, 0.2, -8), 2.8, 18.0], [Vector3(-19, 0.2, 36), 3.3, 14.0], [Vector3(12, 0.2, 29), 2.6, 16.0]]:
		var beam := MeshInstance3D.new()
		beam.name = "Sunshaft" + str(shafts.get_child_count())
		var quad := QuadMesh.new()
		quad.size = Vector2(entry[1], entry[2])
		beam.mesh = quad
		beam.material_override = shaft_material
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.set_meta("ground", entry[0])
		beam.position = entry[0] + Vector3.UP * float(entry[2]) * 0.5
		shafts.add_child(beam)
		beam.owner = atmosphere
	var haze := Node3D.new()
	haze.name = "BackgroundHaze"
	atmosphere.add_child(haze)
	haze.owner = atmosphere
	var haze_material := ShaderMaterial.new()
	haze_material.shader = load("res://assets/shaders/city_background_haze.gdshader")
	haze_material.set_shader_parameter("cloud_tex", load("res://assets/octopath/Environment/Resource/Sky/Texture/T_Noise_Cloud.png"))
	for p in [Vector3(0, 20, -55), Vector3(0, 30, -82)]:
		var sheet := MeshInstance3D.new()
		sheet.name = "ValleyMist" + str(haze.get_child_count())
		var quad := QuadMesh.new()
		quad.size = Vector2(170, 28)
		sheet.mesh = quad
		sheet.material_override = haze_material
		sheet.position = p
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		haze.add_child(sheet)
		sheet.owner = atmosphere
	var packed := PackedScene.new()
	var error := packed.pack(atmosphere)
	if error == OK:
		error = ResourceSaver.save(packed, args[0])
	atmosphere.free()
	print("Atmosphere scene saved: ", error_string(error))
	quit(error)
