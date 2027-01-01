extends Node3D

@export_enum("A","B","C","water") var area: String = "A"
@export var night := false

const DIR = "res://assets/octopath1/restoration/"
const LIB = "res://assets/octopath1/"
var world := preload("res://scripts/octopath_map.gd").new()
var camera := Camera3D.new()
var elapsed := 0.0
var focus := Vector3(-21, 4, -8)
var distance := 23.0
var yaw := PI

func water(name: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("flow.gdshader")
	var texture := "Test/Iizuka/Assets/Textures/T_WaterNormal.png"
	if "Ocean" in name:
		texture = "Map/Resource/Environment/Lake/Textures/T_SmallWaves_N.png"
	elif "WaterFall" in name:
		texture = "Effect/Resource/Textures/FxTX_Env_wavenml_A.png"
		mat.set_shader_parameter("speed", Vector2(0,-0.67))
		mat.set_shader_parameter("waterfall", true)
	elif "Mudwater" in name:
		mat.set_shader_parameter("shallow", Color("89704b"))
	var directions := {
		"FxMI_Env_waterFlow_A": Vector2(0.04, 0.0),
		"FxM_Env_waterFlow_B": Vector2(0.0, -0.06),
		"FxM_Env_waterFlow_C": Vector2(-0.035, 0.024),
		"FxM_Env_waterFlow_D": Vector2(0.05, -0.035),
	}
	if directions.has(name):
		mat.set_shader_parameter("speed", directions[name])
	mat.set_shader_parameter("ripples", load(LIB + texture))
	return mat

func _ready():
	add_child(world)
	var args := OS.get_cmdline_user_args()
	if area == "B": focus = Vector3(-4,7,-4)
	if area == "C":
		focus = Vector3(21,5,47)
		distance = 28
	night = night or "--night" in args
	if area == "water":
		yaw = 0.0
		var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(LIB+"recovered_models/manifest.json"))
		var index := 0
		for item in manifest:
			var key: String = item.missing_materials[0].material
			if not "water" in key.to_lower(): continue
			var model = load(LIB + item.file).instantiate()
			world.add_child(model)
			var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
			mesh.material_override = water(key)
			var box := mesh.global_transform * mesh.get_aabb()
			model.scale *= 4.5 / box.get_longest_axis_size()
			model.position = Vector3((index/3-1)*5,0,(index%3-1)*5) - (mesh.global_transform * mesh.get_aabb()).get_center()
			index += 1
		focus = Vector3.ZERO
		distance = 19
	else:
		if not await world.load_map(DIR+area+"/map.json",false):
			get_tree().quit(1)
			return
		for sheet in world.data.atmosphere:
			add_atmosphere(sheet)
		for item in world.data.actors:
			var actor := load(item.scene).instantiate() as AnimatedSprite3D
			world.add_child(actor)
			var pose := world.component_transform(int(item.node))
			actor.position = pose.origin
			actor.scale = pose.basis.get_scale()
			actor.speed_scale = item.rate
			actor.play()
		for item in world.data.lights:
			var lamp := OmniLight3D.new()
			world.add_child(lamp)
			lamp.position = world.component_transform(int(item.node)).origin
			var rgb := str(item.color).split(",")
			lamp.light_color = Color8(int(rgb[0]),int(rgb[1]),int(rgb[2]))
			lamp.light_energy = clampf(sqrt(item.intensity) * 0.28,0.2,5.0)
			lamp.omni_range = item.radius
		for mesh in world.find_children("*","MeshInstance3D",true,false):
			if "OceanWater" in mesh.name or "OceanWater" in mesh.get_parent().name:
				mesh.material_override = water("Ocean")
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	sky.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("adc6c5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8e5f3")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.002
	world.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-32,0)
	sun.light_color = Color("ffebcb")
	sun.light_energy = 0.74
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 100
	if night:
		env.background_color = Color("253149")
		env.fog_light_color = env.background_color
		env.ambient_light_color = Color("849cca")
		env.ambient_light_energy = 0.32
		sun.light_color = Color("8badf6")
		sun.light_energy = 0.24
	world.add_child(sun)
	world.add_child(camera)
	camera.fov = 39
	if "--capture" in args:
		for i in 10: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := "user://ot1_" + area + ("_night" if night else "") + ".png"
		get_tree().quit(get_viewport().get_texture().get_image().save_png(file))

func _process(delta):
	if not camera.is_inside_tree(): return
	elapsed += delta
	if Input.is_key_pressed(KEY_ESCAPE): get_tree().quit()
	yaw += delta*(float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q)))
	var axis := Basis(Vector3.UP,yaw)
	focus += axis * Vector3(float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)),0,float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D))) * delta * 10
	camera.position = focus + axis * Vector3(0.83,0.61,0)*distance
	camera.look_at(focus)
	for tree in world.tree_bases:
		tree.basis = Basis(Vector3.RIGHT,0.012*sin(elapsed*1.7+tree.position.x*0.4)) * world.tree_bases[tree]

func _input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: distance = max(4.,distance*0.9)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = min(110.,distance*1.1)

func add_atmosphere(sheet: Dictionary) -> void:
	const ENV = "Map/Resource/Environment/"
	var p: Dictionary = sheet.params
	var mat := ShaderMaterial.new()
	mat.shader = preload("atmosphere.gdshader")
	var model_path := ENV + "Godray/SM_GodRay_Plane.gltf"
	var noise_path := ENV + "Godray/T_TilingNoise02_M.png"
	if sheet.fog:
		model_path = "recovered_models/" + ENV + "FogSheet/SM_FogSheet_Plane.gltf"
		noise_path = ENV + "FogWind/Textures/T_TilingNoise03.png"
	else:
		# Source beam is 1 cm long and 0.01 cm wide before vertex displacement.
		mat.set_shader_parameter("beam_size", Vector2(p.length, p.width * 100.0))
		mat.set_shader_parameter("mask_map", load(LIB + ENV + "Godray/" + p.mask + ".png"))
	mat.set_shader_parameter("beam", not sheet.fog)
	mat.set_shader_parameter("noise_map", load(LIB + noise_path))
	mat.set_shader_parameter("tint", Vector3(p.color[0], p.color[1], p.color[2]))
	mat.set_shader_parameter("opacity", p.get("maxopacity", p.get("brightness", 1.0)) * (0.03 if night else 0.12))
	mat.set_shader_parameter("fade", p.fadedistance * 0.01)
	mat.set_shader_parameter("softness", p.get("depthfadedistance", 100.0) * 0.01)
	mat.set_shader_parameter("tiling", p.get("noisesize", 1024.0) * 0.01)
	mat.set_shader_parameter("drift", p.get("panningspeed", 0.01))
	mat.set_shader_parameter("phase", p.get("random", 0.0))
	var model: Node3D = load(LIB + model_path).instantiate()
	world.add_child(model)
	model.transform = world.component_transform(int(sheet.node)) * model.transform
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = mat
		if not sheet.fog:
			mesh.extra_cull_margin = maxf(p.width, p.length) * 0.01
