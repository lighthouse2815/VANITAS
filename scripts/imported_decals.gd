extends Node3D
## Source decal boxes projected onto scene depth, including Compatibility rendering.

const SHADER := preload("res://assets/shaders/imported_decal.gdshader")


func build(world: Node3D) -> void:
	var materials: Dictionary = {}
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	for spec: Dictionary in world.data.get("decals", []):
		var key := str(spec.get("texture", "shadow")) + ":" + str(spec.get("phase", 0))
		if not materials.has(key):
			var material := ShaderMaterial.new()
			material.shader = SHADER
			if spec.has("texture"):
				material.set_shader_parameter("decal_texture", load(str(spec.texture)))
			material.set_shader_parameter("shadow", bool(spec.get("shadow", false)))
			material.set_shader_parameter("shadow_map", "ShadowDecal_" in str(spec.source) and not spec.get("shadow", false))
			material.set_shader_parameter("phase", int(spec.get("phase", 0)))
			world.daylight_materials.append(material)
			materials[key] = material
		var visual := MeshInstance3D.new()
		visual.name = "Decal%d" % int(spec.node)
		visual.mesh = box
		visual.material_override = materials[key]
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var size: Dictionary = spec.size
		var extent := Vector3(float(size.X), float(size.Z), float(size.Y)) * 0.01
		visual.transform = world.component_transform(int(spec.node)) * Transform3D(Basis.from_scale(extent), Vector3.ZERO)
		add_child(visual)
