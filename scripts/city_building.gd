extends Node3D
## Keep the ronin readable behind dense facades without removing their colliders.

var _meshes: Array[MeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []
var _original_modes: Array[int] = []
var _window_glows: Array[ShaderMaterial] = []
var _bounds := AABB()
var _opacity := 1.0
var _player: Node3D
var accent := Color.WHITE
var frontage: Node3D


func _ready() -> void:
	if not _player:
		_player = get_parent().get_node("Player")
	for child in find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var bounds: AABB = (global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		_bounds = bounds if _meshes.is_empty() else _bounds.merge(bounds)
		_meshes.append(mesh)
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var material := source.duplicate() as StandardMaterial3D
			material.albedo_color *= accent
			mesh.set_surface_override_material(surface, material)
			_materials.append(material)
			_original_modes.append(material.transparency)
			if material.albedo_texture != null:
				var mask_path := material.albedo_texture.resource_path.replace("_cl.png", "_mk.png")
				var city_atlas := "/EnvBdg_City_A/" in mask_path or "/EnvBdg_City_B/" in mask_path
				if city_atlas and mask_path != material.albedo_texture.resource_path and ResourceLoader.exists(mask_path):
					var glow := ShaderMaterial.new()
					glow.shader = preload("res://assets/shaders/city_window_glow.gdshader")
					glow.set_shader_parameter("window_mask", load(mask_path))
					glow.set_shader_parameter("facade", material.albedo_texture)
					material.next_pass = glow
					_window_glows.append(glow)


func _process(delta: float) -> void:
	var elevation := sin((WorldClock.hour - 6.0) * PI / 12.0)
	var night := 1.0 - smoothstep(-0.04, 0.18, elevation)
	for glow in _window_glows:
		glow.set_shader_parameter("night_amount", night * 0.85)
		glow.set_shader_parameter("visibility", _opacity if _opacity > 0.995 else 0.0)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var target := _player.global_position + Vector3.UP * 0.85
	var hidden := _bounds.grow(0.15).intersects_segment(to_local(camera.global_position), to_local(target)) != null
	var next := lerpf(_opacity, 0.16 if hidden else 1.0, 1.0 - exp(-12.0 * delta))
	if absf(next - _opacity) < 0.001 and not hidden:
		next = 1.0
	if is_equal_approx(next, _opacity):
		return
	_opacity = next
	if frontage:
		frontage.visible = _opacity > 0.5
	for index in _materials.size():
		var material := _materials[index]
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if _opacity < 0.995 else _original_modes[index]
		material.albedo_color.a = _opacity
