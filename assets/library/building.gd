extends Node3D

@export var collision_enabled := true


func _ready() -> void:
	if not collision_enabled:
		return
	for part: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh != null and part.mesh.get_surface_count() > 0:
			part.create_trimesh_collision()
