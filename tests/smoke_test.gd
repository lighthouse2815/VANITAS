extends SceneTree

const MOVEMENT_ACTIONS := ["move_left", "move_right", "move_forward", "move_backward"]

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	if scene == null:
		push_error("Cannot load the main scene.")
		quit(1)
		return
	var main := scene.instantiate()
	root.add_child(main)
	current_scene = main
	var player := main.get_node("Player") as CharacterBody3D
	var camera := main.get_node("CameraRig/Camera3D") as Camera3D
	var camera_rig := main.get_node("CameraRig") as Node3D
	var sprite := player.get_node("Model/Sprite") as AnimatedSprite3D
	var spawn := player.position
	await _frames(12)
	_check(player.is_on_floor() and absf(player.position.y) < 0.02, "Player rests on the floor")
	_check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Camera uses orthographic projection")
	_check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "Character sprite faces the camera")
	for direction in ["down", "left", "right", "up"]:
		_check(sprite.sprite_frames.get_frame_count("walk_" + direction) == 4, "Walking frames exist: " + direction)
	var origin := player.position
	Input.action_press("move_right")
	await _frames(30)
	var displacement := player.position - origin
	var screen_right := camera.global_basis.x
	screen_right.y = 0.0
	screen_right = screen_right.normalized()
	_check(displacement.dot(screen_right) > 1.5, "Right input moves toward screen right")
	_check(absf(displacement.cross(screen_right).y) < 0.03, "Movement follows the camera plane")
	_check(sprite.animation == &"walk_right" and sprite.is_playing(), "Right input plays the right-facing walking animation")
	_check(camera_rig.global_position.distance_to(player.global_position + Vector3.UP * 0.8) < 0.02, "Camera follows the player")
	var straight_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_release_movement()
	_relocate(player, spawn)
	Input.action_press("move_right")
	Input.action_press("move_forward")
	await _frames(30)
	var diagonal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_check(absf(diagonal_speed - straight_speed) < 0.03, "Diagonal movement has the same maximum speed")
	_release_movement()
	await _frames(20)
	_check(Vector2(player.velocity.x, player.velocity.z).length() < 0.01, "Player stops after releasing input")
	_check(sprite.animation == &"idle_up", "Stopping keeps the last facing direction")

	var wall_cases := [
		{"spawn": Vector3(6, 0.05, 3.5), "actions": ["move_right", "move_backward"], "axis": 0, "sign": 1.0},
		{"spawn": Vector3(-6, 0.05, 3.5), "actions": ["move_left", "move_forward"], "axis": 0, "sign": -1.0},
		{"spawn": Vector3(0, 0.05, -6), "actions": ["move_right", "move_forward"], "axis": 2, "sign": -1.0},
		{"spawn": Vector3(0, 0.05, 6), "actions": ["move_left", "move_backward"], "axis": 2, "sign": 1.0},
	]
	for wall in wall_cases:
		_relocate(player, wall.spawn)
		for action in wall.actions:
			Input.action_press(action)
		await _frames(45)
		var distance: float = player.position[wall.axis] * wall.sign
		_check(distance > 6.3 and distance < 6.51, "Room wall blocks movement: " + str(wall.spawn))
		_release_movement()

	_relocate(player, Vector3(4.6, 0.05, 5))
	Input.action_press("move_right")
	Input.action_press("move_forward")
	await _frames(30)
	_check(player.position.z > 3.8 and player.position.z < 3.95, "Brazier blocks movement")
	_release_movement()

	_relocate(player, Vector3(-3.2, 0.05, 2.5))
	Input.action_press("move_right")
	Input.action_press("move_forward")
	await _frames(45)
	_check(player.position.z > 1.2 and player.position.z < 1.4, "Interior obstacle blocks movement")
	_release_movement()

	var reset := InputEventAction.new()
	reset.action = "reset_player"
	reset.pressed = true
	Input.parse_input_event(reset)
	await _frames(12)
	reset.pressed = false
	Input.parse_input_event(reset)
	_check(player.position.distance_to(spawn) < 0.06, "Reset returns the player to the spawn")
	_check(player.velocity.length() < 0.01, "Reset clears movement velocity")
	_check(camera_rig.global_position.distance_to(player.global_position + Vector3.UP * 0.8) < 0.02, "Reset also repositions the camera")

	print("Smoke tests: %d/%d passed." % [checks - failures, checks])
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


func _relocate(player: CharacterBody3D, position: Vector3) -> void:
	player.position = position
	player.velocity = Vector3.ZERO


func _release_movement() -> void:
	for action in MOVEMENT_ACTIONS:
		Input.action_release(action)


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
