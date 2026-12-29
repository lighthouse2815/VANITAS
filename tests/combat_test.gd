extends SceneTree

var checks: int = 0
var failures: int = 0
var death_count: int = 0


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
	var enemy := main.get_node("Enemies/AshWraith") as CharacterBody3D
	# Keep the target stationary while checking player attacks.
	enemy.set_physics_process(false)
	var camera := main.get_node("CameraRig/Camera3D") as Camera3D
	var animation := player.get_node("AttackAnimation") as AnimationPlayer
	var pivot := player.get_node("AttackPivot") as Node3D
	var enemy_sprite := enemy.get_node("Model/Sprite") as AnimatedSprite3D
	var damage_label := enemy.get_node("DamageLabel") as Label3D
	var health_label := enemy.get_node("HealthLabel") as Label3D
	enemy.connect("died", func() -> void: death_count += 1)
	await _frames(12)
	_check(enemy.get("health") == 60, "Enemy starts with full health")
	_click(camera, enemy.position)
	await _frames(35)
	_check(enemy.get("health") == 60, "Attacking from outside melee range misses")

	player.position = enemy.position + Vector3(0, 0.05, 1.5)
	player.velocity = Vector3.ZERO
	await _frames(90)
	_click(camera, enemy.position)
	await _frames(3)
	_check(animation.is_playing() and pivot.visible, "Left mouse button starts the visible sword swing")
	_check(enemy.get("health") == 60, "Windup does not deal damage early")
	Input.action_press("move_right")
	var origin := player.position
	await _frames(3)
	_check(player.position.distance_to(origin) < 0.02, "Player holds position during the sword swing")
	Input.action_release("move_right")
	await _frames(4)
	_check(enemy.get("health") == 40, "Active sword swing deals 20 damage")
	_check(enemy_sprite.modulate.r > 1.0, "Hit briefly flashes the enemy")
	_check(damage_label.visible and damage_label.text == "−20", "Hit displays the damage amount")
	_check(health_label.text.contains("40/60"), "Health label reflects the actual remaining health")
	_click(camera, enemy.position)
	await _frames(18)
	_check(enemy.get("health") == 40, "Repeated clicks and multiple active frames do not stack hits")
	_check(not animation.is_playing() and not pivot.visible, "Attack hides the sword at the end of recovery")
	await _frames(12)
	_check(not damage_label.visible, "Damage popup clears after the hit")

	_click(camera, player.position + Vector3.BACK * 4.0)
	await _frames(35)
	_check(enemy.get("health") == 40, "An enemy behind the attack direction is not hit")

	var wall := StaticBody3D.new()
	var wall_collision := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(2.0, 2.0, 0.12)
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	main.add_child(wall)
	wall.position = (player.position + enemy.position) * 0.5 + Vector3.UP * 0.8
	await _frames(4)
	_click(camera, enemy.position)
	await _frames(35)
	_check(enemy.get("health") == 40, "World geometry blocks sword damage through a wall")
	wall.queue_free()
	await _frames(4)

	_click(camera, enemy.position)
	await _frames(3)
	_tap_reset()
	await _frames(15)
	_check(enemy.get("health") == 40 and not player.get("attack_active"), "Reset cancels the pending hit")
	_check(not pivot.visible and player.get_node("Model").scale.is_equal_approx(Vector3.ONE), "Reset restores the visual attack pose")
	_check(player.get_node("AttackCooldown").is_stopped(), "Reset clears the attack cooldown")

	player.position = enemy.position + Vector3(0, 0.05, 1.5)
	player.velocity = Vector3.ZERO
	await _frames(90)
	_click(camera, enemy.position, false)
	await _frames(70)
	_check(enemy.get("health") == 20, "Holding left mouse deals only one hit until another click")
	_release_mouse(camera, enemy.position)
	_click(camera, enemy.position)
	await _frames(16)
	_check(enemy.get("health") == 0, "Third successful hit depletes enemy health")
	_check(enemy.collision_layer == 0 and not health_label.visible, "Defeated enemy stops blocking and hides its health")
	_check(death_count == 1, "Enemy emits one death event")
	enemy.call("take_damage", 20, Vector3.FORWARD)
	_check(death_count == 1, "A defeated enemy cannot die twice")
	await _frames(45)
	_check(not is_instance_valid(enemy), "Defeated enemy is removed after its death animation")
	_check(main.get_node("Interface/HUD/TitlePanel/Labels/Subtitle").text.contains("bị hạ"), "HUD acknowledges the defeated enemy")
	_click(camera, player.position + Vector3.FORWARD * 2.0)
	await _frames(35)
	_check(not animation.is_playing(), "Attacking empty space after enemy removal is safe")

	print("Combat tests: %d/%d passed." % [checks - failures, checks])
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


func _click(camera: Camera3D, target: Vector3, release: bool = true) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = camera.unproject_position(target)
	press.pressed = true
	# Camera projections use viewport coordinates, even with headless window scaling.
	root.push_input(press, true)
	if release:
		_release_mouse(camera, target)


func _release_mouse(camera: Camera3D, target: Vector3) -> void:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = camera.unproject_position(target)
	release.pressed = false
	root.push_input(release, true)


func _tap_reset() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_R
	press.physical_keycode = KEY_R
	press.pressed = true
	Input.parse_input_event(press)
	var release := press.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
