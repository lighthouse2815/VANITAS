extends Camera3D

# Local KSPlayerCharacter: CineCamera + SpringArm, centimetres -> metres.
# This is the default exploration camera; map/cutscene overrides are separate.
const PITCH_DEGREES := -16.015960693359375
const HORIZONTAL_FOV := 39.995975494384766
const ASPECT_RATIO := 16.0 / 9.0
const FOLLOW_OFFSET := Vector3(-0.01, 10.15, 32.86)


func _ready() -> void:
	var rig := get_parent() as Node3D
	rig.rotation_degrees = Vector3(PITCH_DEGREES, 0, 0)
	rotation = Vector3.ZERO
	position = rig.basis.inverse() * FOLLOW_OFFSET
	keep_aspect = Camera3D.KEEP_HEIGHT
	# Unreal stores horizontal FOV; Godot KEEP_HEIGHT takes vertical FOV.
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(HORIZONTAL_FOV) * 0.5) / ASPECT_RATIO))
