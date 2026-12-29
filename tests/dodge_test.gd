extends SceneTree

var checks: int = 0
var failures: int = 0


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
	var sprite := player.get_node("Model/Sprite") as AnimatedSprite3D
	var model := player.get_node("Model") as Node3D
	var duration := player.get_node("RollDuration") as Timer
	var cooldown := player.get_node("RollCooldown") as Timer
	var attack := player.get_node("AttackAnimation") as AnimationPlayer
	var enemy := main.get_node("Enemies/AshWraith") as CharacterBody3D
	# Keep the collision target stationary while checking player rolling.
	enemy.set_physics_process(false)
	var camera := main.get_node("CameraRig/Camera3D") as Camera3D
	var status := main.get_node("Interface/HUD/RollStatus") as Label
	var spawn := player.position
	await _frames(12)
	_check(status.text.contains("sẵn sàng"), "HUD shows when rolling is ready")

	_key(KEY_SPACE, true)
	await _frames(6)
	_check(player.get("is_rolling"), "Physical Space starts a roll while standing still")
	_check(player.position.z > spawn.z + 0.6, "Stationary roll uses the character's last direction")
	_check(sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED and absf(sprite.rotation.z) > 0.5, "Character visibly rotates in the camera plane")
	_check(status.text.contains("Đang lăn"), "HUD shows the active roll")
	await _frames(20)
	_check(not player.get("is_rolling"), "Roll ends after its duration")
	_check(status.text.contains("Hồi"), "HUD displays the remaining cooldown")
	_check(player.position.distance_to(spawn) > 3.2 and player.position.distance_to(spawn) < 3.85, "Roll has a bounded travel distance")
	_check(model.transform.is_equal_approx(Transform3D.IDENTITY) and sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "Roll restores the upright billboard pose")
	_key(KEY_SPACE, false)
	_tap(KEY_SPACE)
	await _frames(5)
	_check(not player.get("is_rolling"), "Cooldown blocks another roll")
	_key(KEY_SPACE, true)
	var resting_position := player.position
	await _frames(50)
	_check(player.position.distance_to(resting_position) < 0.02, "Holding Space does not automatically repeat rolls")
	_check(cooldown.is_stopped() and status.text.contains("sẵn sàng"), "Cooldown naturally becomes ready again")
	_key(KEY_SPACE, false)

	await _place(player, Vector3(0, 0.05, 0))
	Input.action_press("move_right")
	_tap(KEY_SPACE)
	await _frames(4)
	Input.action_release("move_right")
	Input.action_press("move_backward")
	await _frames(12)
	_check(player.position.x > 2.0 and absf(player.position.z) < 0.02, "Input cannot turn an already committed roll")
	Input.action_release("move_backward")
	await _frames(15)
	var straight_distance := Vector2(player.position.x, player.position.z).length()
	_check(player.velocity.length() < 0.02, "Character stops cleanly after rolling")

	await _place(player, Vector3(-2, 0.05, 2))
	var diagonal_start := player.position
	Input.action_press("move_right")
	Input.action_press("move_forward")
	_tap(KEY_SPACE)
	await _frames(4)
	Input.action_release("move_right")
	Input.action_release("move_forward")
	await _frames(27)
	var diagonal := player.position - diagonal_start
	_check(absf(diagonal.length() - straight_distance) < 0.04, "Diagonal roll travels the same distance as a straight roll")
	_check(diagonal.x > 2.0 and diagonal.z < -2.0 and absf(diagonal.x + diagonal.z) < 0.02, "Diagonal roll follows the input direction")

	var walls := [
		{"origin": Vector3(9, 0.05, 2), "action": "move_right", "axis": 0, "sign": 1.0, "limit": 9.43},
		{"origin": Vector3(-9, 0.05, 2), "action": "move_left", "axis": 0, "sign": -1.0, "limit": 9.43},
		{"origin": Vector3(4, 0.05, -10), "action": "move_forward", "axis": 2, "sign": -1.0, "limit": 10.43},
		{"origin": Vector3(5, 0.05, 8), "action": "move_backward", "axis": 2, "sign": 1.0, "limit": 8.43},
	]
	for wall in walls:
		await _place(player, wall.origin)
		Input.action_press(wall.action)
		_tap(KEY_SPACE)
		await _frames(4)
		Input.action_release(wall.action)
		await _frames(27)
		var contact: float = player.position[wall.axis] * wall.sign
		_check(absf(contact - wall.limit) < 0.04 and player.is_on_floor(), "Roll respects the room boundary: " + wall.action)

	await _place(player, enemy.position + Vector3(0, 0.05, 1.5))
	Input.action_press("move_forward")
	_tap(KEY_SPACE)
	await _frames(4)
	Input.action_release("move_forward")
	await _frames(27)
	_check(player.position.z > enemy.position.z + 0.7 and enemy.get("health") == 60, "Roll does not pass through or damage the enemy")

	await _place(player, enemy.position + Vector3(0, 0.05, 1.5))
	_click(camera, enemy.position)
	await _frames(3)
	_check(attack.is_playing(), "Attack starts before the cancel test")
	Input.action_press("move_right")
	_tap(KEY_SPACE)
	await _frames(4)
	Input.action_release("move_right")
	_check(player.get("is_rolling") and not attack.is_playing() and not player.get("attack_active"), "Roll cancels the sword attack and its pending damage")
	_check(not player.get_node("AttackPivot").visible and enemy.get("health") == 60, "Canceled windup hides the sword and causes no hit")
	_check(not player.get_node("AttackCooldown").is_stopped(), "Canceling into a roll preserves attack cooldown")
	_click(camera, enemy.position)
	await _frames(4)
	_check(not attack.is_playing(), "Left click cannot attack during a roll")
	await _frames(25)
	_click(camera, player.position + Vector3.FORWARD * 2)
	await _frames(3)
	_check(attack.is_playing(), "Attacking works after the roll finishes")

	await _place(player, Vector3(0, 0.05, 0))
	Input.action_press("move_right")
	_tap(KEY_SPACE)
	await _frames(7)
	Input.action_release("move_right")
	_tap(KEY_R)
	await _frames(12)
	_check(not player.get("is_rolling") and duration.is_stopped() and cooldown.is_stopped(), "R cancels the roll and clears its timers")
	_check(player.position.distance_to(spawn) < 0.06 and player.velocity.length() < 0.02, "R resets position without leftover roll movement")
	_check(model.transform.is_equal_approx(Transform3D.IDENTITY) and sprite.rotation.is_zero_approx() and sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "R restores the complete sprite pose")

	await _place(player, Vector3(0, 3, 10.8))
	_tap(KEY_SPACE)
	await _frames(3)
	_check(not player.get("is_rolling"), "Space cannot start a roll in midair")
	print("Dodge tests: %d/%d passed." % [checks - failures, checks])
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func _place(player: CharacterBody3D, position: Vector3) -> void:
	player.call("cancel_roll")
	player.call("cancel_attack")
	player.position = position
	player.velocity = Vector3.ZERO
	await _frames(12)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


func _tap(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _click(camera: Camera3D, target: Vector3) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = camera.unproject_position(target)
	press.pressed = true
	root.push_input(press, true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
