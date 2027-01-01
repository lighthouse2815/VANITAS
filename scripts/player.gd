extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal died
signal perfect_dodge
signal perfect_parry
signal attack_started(kind: StringName)
signal weapon_sheathed
signal potion_used
signal ultimate_cast
signal footstep
signal spell_impact(element: StringName, point: Vector3)

const FACING_DIRECTIONS := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
const SPRITE_DIRECTIONS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
# Canvas 260×192, cùng gốc chân và chiều cao thế giới với bộ 80 px trước đây.
const SPRITE_OFFSET := Vector2(6.419753, 70.4)
const JUMP_FRAME_LIFT := [0.0, 6.4, 25.6, 16.0, 0.0, 0.0]

@export var camera: Camera3D
@export_range(1, 1000, 1) var max_health: int = 100
@export_range(0.1, 20.0, 0.1) var move_speed: float = 4.5
@export_range(0.1, 20.0, 0.1) var run_speed: float = 7.5
@export_range(0.1, 100.0, 0.1) var acceleration: float = 24.0
@export_range(1, 1000, 1) var attack_damage: int = 20
@export_range(1.0, 20.0, 0.5) var roll_speed: float = 10.0
@export_range(0.0, 1.0, 0.01) var roll_invulnerability_duration: float = 0.24
@export_range(1.0, 10.0, 0.1) var jump_speed: float = 5.5
@export_range(0.0, 0.6, 0.01) var max_step_height: float = 0.0

@onready var model: Node3D = $Model
@onready var sprite: AnimatedSprite3D = $Model/Sprite
@onready var attack_pivot: Node3D = $AttackPivot
@onready var attack_animation: AnimationPlayer = $AttackAnimation
@onready var attack_hitbox: ShapeCast3D = $AttackPivot/Hitbox
@onready var attack_cooldown: Timer = $AttackCooldown
@onready var roll_duration: Timer = $RollDuration
@onready var roll_cooldown: Timer = $RollCooldown
@onready var jump_animation: AnimationPlayer = $JumpAnimation
@onready var ground_probe: RayCast3D = $GroundProbe
@onready var shadow: MeshInstance3D = $Shadow
@onready var _model_rest: Transform3D = model.transform
@onready var _sprite_rest: Transform3D = sprite.transform

# The same traveller moves between scenes during one session.
static var potions := 3
const LEVEL_XP := [0, 30, 80, 150, 240, 350]
const HP_PER_LEVEL := 8
const DAMAGE_PER_LEVEL := 2
enum Stance { FLAME, SPRING, WIND }
const STANCES := ["Liệt Hỏa", "Thanh Tuyền", "Tật Phong"]
static var stance := Stance.FLAME
static var experience := 0
static var gold := 36
static var sharpened := false
static var talents := [0, 0, 0]
const MAX_TALENT_RANK := 3
const TALENT_NAMES := ["Cuồng Hỏa", "Hàn Lôi", "Thanh Tâm"]
const TALENT_EFFECTS := [
	"+20% phép, +2 bỏng, +2 kiếm/bậc",
	"−12% hồi, +0,8s chậm, +1 lan/bậc",
	"+10 máu, +12 hồi, +1 thủ/bậc",
]
const TALENT_DAMAGE_PER_RANK := 2
const TALENT_HP_PER_RANK := 10
enum Spell { FIRE, ICE, LIGHTNING, HEAL }
const SPELL_NAMES := ["Hỏa Cầu", "Hàn Băng", "Thiên Lôi", "Cam Lộ"]
const SPELL_BASE_COOLDOWNS := [4.5, 5.5, 7.0, 10.0]
const FIRE_RANGE := 9.5
const FIRE_SPEED := 13.0
const FIRE_RADIUS := 2.4
const FIRE_BURN_DURATION := 3.5
const ICE_RANGE := 7.5
const ICE_RADIUS := 3.2
const LIGHTNING_RANGE := 9.0
const LIGHTNING_CHAIN_RADIUS := 5.5
const LIGHTNING_SHOCK_DURATION := 0.65
static var _spirit_active := false
var _spirit: OmniLight3D
var _spirit_time := 0.0
static var _controls_hinted := false
const GEAR := {
	"tide": {"name": "Ấn Triều", "effect": "−20% hồi phép"},
	"armor": {"name": "Giáp da", "price": 14, "effect": "−3 sát thương nhận vào"},
	"fang": {"name": "Nanh Sói", "price": 15, "effect": "Chí mạng ×1,5 → ×2"},
	"ring": {"name": "Nhẫn Ưng", "price": 18, "effect": "+10% chí mạng"},
}
# Missing keys are unowned. A false value keeps an unequipped item in the bag.
static var equipment := {}
var critical_chance: float:
	get:
		return (0.25 if equipment.get("ring", false) else 0.15) + (0.05 if GameMenu.supplies.rune == 1 else 0.0) + GameMenu.supplies.sigil * 0.08
var critical_multiplier: float:
	get:
		return 2.0 if equipment.get("fang", false) else 1.5
var defense: int:
	get:
		return (3 if equipment.get("armor", false) else 0) + _talent_rank(2) + (2 if GameMenu.supplies.rune == 2 else 0)
const POTION_HEAL := 35
var health: int = 0
var is_dead: bool = false
var facing: String = "down"
var attack_active: bool = false
var attack_direction := Vector3.FORWARD
var is_rolling: bool = false
var is_jumping: bool = false
var roll_direction := Vector3.BACK
var _last_direction := Vector3.BACK
var _roll_elapsed: float = 0.0
var _gait_phase: float = 0.0
var _jump_elapsed: float = 0.0
var _landing_remaining: float = 0.0
var _hurt_remaining: float = 0.0
var _death_elapsed: float = 0.0
var _manual_sheath := false
var _weapon_drawn: bool = false
var _weapon_transition: StringName = &""
var _weapon_elapsed: float = 0.0
var _sheathe_remaining: float = -1.0
var feedback := preload("res://scripts/sword_feedback.gd").new()
var _combo := 0
var _combo_left := 0.0
var _parry_left := 0.0
const GUARD_COOLDOWN := 0.85
const DASH_COOLDOWN := 2.0
const SPECIAL_COOLDOWN := 6.0
var _guard_cooldown := 0.0
var _special_cooldown := 0.0
var _special := false
const IAI_CHARGE := 0.65
var _iai_hold := -1.0
var _draw_on_tap := false
var _iai := false
var _executing := false
var _execution_arc_played := false
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _counter_left := 0.0
var _notice_left := 0.0
var spell_durations := SPELL_BASE_COOLDOWNS.duplicate()
var _spell_cooldowns := [0.0, 0.0, 0.0, 0.0]
var _pull_left := 0.0
var _pull_target := Vector3.ZERO
var _crystal_left := 0.0
var _crystal_shell: MeshInstance3D
var shamak_left := 0.0
var _cast_lock := 0.0
var _reset_confirm_left := 0.0
var _projectiles: Array[Dictionary] = []
var _spell_audio := AudioStreamPlayer.new()
var _spell_sounds: Dictionary = {}
var _hit_ids: Array[int] = []
var _invulnerable_timer: float = 0.0
var _knockback_velocity := Vector3.ZERO
var _flash_tween: Tween
var _spawn_transform: Transform3D


func rank_level() -> int:
	return LEVEL_XP.bsearch(experience, false)


func gain_experience(amount: int) -> void:
	var previous := rank_level()
	if previous == LEVEL_XP.size():
		return
	experience = mini(experience + amount, LEVEL_XP.back())
	var gained := rank_level() - previous
	if gained == 0:
		_notice("+%d kinh nghiệm" % amount, 1.1)
		return
	max_health += gained * HP_PER_LEVEL
	attack_damage += gained * DAMAGE_PER_LEVEL
	if not is_dead:
		health += gained * HP_PER_LEVEL
	health_changed.emit(health, max_health)
	_notice("Lên cấp %d! +%d điểm kỹ năng [K]" % [rank_level(), gained], 2.8)


func _sanitize_talents() -> void:
	if talents.size() != 3:
		talents = [0, 0, 0]
		return
	var budget := maxi(0, rank_level() - 1)
	var used := 0
	for i in 3:
		var value := clampi(int(talents[i]), 0, MAX_TALENT_RANK)
		value = mini(value, maxi(0, budget - used))
		talents[i] = value
		used += value


func _talent_rank(branch: int) -> int:
	if branch < 0 or branch >= 3 or talents.size() != 3:
		return 0
	return clampi(int(talents[branch]), 0, MAX_TALENT_RANK)


func talent_spent() -> int:
	return _talent_rank(0) + _talent_rank(1) + _talent_rank(2)


func talent_points() -> int:
	return maxi(0, rank_level() - 1 - talent_spent())


func spell_damage_multiplier() -> float:
	return 1.0 + 0.2 * _talent_rank(0)


func spell_cooldown_scale() -> float:
	return (1.0 - 0.12 * _talent_rank(1)) * (0.8 if equipment.get("tide", false) else 1.0) * (0.9 if GameMenu.supplies.rune == 3 else 1.0)


func upgrade_talent(branch: int) -> bool:
	_sanitize_talents()
	if branch < 0 or branch >= 3:
		return false
	if int(talents[branch]) >= MAX_TALENT_RANK:
		_notice("%s đã đạt tối đa (%d/%d)" % [TALENT_NAMES[branch], MAX_TALENT_RANK, MAX_TALENT_RANK], 1.8)
		return false
	if talent_points() <= 0:
		_notice("Chưa đủ điểm kỹ năng · Cấp %d (%d/%d)" % [rank_level(), talent_spent(), maxi(0, rank_level() - 1)], 2.2)
		return false
	talents[branch] = int(talents[branch]) + 1
	if branch == 0:
		attack_damage += TALENT_DAMAGE_PER_RANK
	elif branch == 2:
		max_health += TALENT_HP_PER_RANK
		if not is_dead:
			health += TALENT_HP_PER_RANK
		health_changed.emit(health, max_health)
	_play_spell_sound(Spell.HEAL, 1.25)
	_notice(
		"%s bậc %d/%d · Còn %d điểm\n%s" % [TALENT_NAMES[branch], int(talents[branch]), MAX_TALENT_RANK, talent_points(), TALENT_EFFECTS[branch]],
		2.8
	)
	return true


func reset_talents() -> void:
	_sanitize_talents()
	var spent := talent_spent()
	if spent <= 0:
		_notice("Chưa có điểm kỹ năng để đặt lại", 1.8)
		return
	attack_damage = maxi(1, attack_damage - _talent_rank(0) * TALENT_DAMAGE_PER_RANK)
	max_health = maxi(1, max_health - _talent_rank(2) * TALENT_HP_PER_RANK)
	health = mini(health, max_health)
	if not is_dead and health <= 0:
		health = 1
	talents[0] = 0
	talents[1] = 0
	talents[2] = 0
	health_changed.emit(health, max_health)
	_notice("Đã đặt lại kỹ năng · Hoàn %d điểm [K]" % talent_points(), 2.6)


func _show_talent_tree() -> void:
	_sanitize_talents()
	var text := "Kỹ năng · Cấp %d · Còn %d điểm\n" % [rank_level(), talent_points()]
	text += "[Z] %s %d/%d · %s\n" % [TALENT_NAMES[0], _talent_rank(0), MAX_TALENT_RANK, TALENT_EFFECTS[0]]
	text += "[X] %s %d/%d · %s\n" % [TALENT_NAMES[1], _talent_rank(1), MAX_TALENT_RANK, TALENT_EFFECTS[1]]
	text += "[G] %s %d/%d · %s\n" % [TALENT_NAMES[2], _talent_rank(2), MAX_TALENT_RANK, TALENT_EFFECTS[2]]
	text += "[L×2] Đặt lại · [H] Phép & hồi chiêu"
	_notice(text, 5.5)


func _show_spell_guide() -> void:
	var labels: Array[String] = []
	for i in 4:
		var left: float = float(_spell_cooldowns[i])
		labels.append("sẵn" if left <= 0.0 else "%.1fs" % left)
	var text := "[1] Hỏa Cầu (%s) · Nổ & bỏng\n" % labels[0]
	text += "[2] Hàn Băng (%s) · Làm chậm vùng\n" % labels[1]
	text += "[3] Thiên Lôi (%s) · Sét lan & tê\n" % labels[2]
	text += "[4] Cam Lộ (%s) · Hồi sinh lực\n" % labels[3]
	text += "[K] Cây kỹ năng · [Z/X/G] Nâng bậc"
	_notice(text, 5.5)


func _ready() -> void:
	_sanitize_talents()
	max_health += (rank_level() - 1) * HP_PER_LEVEL + _talent_rank(2) * TALENT_HP_PER_RANK
	attack_damage += (rank_level() - 1) * DAMAGE_PER_LEVEL + _talent_rank(0) * TALENT_DAMAGE_PER_RANK
	attack_damage += GameMenu.supplies.quality * 2 + GameMenu.supplies.temper
	add_child(preload("res://scripts/field_fx.gd").new())
	# Tạm tắt hệ thống đồng hành (bật lại bằng cách nạp res://scripts/companions.gd).
	if _spirit_active:
		_summon_spirit()
	add_child(feedback)
	add_child(_spell_audio)
	_build_spell_sounds()
	add_to_group("players")
	if GameMenu.lantern_rewarded:
		max_health += GameMenu.LANTERN_BONUS
	if sharpened:
		attack_damage += 5
	_spawn_transform = global_transform
	if is_instance_valid(camera):
		$Model/ReadabilityLight.position = camera.global_basis.z.normalized() * 1.8 + Vector3.UP * 0.8
	health = mini(GameMenu.pending_save.get("health", max_health), max_health)
	health_changed.emit(health, max_health)
	_update_sprite()
	reset_physics_interpolation()
	if not _controls_hinted:
		_controls_hinted = true
		var points := talent_points()
		if points > 0:
			_notice("Phép [1-4] · Kỹ năng [K] (%d điểm) · Hướng dẫn [H]" % points, 3.8)
		else:
			_notice("Phép [1-4] · Kỹ năng [K] · Hướng dẫn [H]", 3.2)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead or _crystal_left > 0.0:
		return
	if event.is_action_pressed("fire_spirit", false, true):
		_spirit_active = not _spirit_active
		if _spirit_active:
			_summon_spirit()
		else:
			_spirit.queue_free()
			_spirit = null
		_notice("Gọi tinh linh lửa" if _spirit_active else "Thu tinh linh lửa")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dodge"):
		_start_roll()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump"):
		_start_jump()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("parry"):
		if _guard_cooldown <= 0 and is_on_floor() and not is_rolling and not is_jumping and not attack_animation.is_playing():
			_parry_left = 0.22
			_guard_cooldown = GUARD_COOLDOWN
			_weapon_drawn = true
			_weapon_transition = &""
			_sheathe_remaining = 1.0
			_notice("Đỡ kiếm", 0.22)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("special_attack"):
		if _special_cooldown <= 0:
			_start_attack(get_viewport().get_mouse_position(), true)
		else:
			_notice("Nguyệt trảm · %.1f s" % _special_cooldown)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		var mouse_event := event as InputEventMouseButton
		var mouse_position := mouse_event.position if mouse_event != null else get_viewport().get_mouse_position()
		_start_attack(mouse_position)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_weapon"):
		if _can_hold_iai() and _weapon_transition.is_empty():
			_iai_hold = 0.0
			_draw_on_tap = not _weapon_drawn
			if _weapon_drawn:
				_toggle_weapon()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("toggle_weapon") and _iai_hold >= 0.0:
		var ready := _iai_hold >= IAI_CHARGE
		_iai_hold = -1.0
		if ready and _can_hold_iai():
			_start_attack(get_viewport().get_mouse_position(), false, true)
		elif _draw_on_tap and _can_hold_iai():
			_toggle_weapon()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.alt_pressed or key_event.ctrl_pressed or key_event.meta_pressed:
			return
		var key: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		match key:
			KEY_U:
				_ultimate()
			KEY_1:
				_cast_spell(Spell.FIRE)
			KEY_2:
				_cast_spell(Spell.ICE)
			KEY_3:
				_cast_spell(Spell.LIGHTNING)
			KEY_4:
				_cast_spell(Spell.HEAL)
			KEY_K:
				if not key_event.shift_pressed:
					_show_talent_tree()
				else:
					return
			KEY_H:
				if not key_event.shift_pressed:
					_show_spell_guide()
				else:
					return
			KEY_Z:
				if not key_event.shift_pressed:
					upgrade_talent(0)
				else:
					return
			KEY_X:
				if not key_event.shift_pressed:
					upgrade_talent(1)
				else:
					return
			KEY_G:
				if not key_event.shift_pressed:
					upgrade_talent(2)
				else:
					return
			KEY_L:
				if not key_event.shift_pressed:
					if _reset_confirm_left > 0.0:
						_reset_confirm_left = 0.0
						reset_talents()
					elif talent_spent() > 0:
						_reset_confirm_left = 3.0
						_notice("Nhấn L lần nữa trong 3 giây để đặt lại kỹ năng", 2.8)
					else:
						_notice("Chưa có điểm kỹ năng để đặt lại", 1.8)
				else:
					return
			_:
				return
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _crystal_left > 0.0:
		_crystal_left = maxf(0.0, _crystal_left - delta)
		if _crystal_left == 0.0:
			_crystal_shell.hide()
	shamak_left = maxf(0.0, shamak_left - delta)
	_combo_left = maxf(0.0, _combo_left - delta)
	_parry_left = maxf(0.0, _parry_left - delta)
	_guard_cooldown = maxf(0.0, _guard_cooldown - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_counter_left = maxf(0.0, _counter_left - delta)
	_cast_lock = maxf(0.0, _cast_lock - delta)
	_reset_confirm_left = maxf(0.0, _reset_confirm_left - delta)
	for i in _spell_cooldowns.size():
		_spell_cooldowns[i] = maxf(0.0, float(_spell_cooldowns[i]) - delta)
	if _spirit:
		_spirit_time += delta
		_spirit.position.y = 1.65 + 0.12 * sin(_spirit_time * 2.8)
		_spirit.light_energy = 4.5 + 0.25 * sin(_spirit_time * 7.0)
	_update_projectiles(delta)
	_notice_left -= delta
	$CombatNotice.visible = _notice_left > 0.0 and not is_dead
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	_hurt_remaining = maxf(_hurt_remaining - delta, 0.0)
	_landing_remaining = maxf(_landing_remaining - delta, 0.0)
	if is_dead:
		_death_elapsed += delta
		_update_sprite()
		if not is_on_floor():
			velocity += get_gravity() * delta
		move_and_slide()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if _iai_hold >= 0.0:
		if not Input.is_action_pressed("toggle_weapon") or not _can_hold_iai():
			_iai_hold = -1.0
		elif _iai_hold < IAI_CHARGE:
			_iai_hold += delta
			if _iai_hold >= IAI_CHARGE:
				_notice("Iai · Thả F để chém", 1.2)
	if _crystal_left > 0.0 or attack_animation.is_playing() or is_rolling or _parry_left > 0:
		input = Vector2.ZERO
	var direction := _camera_direction(input)
	var speed := run_speed if Input.is_action_pressed("sprint") else move_speed
	var dashing := _dash_left > 0.0 and attack_animation.current_animation_position >= 0.09
	if is_rolling:
		velocity.x = roll_direction.x * roll_speed
		velocity.z = roll_direction.z * roll_speed
		_roll_elapsed += delta
	elif dashing:
		var dash_speed := 15.0 * minf(1.0, _dash_left / delta)
		velocity.x = attack_direction.x * dash_speed
		velocity.z = attack_direction.z * dash_speed
		_dash_left = maxf(0.0, _dash_left - delta)
	else:
		var rate := acceleration * 2.0 if direction.is_zero_approx() or velocity.dot(direction) < 0.0 else acceleration
		velocity.x = move_toward(velocity.x, direction.x * speed, rate * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, rate * delta)
		if not direction.is_zero_approx():
			_last_direction = direction.normalized()
	if not is_on_floor() or is_jumping:
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 22.0 * delta)
	velocity.x += _knockback_velocity.x
	velocity.z += _knockback_velocity.z

	if _pull_left > 0.0:
		_pull_left = maxf(0.0, _pull_left - delta)
		var pull := (_pull_target - global_position).slide(Vector3.UP)
		var speed_limit := maxf(0.0, pull.length() - 1.1) / delta
		var travel_to_boss := pull.normalized() * minf(17.0, speed_limit)
		velocity.x = travel_to_boss.x
		velocity.z = travel_to_boss.z
	var before_move := global_position
	var was_on_floor := is_on_floor()
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	var intended_velocity := velocity
	var original_mask := collision_mask
	if dashing:
		set_collision_mask_value(3, false)
	var stepped := _step_up(motion)
	if stepped:
		# The up/forward/down sweep already committed this tick's horizontal travel.
		# Refresh floor state without moving twice or losing speed on the old riser.
		velocity = Vector3.ZERO
		move_and_slide()
		velocity = intended_velocity
	else:
		move_and_slide()
	if max_step_height > 0.0 and (stepped or was_on_floor) and not is_jumping and velocity.y <= 0.0:
		apply_floor_snap()
	if dashing:
		collision_mask = original_mask
	if dashing and _dash_left <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
	var travel := global_position - before_move
	var distance := travel.slide(Vector3.UP).length()
	if max_step_height > 0.0:
		# Keep the capsule on the tread, but ease the sprite across each rise or drop.
		var previous_offset := model.position.y - _model_rest.origin.y
		var offset := previous_offset
		if was_on_floor and is_on_floor() and not is_jumping and absf(travel.y) <= max_step_height:
			offset -= travel.y
		var limit := max_step_height
		offset = clampf(offset * exp(-21.0 * delta), -limit, limit)
		model.position.y = _model_rest.origin.y + offset
		if distance > 0.001 and was_on_floor and is_on_floor() and not is_jumping:
			distance = Vector2(distance, travel.y + offset - previous_offset).length()
	var previous_half := int(_gait_phase * 2.0)
	_gait_phase = fmod(_gait_phase + distance / (3.0 if Input.is_action_pressed("sprint") else 3.6), 1.0)
	if previous_half != int(_gait_phase * 2.0) and is_on_floor() and not is_rolling and not is_jumping:
		footstep.emit()
	if is_jumping:
		_jump_elapsed += delta
	if is_jumping and is_on_floor():
		is_jumping = false
		_landing_remaining = 0.16
	ground_probe.force_raycast_update()
	shadow.visible = ground_probe.is_colliding()
	if shadow.visible:
		shadow.global_position = ground_probe.get_collision_point() + Vector3.UP * 0.025
		var height := maxf(global_position.y - shadow.global_position.y, 0.0)
		shadow.scale = Vector3.ONE * (1.0 + minf(height, 3.0) * 0.2)
	if not attack_animation.is_playing() and not is_rolling:
		if not input.is_zero_approx():
			_set_facing(input)
	_update_sprite(delta, distance)

	if attack_active:
		_apply_attack_hits()


func _step_up(motion: Vector3) -> bool:
	if max_step_height <= 0.0 or not is_on_floor() or is_jumping or velocity.y > 0.0 or motion.is_zero_approx():
		return false
	if not test_move(global_transform, motion):
		return false
	var floor_cos := cos(floor_max_angle)
	# A rising floor may be the first hit, with a blocking riser just behind it.
	# Validate the complete elevated path instead of skipping walkable first hits.
	if test_move(global_transform, Vector3.UP * max_step_height):
		return false
	var raised := global_transform
	raised.origin.y += max_step_height
	if test_move(raised, motion):
		return false
	raised.origin += motion
	var landing := KinematicCollision3D.new()
	if not test_move(raised, Vector3.DOWN * (max_step_height + floor_snap_length), landing):
		return false
	if not landing.get_collider() is StaticBody3D:
		return false
	var height := max_step_height + landing.get_travel().y
	if landing.get_normal().y < floor_cos:
		# A capsule can touch the tread edge with a steep contact normal.
		# Check the actual tread just past that edge, rather than treating a wall as floor.
		var point := landing.get_position() + motion.normalized() * minf(0.03, motion.length())
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * max_step_height, point - Vector3.UP * max_step_height, 1)
		var tread := get_world_3d().direct_space_state.intersect_ray(query)
		if tread.is_empty() or not tread.collider is StaticBody3D or tread.normal.y < floor_cos:
			return false
		height = tread.position.y - global_position.y
	if height <= 0.01 or height > max_step_height:
		return false
	global_position += motion + Vector3.UP * height
	return true


func cancel_attack(reset_cooldown: bool = true) -> void:
	_iai_hold = -1.0
	_dash_left = 0.0
	attack_animation.stop()
	if reset_cooldown:
		attack_cooldown.stop()
	attack_active = false
	attack_pivot.hide()
	$AttackPivot/Trail.hide()
	$Model.scale = Vector3.ONE
	_hit_ids.clear()
	_update_sprite()


func _notice(message: String, duration := 0.6) -> void:
	$CombatNotice.text = message
	$CombatNotice.pixel_size = 0.0068 if message.contains("\n") else 0.009
	_notice_left = duration


func defend_hit(attacker: Node3D) -> bool:
	if is_dead or _invulnerable_timer > 0:
		return false
	if _parry_left > 0:
		var perfect := _parry_left >= 0.14
		if perfect:
			if perfect_parry.has_connections():
				perfect_parry.emit()
			else:
				feedback.slow_parry()
		_parry_left = 0.0
		attack_cooldown.stop()
		if stance == Stance.SPRING:
			health = mini(max_health, health + 8)
			health_changed.emit(health, max_health)
		_charge(25)
		var push := (attacker.global_position - global_position).normalized()
		if attacker.has_method("take_sword_hit"):
			attacker.call("take_sword_hit", attack_damage, push, 50, false)
		else:
			attacker.call("take_damage", attack_damage, push)
		feedback.strike(attacker, true)
		_notice("Phản đòn hoàn hảo!" if perfect else "Phản đòn!")
		return true
	if is_rolling and _roll_elapsed < minf(0.12, roll_invulnerability_duration):
		if stance == Stance.WIND:
			_special_cooldown = maxf(0.0, _special_cooldown - 3.0)
		perfect_dodge.emit()
		_counter_left = 1.6
		roll_cooldown.stop()
		_notice("Né hoàn hảo · Chém x2")
		return true
	return false


func _aim_direction(direction: Vector3) -> Vector3:
	if shamak_left <= 0.0:
		return direction
	return direction.rotated(Vector3.UP, deg_to_rad(35.0) * sin(shamak_left * 8.0))


func _start_attack(mouse_position: Vector2, special := false, iai := false) -> void:
	if _parry_left > 0:
		return
	if is_rolling or is_jumping or not is_on_floor() or not is_instance_valid(camera) or not attack_cooldown.is_stopped() or attack_animation.is_playing():
		return
	var ground := Plane(Vector3.UP, global_position.y)
	var intersection: Variant = ground.intersects_ray(
		camera.project_ray_origin(mouse_position), camera.project_ray_normal(mouse_position)
	)
	if intersection == null:
		return
	var point: Vector3 = intersection
	var direction := (point - global_position).slide(Vector3.UP)
	if direction.is_zero_approx():
		return
	cancel_jump()
	attack_direction = _aim_direction(direction.normalized())
	_last_direction = attack_direction
	attack_pivot.rotation.y = atan2(-attack_direction.x, -attack_direction.z)
	_set_facing(mouse_position - camera.unproject_position(global_position))
	velocity.x = 0.0
	velocity.z = 0.0
	_hit_ids.clear()
	attack_active = false
	_iai_hold = -1.0
	_executing = false
	_iai = iai
	var dash := not special and not iai and Input.is_action_pressed("sprint") and _dash_cooldown <= 0.0
	if dash:
		_dash_left = 0.18
		_dash_cooldown = DASH_COOLDOWN
	feedback.slash(special or iai or dash, rank_level(), stance)
	_special = special
	attack_pivot.scale = Vector3.ONE * (1.65 if special else (1.35 if iai else 1.0))
	if special:
		_special_cooldown = SPECIAL_COOLDOWN
		_combo_left = 0.0
		_notice("Nguyệt trảm")
	elif iai:
		_combo_left = 0.0
		_notice("Iai · Bạt kiếm")
	else:
		_combo = _combo % 3 + 1 if _combo_left > 0 else 1
		_combo_left = 1.05
		if _combo > 1:
			_notice("Liên trảm · %d" % _combo, 0.45)
	if dash:
		_notice("Lướt chém")
	attack_cooldown.start()
	attack_started.emit(&"special" if special else (&"iai" if iai else &"slash"))
	attack_animation.play("slash", -1.0, 1.6 if iai else 1.0)
	attack_animation.advance(0.0)
	_weapon_drawn = true
	_weapon_transition = &""
	_sheathe_remaining = 1.0
	_update_sprite()


func cancel_roll(reset_cooldown: bool = true) -> void:
	roll_duration.stop()
	if reset_cooldown:
		roll_cooldown.stop()
	_finish_roll()


func _start_roll() -> void:
	if _parry_left > 0:
		return
	if is_rolling or is_jumping or not roll_cooldown.is_stopped() or not is_on_floor() or not is_instance_valid(camera):
		return
	cancel_jump()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	roll_direction = _camera_direction(input).normalized() if not input.is_zero_approx() else _last_direction
	if not input.is_zero_approx():
		_set_facing(input)
	_last_direction = roll_direction
	cancel_attack(false)
	is_rolling = true
	_roll_elapsed = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	_update_sprite()
	roll_duration.start()
	roll_cooldown.start()


func _finish_roll() -> void:
	if not is_rolling:
		return
	is_rolling = false
	velocity.x = 0.0
	velocity.z = 0.0
	var step_height := model.position.y
	model.transform = _model_rest
	if max_step_height > 0.0:
		model.position.y = step_height
	sprite.transform = _sprite_rest
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_update_sprite()


func _start_jump() -> void:
	if _parry_left > 0:
		return
	if is_jumping or is_rolling or attack_animation.is_playing() or not is_on_floor():
		return
	is_jumping = true
	_jump_elapsed = 0.0
	_landing_remaining = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	velocity.y = jump_speed


func cancel_jump() -> void:
	is_jumping = false
	_jump_elapsed = 0.0
	_landing_remaining = 0.0
	velocity.y = 0.0
	jump_animation.stop()
	model.scale = Vector3.ONE


func reset_movement() -> void:
	_pull_left = 0.0
	_crystal_left = 0.0
	if _crystal_shell:
		_crystal_shell.hide()
	shamak_left = 0.0
	_counter_left = 0.0
	_parry_left = 0.0
	_notice_left = 0.0
	_combo_left = 0.0
	_cast_lock = 0.0
	_reset_confirm_left = 0.0
	cancel_attack()
	cancel_roll()
	cancel_jump()
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_hurt_remaining = 0.0
	_weapon_drawn = false
	_weapon_transition = &""
	_sheathe_remaining = -1.0
	_gait_phase = 0.0
	model.position.y = _model_rest.origin.y
	_update_sprite()


func _camera_direction(input: Vector2) -> Vector3:
	if not is_instance_valid(camera):
		return Vector3(input.x, 0.0, input.y)
	var right := camera.global_basis.x
	var backward := camera.global_basis.z
	right.y = 0.0
	backward.y = 0.0
	return right.normalized() * input.x + backward.normalized() * input.y


func _apply_attack_hits() -> void:
	attack_hitbox.force_shapecast_update()
	for index in range(attack_hitbox.get_collision_count()):
		var target := attack_hitbox.get_collider(index) as Node3D
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var identity := target.get_instance_id()
		if _hit_ids.has(identity):
			continue
		var offset := (target.global_position - global_position).slide(Vector3.UP)
		if not offset.is_zero_approx() and offset.normalized().dot(attack_direction) < cos(deg_to_rad(90.0 if _special else 65.0)):
			continue
		var line := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 0.8, target.global_position + Vector3.UP * 0.8, 1
		)
		if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
			continue
		_hit_ids.append(identity)
		var normal := not _special and not _iai
		var multiplier: float = 3.0 if _iai else 2.5
		if normal:
			multiplier = [1.0, 1.25, 1.75][_combo - 1]
		if stance == Stance.FLAME and _combo == 3 and normal:
			multiplier += 0.5
		if _counter_left > 0.0 and normal:
			multiplier *= 2.0
			_counter_left = 0.0
		var critical := randf() < critical_chance
		if critical:
			multiplier *= critical_multiplier
			_notice("Chí mạng!")
		_charge(15)
		var finishing := normal and target.has_method("posture_broken") and bool(target.call("posture_broken"))
		feedback.strike(target, finishing or critical or not normal or _combo == 3)
		var hit_damage := roundi(attack_damage * multiplier)
		# Bản test web: mỗi nhát chém vào Subaru gây sát thương ngẫu nhiên 50–100.
		if OS.has_feature("web") and target.get("title") != null and String(target.get("title")).begins_with("Subaru"):
			hit_damage = randi_range(50, 100)
		if target.has_method("take_sword_hit"):
			var pressure := 35 if _special or _combo == 3 else 20
			if _iai:
				pressure = 60
			if target.call("take_sword_hit", hit_damage, attack_direction, pressure, normal):
				if not _executing:
					_executing = true
					_execution_arc_played = false
					_sheathe_remaining = 0.0
				_notice("Kết liễu!")
				_invulnerable_timer = maxf(_invulnerable_timer, 0.35)
		else:
			target.call("take_damage", hit_damage, attack_direction)


func _set_facing(input: Vector2) -> void:
	if not input.is_zero_approx():
		var sector := posmod(roundi(input.angle() / (PI / 4.0)), FACING_DIRECTIONS.size())
		facing = FACING_DIRECTIONS[sector]


func _can_hold_iai() -> bool:
	return (is_on_floor() and not is_rolling and not is_jumping and not attack_animation.is_playing()
		and _weapon_transition != &"draw" and _hurt_remaining <= 0.0 and _parry_left <= 0.0
		and _cast_lock <= 0.0 and _crystal_left <= 0.0
		and Input.get_vector("move_left", "move_right", "move_forward", "move_backward").is_zero_approx())


func _toggle_weapon() -> void:
	if is_rolling or is_jumping or not is_on_floor() or attack_animation.is_playing() or not _weapon_transition.is_empty():
		return
	if not Input.get_vector("move_left", "move_right", "move_forward", "move_backward").is_zero_approx():
		return
	_manual_sheath = _weapon_drawn
	_weapon_transition = &"sheath" if _weapon_drawn else &"draw"
	_weapon_elapsed = 0.0
	_sheathe_remaining = -1.0
	_update_sprite()


func _update_sprite(delta: float = 0.0, distance: float = 0.0) -> void:
	sprite.flip_h = false
	sprite.offset = SPRITE_OFFSET
	if is_dead:
		_show_sprite_time("death", _death_elapsed)
	elif attack_animation.is_playing():
		var elapsed := attack_animation.current_animation_position
		# Khớp frame gây sát thương với cửa sổ hitbox 0,09–0,23 giây hiện có.
		var clip_time: float
		if _executing:
			# Giữ kiếm ở điểm chạm, chém trả rồi thu kiếm ngay sau khi hết clip.
			if elapsed < 0.23:
				clip_time = 11.0 / 60.0
			elif elapsed < 0.30:
				clip_time = remap(elapsed, 0.23, 0.30, 11.0 / 60.0, 7.0 / 60.0)
			else:
				if not _execution_arc_played:
					feedback.execution_arc()
					_execution_arc_played = true
				clip_time = remap(elapsed, 0.30, 0.42, 7.0 / 60.0, 25.0 / 60.0)
		elif elapsed < 0.09:
			clip_time = remap(elapsed, 0.0, 0.09, 0.0, 10.0 / 60.0)
		elif elapsed < 0.23:
			clip_time = remap(elapsed, 0.09, 0.23, 10.0 / 60.0, 12.0 / 60.0)
		else:
			clip_time = remap(elapsed, 0.23, 0.42, 12.0 / 60.0, 25.0 / 60.0)
		_show_sprite_time("attack", clip_time)
	elif _hurt_remaining > 0.0:
		_show_sprite_time("hurt", 0.25 - _hurt_remaining)
	elif is_rolling:
		_show_sprite_time("dodge", _roll_elapsed / roll_duration.wait_time * (20.0 / 60.0))
	elif is_jumping:
		var frame_index := 2 if velocity.y > 0.0 else 3
		if _jump_elapsed < 0.1:
			frame_index = 0 if _jump_elapsed < 0.05 else 1
		_show_sprite_frame("jump", frame_index)
		# Chỉ dùng độ cao vật lý, bù phần bay đã vẽ sẵn trong frame.
		sprite.offset.y -= JUMP_FRAME_LIFT[frame_index]
	elif _landing_remaining > 0.0:
		_show_sprite_frame("jump", 4)
	elif distance > 0.001 and Vector2(velocity.x, velocity.z).length() > 0.1:
		_weapon_drawn = false
		_weapon_transition = &""
		var running := Input.is_action_pressed("sprint")
		_show_sprite_time("run" if running else "walk", _gait_phase * (0.4 if running else 0.8))
	elif not _weapon_transition.is_empty():
		_weapon_elapsed += delta
		_show_sprite_time(String(_weapon_transition), _weapon_elapsed)
		if _weapon_elapsed >= 0.45:
			_weapon_drawn = _weapon_transition == &"draw"
			_weapon_transition = &""
			if _manual_sheath and not _weapon_drawn:
				weapon_sheathed.emit()
	elif _weapon_drawn:
		_play_sprite_loop("armed_idle")
		if _sheathe_remaining >= 0.0:
			_sheathe_remaining -= delta
			if _sheathe_remaining <= 0.0:
				_manual_sheath = false
				_weapon_transition = &"sheath"
				_weapon_elapsed = 0.0
	else:
		_play_sprite_loop("idle")


func _sprite_clip(action: String) -> StringName:
	return StringName(action + "_" + SPRITE_DIRECTIONS[FACING_DIRECTIONS.find(facing)])


func _play_sprite_loop(action: String) -> void:
	var clip := _sprite_clip(action)
	if sprite.animation != clip or not sprite.is_playing():
		sprite.play(clip)


func _show_sprite_frame(action: String, frame_index: int, progress: float = 0.0) -> void:
	sprite.animation = _sprite_clip(action)
	sprite.pause()
	sprite.set_frame_and_progress(frame_index, progress)


func _show_sprite_time(action: String, elapsed: float) -> void:
	var clip := _sprite_clip(action)
	var frames := sprite.sprite_frames
	var count := frames.get_frame_count(clip)
	var speed := frames.get_animation_speed(clip)
	for index in range(count):
		var duration := frames.get_frame_duration(clip, index) / speed
		if elapsed < duration or index == count - 1:
			_show_sprite_frame(action, index, clampf(elapsed / duration, 0.0, 1.0))
			return
		elapsed -= duration


func pull_to(point: Vector3) -> void:
	var before := health
	take_damage(10, Vector3.ZERO)
	if health < before and not is_dead:
		_pull_target = point
		_pull_left = 0.4
		_notice("Unseen Grip", 0.5)


func hit_by_minya(direction: Vector3, crystal: Mesh) -> void:
	var before := health
	take_damage(16, direction, true)
	if health >= before or is_dead:
		return
	_crystal_left = 0.85
	velocity.x = 0.0
	velocity.z = 0.0
	_knockback_velocity = Vector3.ZERO
	if not _crystal_shell:
		_crystal_shell = MeshInstance3D.new()
		_crystal_shell.mesh = crystal
		_crystal_shell.position.y = 0.9
		_crystal_shell.scale = Vector3(3.6, 2.6, 3.6)
		add_child(_crystal_shell)
	_crystal_shell.show()
	_notice("Minya · Hóa tinh thể", _crystal_left)


func take_damage(amount: int, direction: Vector3, magic := false) -> void:
	if is_dead or amount <= 0 or _invulnerable_timer > 0.0:
		return
	if is_rolling and _roll_elapsed < roll_invulnerability_duration:
		return
	_combo_left = 0.0
	health = maxi(health - maxi(1, amount - (0 if magic else defense)), 0)
	health_changed.emit(health, max_health)
	cancel_attack(false)
	cancel_roll(false)
	_weapon_drawn = false
	_weapon_transition = &""
	var kb_dir := direction.slide(Vector3.UP)
	if not kb_dir.is_zero_approx():
		_knockback_velocity = kb_dir.normalized() * 4.5
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	sprite.modulate = Color(1.8, 0.35, 0.35, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	if health == 0:
		is_dead = true
		_invulnerable_timer = 0.0
		reset_movement()
		_death_elapsed = 0.0
		_update_sprite()
		died.emit()
		get_tree().create_timer(1.5).timeout.connect(_revive_at_spawn)
		return
	_invulnerable_timer = 0.7
	_hurt_remaining = 0.25
	_update_sprite()


func drink_potion() -> void:
	if is_dead or health >= max_health or potions <= 0:
		return
	potions -= 1
	potion_used.emit()
	health = mini(health + POTION_HEAL, max_health)
	health_changed.emit(health, max_health)


func respawn() -> void:
	is_dead = false
	health = max_health
	_invulnerable_timer = 0.0
	reset_movement()
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	sprite.modulate = Color.WHITE
	_update_sprite()
	health_changed.emit(health, max_health)


func _revive_at_spawn() -> void:
	if not is_dead:
		return
	global_transform = _spawn_transform
	respawn()
	reset_physics_interpolation()
	_invulnerable_timer = 1.0


func _effect_root() -> Node:
	var scene := get_tree().current_scene
	return scene if is_instance_valid(scene) else get_parent()


func _glow_material(color: Color, alpha_fade := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha_fade or color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _ground_point(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * 3.0, point - Vector3.UP * 4.0, 1
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		return hit_pos + Vector3.UP * 0.06
	return Vector3(point.x, global_position.y + 0.06, point.z)


func _spell_aim_point(max_range: float) -> Vector3:
	var direction := _last_direction
	var distance := max_range * 0.7
	if is_instance_valid(camera):
		var mouse_pos := get_viewport().get_mouse_position()
		var ground := Plane(Vector3.UP, global_position.y)
		var intersection: Variant = ground.intersects_ray(
			camera.project_ray_origin(mouse_pos), camera.project_ray_normal(mouse_pos)
		)
		if intersection != null:
			var hit_point: Vector3 = intersection
			var offset := (hit_point - global_position).slide(Vector3.UP)
			if not offset.is_zero_approx():
				direction = offset.normalized()
				distance = minf(offset.length(), max_range)
				_set_facing(mouse_pos - camera.unproject_position(global_position))
	_last_direction = direction
	direction = _aim_direction(direction)
	var start := global_position + Vector3.UP * 0.85
	var desired := global_position + direction * distance
	var query := PhysicsRayQueryParameters3D.create(start, desired + Vector3.UP * 0.85, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var wall_pos: Vector3 = hit["position"]
		return (wall_pos - direction * 0.35).slide(Vector3.UP) + Vector3.UP * global_position.y
	return desired


func _has_clear_line(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		from + Vector3.UP * 0.85, to + Vector3.UP * 0.85, 1
	)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _enemies_in_radius(center: Vector3, radius: float, check_los := true) -> Array[Node3D]:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center + Vector3.UP * 0.8)
	query.collision_mask = 4
	var found: Array[Node3D] = []
	var seen: Array[int] = []
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 24):
		var target := hit.get("collider") as Node3D
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var id := target.get_instance_id()
		if seen.has(id) or int(target.get("health")) <= 0:
			continue
		if absf(target.global_position.y - center.y) > 2.4:
			continue
		if check_los and not _has_clear_line(center, target.global_position):
			continue
		seen.append(id)
		found.append(target)
	return found


func _charge(amount: int) -> void:
	GameMenu.supplies.energy = mini(100, GameMenu.supplies.energy + amount)


func _ultimate() -> void:
	if not is_physics_processing() or is_dead or not is_on_floor() or is_rolling or attack_animation.is_playing() or _cast_lock > 0:
		return
	if GameMenu.supplies.energy < 100:
		_notice("Thiên Kiếm · %d/100" % GameMenu.supplies.energy)
		return
	var targets := _enemies_in_radius(global_position, 7.0)
	if targets.is_empty():
		_notice("Không có địch trong tầm")
		return
	GameMenu.supplies.energy = 0
	_cast_lock = 0.7
	_invulnerable_timer = maxf(_invulnerable_timer, 0.7)
	attack_started.emit(&"ultimate")
	ultimate_cast.emit()
	var flash := Node3D.new()
	_effect_root().add_child(flash)
	var gold := Color("ffcf68")
	var damage := attack_damage * 4
	for enemy in targets:
		var foot := _ground_point(enemy.global_position)
		_spawn_bolt_flash(flash, foot, gold)
		_bolt_segment(flash, foot, foot + Vector3(2, 7, 0), 0.13, gold)
		_bolt_segment(flash, foot, foot + Vector3(-2, 7, 0), 0.09, Color.WHITE)
		enemy.call("take_damage", damage, (foot - global_position).normalized(), true, gold)
	var fade := flash.create_tween()
	fade.tween_interval(0.28)
	fade.tween_callback(flash.queue_free)
	_play_spell_sound(Spell.LIGHTNING, 0.65)
	_shake_camera(0.12)
	_notice("Thiên Kiếm · %d mục tiêu" % targets.size(), 1.1)


func _cast_spell(spell: int) -> void:
	if is_dead or _parry_left > 0.0 or is_rolling or attack_animation.is_playing() or not is_on_floor():
		return
	var remaining := float(_spell_cooldowns[spell])
	if remaining > 0.0:
		_notice("%s · %.1f s" % [SPELL_NAMES[spell], remaining], 0.8)
		return
	if _cast_lock > 0.0:
		return
	if spell == Spell.HEAL and health >= max_health:
		_notice("Sinh lực đã đầy", 0.9)
		return
	var cooldown: float = float(SPELL_BASE_COOLDOWNS[spell]) * spell_cooldown_scale()
	spell_durations[spell] = cooldown
	_spell_cooldowns[spell] = cooldown
	_cast_lock = 0.18
	if spell != Spell.HEAL:
		attack_started.emit(StringName(SPELL_NAMES[spell]))
	match spell:
		Spell.FIRE:
			_cast_fireball()
		Spell.ICE:
			_cast_ice()
		Spell.LIGHTNING:
			_cast_lightning()
		Spell.HEAL:
			_cast_heal()


func _summon_spirit() -> void:
	_spirit = OmniLight3D.new()
	_spirit.name = "FireSpirit"
	_spirit.light_color = Color("ffae59")
	_spirit.omni_range = 7.0
	_spirit.light_energy = 4.5
	_spirit.position = Vector3(0.85, 1.65, 0)
	if is_instance_valid(camera):
		_spirit.basis = camera.global_basis
		_spirit.position = camera.global_basis.x * 0.85 + Vector3.UP * 1.65
	add_child(_spirit)

	var noise := NoiseTexture2D.new()
	noise.width = 64
	noise.height = 128
	noise.seamless = true
	noise.noise = FastNoiseLite.new()
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://assets/shaders/flame.gdshader")
	fire.set_shader_parameter("flow_noise", noise)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.78)
	quad.material = fire
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spirit.add_child(flame)

	var pupil := QuadMesh.new()
	pupil.size = Vector2(0.035, 0.075)
	pupil.material = _glow_material(Color("512114"))
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		eye.mesh = pupil
		eye.position = Vector3(side * 0.055, -0.20, 0.01)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spirit.add_child(eye)


func _cast_fireball() -> void:
	var target_point := _spell_aim_point(FIRE_RANGE)
	var direction := (target_point - global_position).slide(Vector3.UP)
	if direction.is_zero_approx():
		direction = _last_direction
	else:
		direction = direction.normalized()
	_last_direction = direction
	var root := Node3D.new()
	var outer := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	sphere.material = _glow_material(Color(1.0, 0.42, 0.14, 0.72), true)
	outer.mesh = sphere
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer)
	var core := MeshInstance3D.new()
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.15
	core_sphere.height = 0.3
	core_sphere.material = _glow_material(Color("ffe078"))
	core.mesh = core_sphere
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color("ff8030")
	light.light_energy = 1.8
	light.omni_range = 4.2
	root.add_child(light)
	var trail := CPUParticles3D.new()
	var ember := BoxMesh.new()
	ember.size = Vector3(0.08, 0.08, 0.08)
	ember.material = _glow_material(Color("ffae42"))
	trail.mesh = ember
	trail.amount = 14
	trail.lifetime = 0.24
	trail.direction = -direction
	trail.spread = 35.0
	trail.gravity = Vector3.UP * 1.6
	trail.initial_velocity_min = 0.8
	trail.initial_velocity_max = 2.0
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(trail)
	var spawn := global_position + Vector3.UP * 0.95 + direction * 0.65
	_effect_root().add_child(root)
	root.global_position = spawn
	_projectiles.append({
		"node": root,
		"pos": spawn,
		"dir": direction,
		"traveled": 0.0,
		"life": 0.95,
	})
	_play_spell_sound(Spell.FIRE)
	_notice("Hỏa Cầu", 0.65)


func _update_projectiles(delta: float) -> void:
	if _projectiles.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	var index := _projectiles.size() - 1
	while index >= 0:
		var proj := _projectiles[index]
		var node := proj["node"] as Node3D
		if not is_instance_valid(node):
			_projectiles.remove_at(index)
			index -= 1
			continue
		var pos: Vector3 = proj["pos"]
		var dir: Vector3 = proj["dir"]
		var step := FIRE_SPEED * delta
		var next_pos := pos + dir * step
		var traveled: float = float(proj["traveled"]) + step
		var life: float = float(proj["life"]) - delta
		var explode := false
		var explode_pos := next_pos
		var wall_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos, next_pos, 1))
		if not wall_hit.is_empty():
			var hit_pos: Vector3 = wall_hit["position"]
			explode_pos = hit_pos - dir * 0.25
			explode = true
		if not explode:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = sphere
			query.transform = Transform3D(Basis.IDENTITY, pos.lerp(next_pos, 0.5))
			query.collision_mask = 4
			for hit: Dictionary in space.intersect_shape(query, 8):
				var target := hit.get("collider") as Node3D
				if is_instance_valid(target) and target.has_method("take_damage") and int(target.get("health")) > 0:
					explode_pos = next_pos
					explode = true
					break
		if explode or traveled >= FIRE_RANGE or life <= 0.0:
			_explode_fireball(explode_pos)
			node.queue_free()
			_projectiles.remove_at(index)
		else:
			proj["pos"] = next_pos
			proj["traveled"] = traveled
			proj["life"] = life
			node.global_position = next_pos
		index -= 1


func _explode_fireball(center: Vector3) -> void:
	var dmg := roundi((attack_damage * 1.15 + 10.0) * spell_damage_multiplier())
	var burn_tick := 4 + _talent_rank(0) * 2
	var ground_center := _ground_point(center)
	spell_impact.emit(&"fire", ground_center)
	for enemy in _enemies_in_radius(ground_center, FIRE_RADIUS, true):
		var push := (enemy.global_position - ground_center).slide(Vector3.UP)
		var push_dir := push.normalized() if not push.is_zero_approx() else _last_direction
		if enemy.has_method("apply_burn"):
			enemy.call("apply_burn", FIRE_BURN_DURATION, burn_tick)
		if is_instance_valid(enemy):
			_charge(10)
			enemy.call("take_damage", dmg, push_dir, true, Color("ff8838"))
	var vfx := Node3D.new()
	var shell := MeshInstance3D.new()
	var blast := SphereMesh.new()
	blast.radius = 0.5
	blast.height = 1.0
	var blast_mat := _glow_material(Color(1.0, 0.44, 0.12, 0.85), true)
	blast.material = blast_mat
	shell.mesh = blast
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(shell)
	var light := OmniLight3D.new()
	light.light_color = Color("ff7828")
	light.light_energy = 3.2
	light.omni_range = 6.0
	vfx.add_child(light)
	var sparks := CPUParticles3D.new()
	var shard := BoxMesh.new()
	shard.size = Vector3(0.09, 0.09, 0.09)
	shard.material = _glow_material(Color("ffd058"))
	sparks.mesh = shard
	sparks.one_shot = true
	sparks.amount = 22
	sparks.lifetime = 0.36
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 140.0
	sparks.initial_velocity_min = 2.8
	sparks.initial_velocity_max = 6.5
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(sparks)
	_effect_root().add_child(vfx)
	vfx.global_position = center
	sparks.restart()
	var tween := vfx.create_tween().set_parallel(true)
	tween.tween_property(shell, "scale", Vector3.ONE * (FIRE_RADIUS * 1.9), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast_mat, "albedo_color:a", 0.0, 0.28)
	tween.tween_property(light, "light_energy", 0.0, 0.32)
	tween.chain().tween_interval(0.15)
	tween.chain().tween_callback(vfx.queue_free)
	_shake_camera(0.075)


func _cast_ice() -> void:
	var center := _ground_point(_spell_aim_point(ICE_RANGE))
	spell_impact.emit(&"ice", center)
	var dmg := roundi((attack_damage * 0.9 + 6.0) * spell_damage_multiplier())
	var slow_duration := 3.0 + _talent_rank(1) * 0.8
	for enemy in _enemies_in_radius(center, ICE_RADIUS, true):
		var push := (enemy.global_position - center).slide(Vector3.UP)
		var push_dir := push.normalized() if not push.is_zero_approx() else _last_direction
		if enemy.has_method("apply_slow"):
			enemy.call("apply_slow", slow_duration)
		if is_instance_valid(enemy):
			_charge(10)
			enemy.call("take_damage", dmg, push_dir, true, Color("4eeaff"))
	var vfx := Node3D.new()
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.05
	var disc_mat := _glow_material(Color(0.45, 0.88, 1.0, 0.58), true)
	cyl.material = disc_mat
	disc.mesh = cyl
	disc.scale = Vector3(0.25, 1.0, 0.25)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(disc)
	var shard_mat := _glow_material(Color(0.75, 0.96, 1.0, 0.92), true)
	for i in 8:
		var angle := float(i) * TAU / 8.0 + randf_range(-0.18, 0.18)
		var radius := randf_range(0.65, ICE_RADIUS * 0.82)
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.18
		cone.height = randf_range(0.9, 1.5)
		cone.radial_segments = 5
		cone.material = shard_mat
		spike.mesh = cone
		spike.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		spike.rotation = Vector3(randf_range(-0.22, 0.22), angle, randf_range(-0.22, 0.22))
		spike.scale = Vector3(1.0, 0.1, 1.0)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx.add_child(spike)
		var spike_tween := vfx.create_tween()
		spike_tween.tween_property(spike, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		spike_tween.tween_property(spike, "position:y", 0.35, 0.14)
	var light := OmniLight3D.new()
	light.light_color = Color("7ce8ff")
	light.light_energy = 2.4
	light.omni_range = 5.5
	light.position.y = 0.8
	vfx.add_child(light)
	var frost := CPUParticles3D.new()
	var flake := BoxMesh.new()
	flake.size = Vector3(0.07, 0.07, 0.07)
	flake.material = _glow_material(Color("d6f8ff"))
	frost.mesh = flake
	frost.one_shot = true
	frost.amount = 24
	frost.lifetime = 0.55
	frost.explosiveness = 0.9
	frost.direction = Vector3.UP
	frost.spread = 80.0
	frost.gravity = Vector3(0.0, -2.5, 0.0)
	frost.initial_velocity_min = 1.6
	frost.initial_velocity_max = 4.2
	frost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(frost)
	_effect_root().add_child(vfx)
	vfx.global_position = center
	frost.restart()
	var tween := vfx.create_tween().set_parallel(true)
	tween.tween_property(disc, "scale", Vector3(ICE_RADIUS, 1.0, ICE_RADIUS), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(disc_mat, "albedo_color:a", 0.0, 0.62).set_delay(0.12)
	tween.tween_property(shard_mat, "albedo_color:a", 0.0, 0.42).set_delay(0.28)
	tween.tween_property(light, "light_energy", 0.0, 0.55)
	tween.chain().tween_callback(vfx.queue_free)
	_play_spell_sound(Spell.ICE)
	_notice("Hàn Băng", 0.65)


func _cast_lightning() -> void:
	var aim_point := _ground_point(_spell_aim_point(LIGHTNING_RANGE))
	var primary: Node3D = null
	var best_distance := INF
	for enemy in _enemies_in_radius(aim_point, 4.0, false):
		if not _has_clear_line(global_position, enemy.global_position):
			continue
		var d := (enemy.global_position - aim_point).slide(Vector3.UP).length()
		if d < best_distance:
			best_distance = d
			primary = enemy
	var vfx := Node3D.new()
	_effect_root().add_child(vfx)
	spell_impact.emit(&"lightning", aim_point if primary == null else _ground_point(primary.global_position))
	if primary == null:
		_spawn_bolt(vfx, aim_point + Vector3.UP * 7.5, aim_point, Color("d8f0ff"), 0.14)
		_spawn_bolt_flash(vfx, aim_point, Color("7cc4ff"))
		_play_spell_sound(Spell.LIGHTNING)
		_notice("Thiên Lôi", 0.65)
		_shake_camera(0.06)
		var empty_tween := vfx.create_tween()
		empty_tween.tween_interval(0.32)
		empty_tween.tween_callback(vfx.queue_free)
		return
	var max_chains := 2 + _talent_rank(1)
	var base_dmg := (attack_damage * 1.35 + 12.0) * spell_damage_multiplier()
	var targets: Array[Node3D] = [primary]
	var used_ids: Array[int] = [primary.get_instance_id()]
	var current := primary
	for _hop in max_chains:
		var next_target: Node3D = null
		var next_distance := INF
		for candidate in _enemies_in_radius(current.global_position, LIGHTNING_CHAIN_RADIUS, true):
			var cid := candidate.get_instance_id()
			if used_ids.has(cid):
				continue
			var d := (candidate.global_position - current.global_position).slide(Vector3.UP).length()
			if d < next_distance:
				next_distance = d
				next_target = candidate
		if next_target == null:
			break
		targets.append(next_target)
		used_ids.append(next_target.get_instance_id())
		current = next_target
	var prev_pos := primary.global_position + Vector3.UP * 0.9
	_spawn_bolt(vfx, _ground_point(primary.global_position) + Vector3.UP * 7.5, prev_pos, Color("eef7ff"), 0.16)
	_spawn_bolt_flash(vfx, _ground_point(primary.global_position), Color("7ec8ff"))
	for i in targets.size():
		var target := targets[i]
		if not is_instance_valid(target):
			continue
		var target_pos := target.global_position + Vector3.UP * 0.9
		if i > 0:
			_spawn_bolt(vfx, prev_pos, target_pos, Color("8cd2ff"), 0.11)
			_spawn_bolt_flash(vfx, _ground_point(target.global_position), Color("7ec8ff"))
		var dmg := roundi(base_dmg * pow(0.82, i))
		if target.has_method("apply_shock"):
			target.call("apply_shock", LIGHTNING_SHOCK_DURATION)
		if is_instance_valid(target):
			_charge(10)
			target.call("take_damage", dmg, Vector3.ZERO, false, Color("d69bff"))
		prev_pos = target_pos
	var tween := vfx.create_tween()
	tween.tween_interval(0.32)
	tween.tween_callback(vfx.queue_free)
	_play_spell_sound(Spell.LIGHTNING)
	_shake_camera(0.095)
	_notice("Thiên Lôi" if targets.size() == 1 else "Thiên Lôi · %d mục tiêu" % targets.size(), 0.75)


func _spawn_bolt(parent: Node3D, from: Vector3, to: Vector3, color: Color, thickness: float) -> void:
	var segments := 5
	var prev := from
	for i in range(1, segments + 1):
		var t := float(i) / float(segments)
		var point := from.lerp(to, t)
		if i < segments:
			point += Vector3(randf_range(-0.35, 0.35), randf_range(-0.12, 0.12), randf_range(-0.35, 0.35))
		_bolt_segment(parent, prev, point, thickness, color)
		prev = point


func _bolt_segment(parent: Node3D, a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 0.01:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, thickness, length)
	var mat := _glow_material(color, true)
	mesh.material = mat
	var seg := MeshInstance3D.new()
	seg.mesh = mesh
	seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(seg)
	var dir := delta / length
	var up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.99 else Vector3.UP
	seg.global_transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)
	var tween := seg.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)


func _spawn_bolt_flash(parent: Node3D, center: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.2
	light.omni_range = 5.5
	parent.add_child(light)
	light.global_position = center + Vector3.UP * 0.7
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.85
	cyl.bottom_radius = 0.85
	cyl.height = 0.04
	var mat := _glow_material(Color(color.r, color.g, color.b, 0.75), true)
	cyl.material = mat
	ring.mesh = cyl
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = center
	var tween := ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.9, 1.0, 1.9), 0.22)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.tween_property(light, "light_energy", 0.0, 0.2)


func _cast_heal() -> void:
	spell_impact.emit(&"heal", global_position)
	var heal_amount := 28 + _talent_rank(2) * 12 + (rank_level() - 1) * 4
	var before := health
	health = mini(health + heal_amount, max_health)
	var restored := health - before
	health_changed.emit(health, max_health)
	var vfx := Node3D.new()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.74
	var ring_mat := _glow_material(Color(0.42, 0.96, 0.66, 0.9), true)
	torus.material = ring_mat
	ring.mesh = torus
	ring.position.y = 0.15
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color("6ff2a8")
	light.light_energy = 2.0
	light.omni_range = 4.2
	light.position.y = 1.0
	vfx.add_child(light)
	var motes := CPUParticles3D.new()
	var dot := BoxMesh.new()
	dot.size = Vector3(0.08, 0.08, 0.08)
	dot.material = _glow_material(Color("b6ffd2"))
	motes.mesh = dot
	motes.one_shot = true
	motes.amount = 18
	motes.lifetime = 0.68
	motes.explosiveness = 0.55
	motes.direction = Vector3.UP
	motes.spread = 28.0
	motes.gravity = Vector3(0.0, 0.8, 0.0)
	motes.initial_velocity_min = 1.4
	motes.initial_velocity_max = 2.8
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(motes)
	add_child(vfx)
	motes.restart()
	var tween := vfx.create_tween().set_parallel(true)
	tween.tween_property(ring, "position:y", 1.85, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "scale", Vector3(1.3, 1.0, 1.3), 0.62)
	tween.tween_property(ring_mat, "albedo_color:a", 0.0, 0.62)
	tween.tween_property(light, "light_energy", 0.0, 0.65)
	tween.chain().tween_interval(0.35)
	tween.chain().tween_callback(vfx.queue_free)
	_play_spell_sound(Spell.HEAL)
	_notice("Cam Lộ · +%d sinh lực" % restored, 1.1)


func _shake_camera(kick: float) -> void:
	if not is_instance_valid(camera) or not GameMenu.camera_shake:
		return
	var tween := create_tween()
	tween.tween_property(camera, "h_offset", kick, 0.025)
	tween.tween_property(camera, "h_offset", -kick * 0.5, 0.035)
	tween.tween_property(camera, "h_offset", 0.0, 0.06)


func _build_spell_sounds() -> void:
	var rate := 22050
	for spell in 4:
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		var duration := 0.42 if spell == Spell.HEAL else 0.34
		var count := int(rate * duration)
		var pcm := PackedByteArray()
		pcm.resize(count * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + spell
		var low := 0.0
		for i in count:
			var t := float(i) / float(rate)
			var noise := rng.randf_range(-1.0, 1.0)
			low += (noise - low) * 0.14
			var sample := 0.0
			match spell:
				Spell.FIRE:
					sample = (low * 0.9 + noise * 0.25) * exp(-5.0 * t) * (1.0 - exp(-45.0 * t))
				Spell.ICE:
					sample = (sin(TAU * 1120.0 * t) + 0.6 * sin(TAU * 1680.0 * t)) * 0.28 * exp(-9.0 * t) + noise * 0.22 * exp(-22.0 * t)
				Spell.LIGHTNING:
					sample = noise * 0.55 * exp(-18.0 * t) + low * 0.65 * exp(-4.8 * t) + 0.2 * sin(TAU * 110.0 * t) * exp(-9.0 * t)
				Spell.HEAL:
					var freq := 523.25 if t < 0.13 else (659.25 if t < 0.26 else 783.99)
					var local_t := t - 0.26 if t >= 0.26 else (t - 0.13 if t >= 0.13 else t)
					sample = (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t)) * 0.24 * exp(-5.2 * local_t)
			pcm.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
		stream.data = pcm
		_spell_sounds[spell] = stream


func _play_spell_sound(spell: int, pitch := 1.0) -> void:
	if not _spell_sounds.has(spell):
		return
	_spell_audio.stream = _spell_sounds[spell]
	_spell_audio.pitch_scale = pitch
	_spell_audio.play()
