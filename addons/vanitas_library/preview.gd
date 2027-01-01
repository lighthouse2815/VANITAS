@tool
extends SubViewportContainer

var viewport := SubViewport.new()
var camera := Camera3D.new()
var pivot := Node3D.new()
var model: Node3D
var sprite := AnimatedSprite2D.new()


func _ready() -> void:
	stretch = true
	size_flags_vertical = SIZE_EXPAND_FILL
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	add_child(viewport)
	viewport.add_child(camera)
	viewport.add_child(pivot)
	viewport.add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.size_changed.connect(_fit_sprite)
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.rotation_degrees = Vector3(-45, 30, 0)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("dce6ff")
	camera.environment.ambient_light_energy = 0.8
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 5
	camera.size = 2.4
	tooltip_text = "Kéo ngang để xoay · Cuộn để thu phóng"
	hide()


func clear() -> void:
	sprite.stop()
	sprite.sprite_frames = null
	if is_instance_valid(model):
		model.free()
	hide()


func display(path: String) -> bool:
	var scene := load(path) as PackedScene
	if not scene:
		return false
	model = scene.instantiate() as Node3D
	if not model:
		return false
	pivot.transform = Transform3D.IDENTITY
	if model is AnimatedSprite3D:
		sprite.sprite_frames = model.sprite_frames
		sprite.play(model.animation)
		model.free()
		show()
		_fit_sprite()
		return true
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var local_textures := {}
	for mesh: MeshInstance3D in meshes:
		var overrides: Array[Material] = []
		for i in mesh.mesh.get_surface_count():
			overrides.append(_local_material(mesh.get_active_material(i), local_textures))
		mesh.material_override = null
		for i in overrides.size():
			mesh.set_surface_override_material(i, overrides[i])
	pivot.add_child(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in meshes:
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_surface() else box
	if not bounds.has_surface():
		clear()
		return false
	model.position -= bounds.get_center()
	pivot.scale = Vector3.ONE * (1.8 / bounds.get_longest_axis_size())
	pivot.rotation_degrees = Vector3(18, 50, 0)
	camera.size = 2.4
	show()
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotate_y(event.relative.x * 0.012)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(0.3, camera.size * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(8.0, camera.size * 1.1)



func _fit_sprite() -> void:
	if not sprite.sprite_frames: return
	var size_px := Vector2(viewport.size)
	sprite.position = size_px * 0.5
	var extent := Vector2.ZERO
	for i in sprite.sprite_frames.get_frame_count(sprite.animation):
		var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, i)
		if frame: extent = extent.max(frame.get_size())
	if extent.x > 0 and extent.y > 0:
		sprite.scale = Vector2.ONE * minf(size_px.x / extent.x, size_px.y / extent.y) * 0.85


# Godot marks imported textures for 3D compression on first draw. Keep the
# inspector preview independent of the project's import settings.
func _local_material(original: Material, cache: Dictionary) -> Material:
	if original == null: return null
	var copy := original.duplicate() as Material
	for property in copy.get_property_list():
		if property.type != TYPE_OBJECT: continue
		var texture := copy.get(property.name) as CompressedTexture2D
		if not texture: continue
		if not cache.has(texture):
			var image := texture.get_image()
			if image: cache[texture] = ImageTexture.create_from_image(image)
		if cache.has(texture): copy.set(property.name, cache[texture])
	return copy
