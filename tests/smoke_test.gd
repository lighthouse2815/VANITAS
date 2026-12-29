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
	# Keep movement and interaction fixtures independent of enemy pursuit.
	main.get_node("Enemies/AshWraith").set_physics_process(false)
	var player := main.get_node("Player") as CharacterBody3D
	var camera := main.get_node("CameraRig/Camera3D") as Camera3D
	var camera_rig := main.get_node("CameraRig") as Node3D
	var sprite := player.get_node("Model/Sprite") as AnimatedSprite3D
	var spawn := player.position
	await _frames(12)
	_check(player.is_on_floor() and absf(player.position.y) < 0.02, "Player rests on the floor")
	_check(_camera_sees_player(camera, player), "Entrance architecture does not hide the player")
	_check(camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Camera uses perspective projection")
	_check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "Character sprite faces the camera")
	for direction in ["down", "left", "right", "up"]:
		_check(sprite.sprite_frames.get_frame_count("walk_" + direction) == 4, "Walking frames exist: " + direction)
	var origin := player.position
	var camera_origin := camera_rig.position
	Input.action_press("move_right")
	await _frames(30)
	var displacement := player.position - origin
	var screen_right := camera.global_basis.x
	screen_right.y = 0.0
	screen_right = screen_right.normalized()
	_check(displacement.dot(screen_right) > 1.5, "Right input moves toward screen right")
	_check(absf(displacement.cross(screen_right).y) < 0.03, "Movement follows the camera plane")
	_check(sprite.animation == &"walk_right" and sprite.is_playing(), "Right input plays the right-facing walking animation")
	_check(camera_rig.position.x > camera_origin.x + 0.8 and absf(camera_rig.position.x - player.position.x) < 0.8, "Camera smoothly follows the player")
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
	_check(sprite.animation == &"idle_up_right", "Stopping keeps the last diagonal facing direction")

	var wall_cases := [
		{"spawn": Vector3(8.5, 0.05, 2), "action": "move_right", "axis": 0, "sign": 1.0, "stop": 9.43},
		{"spawn": Vector3(-8.5, 0.05, 2), "action": "move_left", "axis": 0, "sign": -1.0, "stop": 9.43},
		{"spawn": Vector3(4, 0.05, -9.5), "action": "move_forward", "axis": 2, "sign": -1.0, "stop": 10.43},
		{"spawn": Vector3(5, 0.05, 7.5), "action": "move_backward", "axis": 2, "sign": 1.0, "stop": 8.43},
		{"spawn": Vector3(0, 0.05, 19), "action": "move_backward", "axis": 2, "sign": 1.0, "stop": 20.43},
		{"spawn": Vector3(2, 0.05, 15), "action": "move_right", "axis": 0, "sign": 1.0, "stop": 2.68},
		{"spawn": Vector3(-2, 0.05, 15), "action": "move_left", "axis": 0, "sign": -1.0, "stop": 2.68},
	]
	for wall in wall_cases:
		_relocate(player, wall.spawn)
		Input.action_press(wall.action)
		await _frames(45)
		var distance: float = player.position[wall.axis] * wall.sign
		_check(absf(distance - wall.stop) < 0.08, "Hall or corridor wall blocks movement: " + str(wall.spawn))
		_release_movement()

	_relocate(player, spawn)
	Input.action_press("move_forward")
	await _frames(75)
	_check(player.position.z < 7.0 and player.is_on_floor(), "Entrance connects to the hall without a collision seam")
	_check(_camera_sees_player(camera, player), "Entrance piers do not hide the player when entering the hall")
	_release_movement()

	_relocate(player, Vector3(6.5, 0.05, 7.5))
	Input.action_press("move_forward")
	await _frames(30)
	_check(absf(player.position.z - 6.7) < 0.06, "Brazier blocks movement at the edge of its bowl")
	_release_movement()

	_relocate(player, Vector3(-6.5, 0.05, 3))
	Input.action_press("move_forward")
	await _frames(45)
	_check(absf(player.position.z - 1.62) < 0.06, "Tomb and its overhanging lid block movement")
	_release_movement()

	_relocate(player, Vector3(8.8, 0.05, 1))
	await _frames(90)
	_check(camera_rig.position.x <= 5.52 and player.position.x - camera_rig.position.x > 3.0, "Camera stays inside its bounds near a side wall")
	_check(_camera_sees_player(camera, player), "Player remains visible near a side wall")

	_tap_key(KEY_R)
	await _frames(12)
	_check(player.position.distance_to(spawn) < 0.06, "Reset returns the player to the spawn")
	_check(player.velocity.length() < 0.01, "Reset clears movement velocity")
	_check(camera_rig.position.distance_to(Vector3(spawn.x, 0.8, spawn.z)) < 0.02, "Reset immediately recenters the camera")

	var hint := main.get_node("Interface/HUD/InteractionHint") as Label
	var beacon := main.get_node("Room/Altar/Beacon") as MeshInstance3D
	var beacon_light := main.get_node("Room/Altar/BeaconLight") as OmniLight3D
	_tap_key(KEY_E)
	await _frames(5)
	_check(not main.get("altar_awakened"), "E cannot activate the altar from outside its range")
	_check(not hint.visible, "Interaction prompt stays hidden outside the altar range")
	_relocate(player, Vector3(0, 0.05, -2.4))
	await _frames(12)
	_check(hint.visible and hint.text.contains("E"), "Approaching the altar shows its interaction key")
	_tap_key(KEY_E)
	await _frames(45)
	_check(main.get("altar_awakened"), "Physical E key awakens the altar")
	_check(beacon_light.light_energy > 3.5 and beacon_light.omni_range > 7.5, "Altar interaction changes the actual scene lighting")
	_check(beacon.scale.is_equal_approx(Vector3.ONE * 1.5) and beacon.position.y > 1.3, "Altar interaction animates the beacon")
	_tap_key(KEY_E)
	await _frames(12)
	_check(beacon.scale.is_equal_approx(Vector3.ONE * 1.5), "Repeated E does not stack the altar effect")
	_relocate(player, spawn)
	await _frames(12)
	_check(not hint.visible, "Leaving the altar hides its prompt")
	_tap_key(KEY_R)
	await _frames(12)
	_check(main.get("altar_awakened") and beacon_light.light_energy > 3.5, "R preserves the world state while resetting the player")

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


func _tap_key(key_code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key_code
	event.physical_keycode = key_code
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _camera_sees_player(camera: Camera3D, player: CharacterBody3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(
		camera.global_position, player.global_position + Vector3.UP * 0.8
	)
	ray.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
