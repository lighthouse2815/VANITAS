extends Node3D

const LIB = "res://assets/octopath1/"
@export var architecture := false
const BASE = preload("res://tools/octopath_material_templates/mesh_fx.gdshader")
const REFRACTION = preload("refraction.gdshader")
const PAGE_SIZE = 12
var variants: Dictionary
var keys := []
var gallery := Node3D.new()
var page := 0
var title := Label.new()

# Build the mesh at its original scale. Only the gallery normalizes the bounds.
static func build_variant(entry: Dictionary) -> Node3D:
	var p: Dictionary = entry.get("params", {})
	var mat := ShaderMaterial.new()
	match entry.mode:
		"particle_color":
			var gradient := Gradient.new()
			var colors := PackedColorArray()
			var offsets := PackedFloat32Array()
			for i in range(p.alpha.size()):
				var rgb := Color(p.rgb[0], p.rgb[1], p.rgb[2], p.alpha[i])
				colors.append(rgb)
				offsets.append(float(i) / (p.alpha.size() - 1))
			gradient.offsets = offsets
			gradient.colors = colors
			var curve := GradientTexture1D.new()
			curve.use_hdr = true
			curve.gradient = gradient
			mat.shader = preload("particle_color.gdshader")
			mat.set_shader_parameter("color_curve", curve)
			mat.set_shader_parameter("lifetime", p.lifetime)
			mat.set_shader_parameter("base_texture", load(LIB + p.BaseTexture))
		"refraction":
			mat.shader = REFRACTION
			mat.set_shader_parameter("normals", load(LIB + p.NormalTexture))
			mat.set_shader_parameter("opacity", load(LIB + p.RefractionTexAlpha))
			mat.set_shader_parameter("displacement", load(LIB + p.RefractionTexture))
			mat.set_shader_parameter("tile", Vector2(p.get("RefTexTill_U",1),p.get("RefTexTill_V",1)))
			mat.set_shader_parameter("speed", Vector2(p.get("RefTexSpd_X",0),p.get("RefTexSpd_Y",0)))
			mat.set_shader_parameter("mask_tile", Vector2(p.get("RefTexAlphaTill_U",1),p.get("RefTexAlphaTill_V",1)))
			mat.set_shader_parameter("strength", (p.RefLeap_B - p.RefLeap_A) * 0.08)
			mat.set_shader_parameter("power", p.RefTexAlphaPower)
		"mask", "subuv", "base":
			mat.shader = BASE
			var texture: String = p.BaseTexture
			if entry.mode == "mask": texture = p.OpacityTexture
			if entry.mode == "subuv": texture = p.BaseTextureSubUV
			mat.set_shader_parameter("base_texture", load(LIB + texture))
			if entry.mode == "base":
				mat.set_shader_parameter("tile", Vector2(p.get("BaseTexTill_U",1),p.get("BaseTexTill_V",1)))
				mat.set_shader_parameter("scroll", Vector2(p.get("BaseTexSpd_X",0),p.get("BaseTexSpd_Y",0)))
				mat.set_shader_parameter("base_turns", p.get("BaseTexRotAngle",0))
			var mask: String = p.get("OpacityTexture","")
			var use_mask: bool = entry.mode == "base" and not mask.is_empty() and "nullalpha" not in mask.to_lower()
			mat.set_shader_parameter("use_opacity_texture", use_mask)
			if use_mask:
				mat.set_shader_parameter("opacity_texture",load(LIB + mask))
				mat.set_shader_parameter("mask_turns",p.get("OpacityTexRotAngle",0))
				mat.set_shader_parameter("mask_tile",Vector2(p.get("OpacityTexTile_U",1),p.get("OpacityTexTile_V",1)))
				mat.set_shader_parameter("opacity_power",p.get("OpacityPower",1))
		"terrain_option", "roof_option", "black_option", "color_option":
			var part: Node3D = load(LIB + entry.mesh).instantiate()
			var surface: Material = load(LIB + entry.material)
			for child in part.find_children("*", "MeshInstance3D", true, false):
				child.material_override = surface
			return part
		_:
			return null
	var model: Node3D = load(LIB + entry.mesh).instantiate()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = mat
	return model

func _ready():
	var index := "coverage.json" if architecture else "fx.json"
	variants = JSON.parse_string(FileAccess.get_file_as_string(LIB + "restoration/" + index))
	for key in variants:
		var mode: String = variants[key].mode
		if (architecture and mode.ends_with("_option")) or (not architecture and mode != "unresolved"):
			keys.append(key)
	add_child(gallery)
	var camera := Camera3D.new()
	add_child(camera)
	if architecture:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, -35, 0)
		add_child(sun)
	camera.position.z = 20
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ccd8ea")
	camera.environment.ambient_light_energy = 0.7
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("0c1220")
	var backdrop := MeshInstance3D.new()
	backdrop.mesh = QuadMesh.new()
	backdrop.scale = Vector3(23,13,1)
	backdrop.position.z = -4
	var ground := StandardMaterial3D.new()
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.albedo_texture = preload("res://assets/octopath1/Map/Resource/BP/BP_MapEditor/BP_ME_Forest/Texture/MmeTX_Forest_Grd_Tile_A_cl.png")
	ground.uv1_scale = Vector3(5,3,1)
	ground.albedo_color = Color("32435c")
	backdrop.material_override = ground
	add_child(backdrop)
	add_child(title)
	title.position = Vector2(24,14)
	for i in range(ceili(keys.size()/float(PAGE_SIZE))):
		display(i)
		if "--capture" not in OS.get_cmdline_user_args(): return
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var result := get_viewport().get_texture().get_image().save_png("user://ot1_%s%d.png" % ["parts" if architecture else "fx",i+1])
		if result != OK:
			get_tree().quit(result)
			return
	get_tree().quit()

func display(index: int):
	var count := ceili(keys.size()/float(PAGE_SIZE))
	page = wrapi(index,0,count)
	title.text = "OCTOPATH I    /    %s     ·     %d / %d      ←  →" % ["VẬT LIỆU THAY THẾ" if architecture else "FX",page+1,count]
	for child in gallery.get_children():
		child.free()
	for i in range(PAGE_SIZE):
		var slot := page*PAGE_SIZE+i
		if slot >= keys.size(): break
		var model := build_variant(variants[keys[slot]])
		gallery.add_child(model)
		var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		model.rotation_degrees = Vector3(28,25,0)
		var box := mesh.global_transform * mesh.get_aabb()
		model.scale *= 2.9 / box.get_longest_axis_size()
		var center := Vector3((i%4-1.5)*5,4.28-floori(i/4.0)*3.9,0)
		model.position = center - (mesh.global_transform * mesh.get_aabb()).get_center()
		var label := Label3D.new()
		gallery.add_child(label)
		label.position = center + Vector3(0,-1.55,2)
		label.font_size = 30
		label.pixel_size = 0.007
		label.text = keys[slot].replace("__","\n").replace("FxMD_Btl_","").replace("FxMii_","")
		if architecture:
			var path: String = keys[slot]
			var group := path.get_slice("/", 4) if variants[path].mode == "terrain_option" else "Chi tiết"
			label.text = group + "\n" + path.get_file().get_basename().trim_prefix("KSMapEditorBP_").trim_prefix("MbdMD_Com_A_")
		label.modulate = Color("c1d6ed")

func _input(event):
	if event is InputEventKey and event.pressed and not keys.is_empty():
		match event.keycode:
			KEY_RIGHT: display(page+1)
			KEY_LEFT: display(page-1)
			KEY_ESCAPE: get_tree().quit()
