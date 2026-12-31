extends Node3D
## Bounded particle fields and world-space light cards for Compatibility.

@onready var player: Node3D = get_parent().get_node("Player")
@onready var sun: DirectionalLight3D = get_parent().get_node("Lighting/Sun")
@onready var dust: CPUParticles3D = $Dust
@onready var distant_dust: CPUParticles3D = $DistantDust
@onready var bokeh: CPUParticles3D = $ForegroundBokeh
@onready var beams: Node3D = $Sunshafts
@onready var haze: Node3D = $BackgroundHaze
var _lamps: Array[Node] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lamps = get_tree().get_nodes_in_group("city_lamps")


func _process(_delta: float) -> void:
	var elevation := sin((WorldClock.hour - 6.0) * PI / 12.0)
	var daylight := smoothstep(-0.12, 0.25, elevation)
	var local_light := 0.0
	for lamp: Node3D in _lamps:
		local_light = maxf(local_light, 1.0 - clampf(player.global_position.distance_to(lamp.global_position) / 6.0, 0.0, 1.0))
	var visibility := daylight * 0.48 + (1.0 - daylight) * (0.05 + local_light * 0.28)
	dust.global_position = player.global_position + Vector3(0, 2.8, -1.0)
	distant_dust.global_position = player.global_position + Vector3(0, 4.0, -14.0)
	bokeh.global_position = player.global_position + Vector3(0, 2.5, 10.0)
	dust.color = Color(1.0, 0.88, 0.65, visibility)
	distant_dust.color = Color(0.9, 0.94, 0.80, visibility * 0.65)
	bokeh.color = Color(1.0, 0.90, 0.72, visibility * 0.16)
	# Pause neither particles nor wind when the player pauses only WorldClock.
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var up := sun.global_basis.z.normalized()
		var side := camera.global_basis.x
		side = (side - up * side.dot(up)).normalized()
		for beam: MeshInstance3D in beams.get_children():
			var length := (beam.mesh as QuadMesh).size.y
			beam.position = beam.get_meta("ground") + up * length * 0.5
			beam.basis = Basis(side, up, side.cross(up))
			beam.visible = elevation > 0.08
			var material := beam.material_override as ShaderMaterial
			material.set_shader_parameter("strength", daylight * smoothstep(0.08, 0.4, elevation))
	for sheet: MeshInstance3D in haze.get_children():
		var material := sheet.material_override as ShaderMaterial
		material.set_shader_parameter("haze_tint", Color(0.12, 0.19, 0.22, 0.045).lerp(Color(0.68, 0.72, 0.65, 0.12), daylight))
