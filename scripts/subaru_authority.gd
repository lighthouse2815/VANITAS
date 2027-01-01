extends Node3D

enum Skill { HANDS, EMBRACE, TIMELINE, EXECUTION }
const NAMES := ["Thousand Unseen Hands", "Witch’s Embrace", "Dead Timeline", "Authority: Execution"]
const HAND := preload("res://assets/characters/invisible_providence.png")
const WARNING := Color("ff5363")
var boss
var player
var stage
var skill: int
var duration: float
var wave := 0
var deadline := 0.0
var zones: Array[Node3D] = []
var patterns: Array = []
var ghosts: Array[AnimatedSprite3D] = []
var shadow: Sprite3D
var falling: Array[Sprite3D] = []


func begin(caster, target, index: int) -> void:
	boss = caster
	player = target
	stage = get_parent()
	skill = index
	stage.cut_in(NAMES[skill], 0.62)
	boss.sound_played.emit(preload("res://assets/audio/subaru/charge.ogg"))
	match skill:
		Skill.HANDS:
			duration = 3.8
			stage.zoom_to(41, 3.2)
			var giant := AnimatedSprite3D.new()
			giant.sprite_frames = boss.sprite.sprite_frames
			giant.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			giant.modulate = Color("230537b0")
			giant.pixel_size = 0.085
			giant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(giant)
			giant.global_position = boss.global_position + Vector3(0, 3.1, -1.7)
			giant.play(&"authority", 0.4)
			_mark_wave()
		Skill.EMBRACE:
			duration = 2.25
			stage.screen.show()
			stage.post.set_shader_parameter("grey", 0.94)
			boss.sound_played.emit(preload("res://assets/audio/subaru/heart.ogg"))
			shadow = _hand(player.global_position + Vector3.UP * 2.0, 0.034)
			shadow.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			shadow.global_basis = stage.camera.global_basis * Basis(Vector3.BACK, -0.85)
			deadline = 1.0
		Skill.TIMELINE:
			var count: int = 5 if boss.phase == 3 else 3
			duration = 1.2 + count * 0.82
			stage.zoom_to(38, duration - 0.5)
			var past = GameMenu.subaru_memory.get("timeline", [])
			if not past is Array:
				past = []
			var recent: Array = boss.history if not boss.history.is_empty() else ["hand", "minya", "punch"]
			for i in count:
				var pattern = past[i] if i < past.size() else recent[i % recent.size()]
				patterns.append(pattern if pattern in ["minya", "grip", "punch", "hand"] else "punch")
				_spawn_echo(i, count)
			_mark_echo()
		Skill.EXECUTION:
			duration = 3.95
			_warn(_feet(), 1.65)
			deadline = 1.15
			player._notice("Thoát khỏi vòng đỏ!", 1.0)


func _feet() -> Vector3:
	var point: Vector3 = player.global_position
	point.y = boss.global_position.y + 0.06
	return point


func _hand(point: Vector3, size: float) -> Sprite3D:
	var hand := Sprite3D.new()
	hand.texture = HAND
	hand.pixel_size = size
	hand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hand.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hand)
	hand.global_position = point
	return hand


func _warn(point: Vector3, radius: float) -> void:
	var zone: MeshInstance3D = boss.mark.duplicate()
	add_child(zone)
	zone.global_position = point
	zone.scale = Vector3(radius, 1, radius)
	zone.show()
	zones.append(zone)


func _mark_wave() -> void:
	var center := _feet()
	_warn(center, 1.05)
	for i in 8:
		var pos := center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8 + wave * 0.35) * 3.65
		if absf(pos.x) < 13.4 and pos.z > -10.8 and pos.z < (17.0 if absf(pos.x) < 7.0 else 11.4):
			_warn(pos, 1.05)
	for zone in zones:
		var hand := _hand(zone.global_position + Vector3.UP * 2.8, 0.014)
		hand.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		hand.global_basis = stage.camera.global_basis * Basis(Vector3.BACK, -PI * 0.5)
		hand.modulate.a = 0.55
		falling.append(hand)
	deadline += 1.05


func _spawn_echo(index: int, count: int) -> void:
	var ghost := AnimatedSprite3D.new()
	ghost.sprite_frames = boss.sprite.sprite_frames
	ghost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost.pixel_size = boss.sprite.pixel_size
	ghost.texture_filter = boss.sprite.texture_filter
	ghost.modulate = Color("b888ff80")
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / count) * 2.65
	ghost.global_position = _feet() + offset + Vector3.UP * 1.25
	ghost.flip_h = offset.x > 0
	ghost.play(&"pockets")
	ghosts.append(ghost)


func _mark_echo() -> void:
	var point := _feet()
	var ghost := ghosts[wave]
	var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * wave / ghosts.size()) * 1.65
	ghost.flip_h = offset.x > 0
	ghost.modulate.a = 0.88
	ghost.create_tween().tween_property(ghost, "global_position", point + offset + Vector3.UP * 1.25, 0.46)
	ghost.play(&"windup" if patterns[wave] == "punch" else &"invoke", 1.25)
	var fade := ghost.create_tween()
	fade.tween_interval(0.67)
	fade.tween_callback(ghost.play.bind(&"attack"))
	fade.tween_property(ghost, "modulate:a", 0.0, 0.4)
	fade.tween_callback(ghost.queue_free)
	_warn(point, 1.22)
	deadline += 0.82


func _hit(amount: int) -> bool:
	if player.is_dead or not boss._has_line_of_sight(player) or player.defend_hit(boss):
		return false
	var before: int = player.health
	player.take_damage(amount, Vector3.ZERO, true)
	if player.health >= before:
		return false
	boss.impact.emit(player.global_position + Vector3.UP)
	return true


func _strike(amount: int) -> bool:
	var inside := false
	for zone in zones:
		if boss._horizontal_distance(zone.global_position, player.global_position) <= zone.scale.x:
			inside = true
		if skill == Skill.HANDS:
			_debris(zone.global_position)
		zone.queue_free()
	zones.clear()
	boss.sound_played.emit(preload("res://assets/audio/subaru/impact.ogg"))
	return inside and _hit(amount)


func _debris(at: Vector3) -> void:
	var stones := CPUParticles3D.new()
	var rock := BoxMesh.new()
	rock.size = Vector3(0.12, 0.11, 0.18)
	rock.material = player._glow_material(Color("a48a82"))
	stones.mesh = rock
	stones.amount = 9
	stones.explosiveness = 1.0
	stones.one_shot = true
	stones.spread = 60.0
	stones.direction = Vector3.UP
	stones.initial_velocity_min = 2.0
	stones.initial_velocity_max = 4.5
	stones.lifetime = 0.55
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stones)
	stones.global_position = at
	stones.finished.connect(stones.queue_free)
	stones.restart()


func advance(elapsed: float) -> void:
	if player.is_dead:
		return
	if skill == Skill.EMBRACE and wave == 0:
		shadow.global_position = player.global_position + Vector3.UP * 2.0
	for hand in falling:
		var progress := clampf(1.0 - (deadline - elapsed) / 0.22, 0.0, 1.0)
		hand.position.y = lerpf(2.8, 1.25, progress * progress)
	if elapsed < deadline:
		return
	match skill:
		Skill.HANDS:
			for hand in falling:
				hand.position.y = 1.25
				var fade := hand.create_tween()
				fade.tween_property(hand, "modulate:a", 0.0, 0.2)
				fade.tween_callback(hand.queue_free)
			falling.clear()
			boss._burst(zones[0].global_position, WARNING, 2.4)
			_strike(16)
			wave += 1
			if wave < 3 and not is_queued_for_deletion():
				_mark_wave()
			else:
				deadline = INF
		Skill.EMBRACE:
			if wave == 0:
				_warn(_feet(), 1.45)
				shadow.create_tween().tween_property(shadow, "scale", Vector3.ONE * 0.38, 0.58)
				player._notice("Né ngay!", 0.6)
				boss.sound_played.emit(preload("res://assets/audio/subaru/awaken.ogg"))
				wave = 1
				deadline = 1.62
			else:
				shadow.hide()
				boss._magic(self, zones[0].global_position + Vector3.UP, boss.Magic.GRIP, 3.5, 0.12)
				_strike(28)
				deadline = INF
		Skill.TIMELINE:
			var at := zones[0].global_position + Vector3.UP
			match patterns[wave]:
				"minya":
					var shards: Sprite3D = boss._effect(self, at, boss.MAGIC, boss.Magic.MINYA, 2.1)
					shards.frame = 7
					var fade := shards.create_tween()
					fade.tween_property(shards, "modulate:a", 0.0, 0.4)
					fade.tween_callback(shards.queue_free)
				"grip":
					boss._magic(self, at, boss.Magic.GRIP, 2.2, 0.15)
				"hand":
					boss._power(boss.Power.PROVIDENCE, at)
				_:
					boss._burst(at, Color("d498ff"), 1.5)
			_debris(ghosts[wave].global_position)
			_strike(12)
			wave += 1
			if wave < patterns.size() and not is_queued_for_deletion():
				_mark_echo()
			else:
				deadline = INF
		Skill.EXECUTION:
			_execute()


func _execute() -> void:
	if wave == 0:
		var captured := _strike(9)
		if captured and not player.is_dead:
			player._jump_elapsed = 0.0
			player.is_jumping = true
			player.velocity.y = player.jump_speed
			stage.cut_in("Authority: Execution", 0.46)
			stage.zoom_to(26, 0.45)
		else:
			deadline = INF
			boss._state_timer = 0.32
			return
	elif wave <= 4:
		var side := -1 if wave % 2 == 0 else 1
		var hand := _hand(player.global_position + Vector3(side * 2.4, 1.5, 0), 0.019)
		hand.flip_h = side > 0
		var thrust := hand.create_tween()
		thrust.tween_property(hand, "position:x", player.global_position.x + side * 0.8, 0.12)
		thrust.tween_property(hand, "modulate:a", 0.0, 0.16)
		thrust.tween_callback(hand.queue_free)
		boss.sound_played.emit(preload("res://assets/audio/subaru/punch.ogg"))
		if wave == 3:
			_hit(6)
		if wave == 4:
			player._notice("Sóng xung kích · Nhảy hoặc lăn!", 1.0)
			stage.zoom_to(40, 1.0)
	elif wave == 5:
		boss._burst(boss.global_position + Vector3.UP * 0.15, WARNING, 15.0)
		boss.sound_played.emit(preload("res://assets/audio/subaru/thunder.ogg"))
		if boss._horizontal_distance(boss.global_position, player.global_position) <= 15.0 and player.global_position.y < boss.global_position.y + 0.55:
			_hit(22)
		deadline = INF
		return
	wave += 1
	deadline += 1.0 if wave == 5 else 0.3


func cancel() -> void:
	if skill == Skill.EMBRACE:
		stage.post.set_shader_parameter("grey", 0.0)
	queue_free()
