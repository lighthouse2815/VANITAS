extends Node
## Hệ thống đồng hành cho VANITAS: đồng đội hỗ trợ chiến đấu, thú cưng và cưỡi ngựa.
## Gắn vào nút Player trong _ready() bằng:
##   add_child(preload("res://scripts/companions.gd").new())
## Phím tắt chỉ dùng B (Shift+B cho thú cưng) và V để tránh xung đột phím phép.

enum AllyMode { SOLDIER, WOLF, BOTH, NONE }
enum PetMode { CAT, DOG, RABBIT, NONE }
enum ActorKind { SOLDIER, WOLF, PET }
enum Facing { FRONT, BACK, SIDE }

const ALLY_MODE_NAMES := [
	"Lính hộ vệ",
	"Sói đồng hành",
	"Lính + Sói",
	"Ẩn đồng đội",
]
const PET_MODE_NAMES := [
	"Mèo mướp",
	"Chó vàng",
	"Thỏ nâu",
	"Ẩn thú cưng",
]

# --- Tài nguyên có sẵn trong repository ---
const SHADOW_SHADER := preload("res://assets/shaders/ground_shadow.gdshader")
const SLASH_SHADER := preload("res://assets/shaders/slash.gdshader")

# Đồng đội 1: Lính hộ vệ (2840_KenKuSoldier_Mle)
const SOLDIER_IDLE_FR := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nidl_FR.tres")
const SOLDIER_IDLE_BK := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nidl_BK.tres")
const SOLDIER_IDLE_LS := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nidl_LS.tres")
const SOLDIER_WALK_FR := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nwlk_FR.tres")
const SOLDIER_WALK_BK := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nwlk_BK.tres")
const SOLDIER_WALK_LS := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nwlk_LS.tres")
const SOLDIER_RUN_FR := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nrun_FR.tres")
const SOLDIER_RUN_BK := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nrun_BK.tres")
const SOLDIER_RUN_LS := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Nrun_LS.tres")
const SOLDIER_ATTACK_RAW := preload("res://assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_Batk_SWD_LS_adds.tres")

# Đồng đội 2: Sói đồng hành (5005_KarPartnerWolf_Oth)
const WOLF_IDLE_FR := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nidl_FR.tres")
const WOLF_IDLE_BK := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nidl_BK.tres")
const WOLF_IDLE_LS := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nidl_LS.tres")
const WOLF_WALK_FR := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nwlk_FR.tres")
const WOLF_WALK_BK := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nwlk_BK.tres")
const WOLF_WALK_LS := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nwlk_LS.tres")
const WOLF_RUN_FR := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nrun_FR.tres")
const WOLF_RUN_BK := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nrun_BK.tres")
const WOLF_RUN_LS := preload("res://assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_Nrun_LS.tres")

# Thú cưng: Mèo mướp, Chó vàng, Thỏ nâu
const CAT_IDLE := preload("res://assets/octopath/animations/Character/Resource/Animal/6008_Cat_A/ChrAnimTX_Cat_A_Nidl.tres")
const DOG_IDLE := preload("res://assets/octopath/animations/Character/Resource/NPC/3100_NonDog001_Oth/ChrNpcTX_NonDog001_Oth_Nidl_LS.tres")
const DOG_WALK := preload("res://assets/octopath/animations/Character/Resource/NPC/3100_NonDog001_Oth/ChrNpcTX_NonDog001_Oth_Nwlk_LS.tres")
const RABBIT_IDLE := preload("res://assets/octopath/animations/Character/Resource/Animal/6010_Rabbit_A/ChrAnimTX_Rabbit_A_Nidl.tres")

# Ngựa nâu có yên (3110_NonHorse001_Oth) — chỉ có góc ngang LS (đứng và đi).
# Thiếu sprite phi nước đại (Nrun), thiếu góc trước/sau (FR/BK) và thiếu sprite ronin ngồi yên.
const HORSE_IDLE_LS := preload("res://assets/octopath/animations/Character/Resource/NPC/3110_NonHorse001_Oth/ChrNpcTX_NonHorse001_Oth_Nidl_LS.tres")
const HORSE_WALK_LS := preload("res://assets/octopath/animations/Character/Resource/NPC/3110_NonHorse001_Oth/ChrNpcTX_NonHorse001_Oth_Nwlk_LS.tres")

# --- Thông số cân bằng ---
const WORLD_LAYER_MASK := 1
const ENEMY_LAYER_MASK := 4

const HORSE_MOVE_SPEED := 7.8
const HORSE_RUN_SPEED := 11.5
const HORSE_PIXEL_SIZE := 0.019
const HORSE_IDLE_OFFSET_Y := 53.0
const HORSE_WALK_OFFSET_Y := 41.0
const HORSE_SADDLE_OFFSET_X := 6.0
const HORSE_RIDER_LIFT := 0.56
const HORSE_DEPTH_BEHIND_RIDER := 0.08

const SOLDIER_PIXEL_SIZE := 0.0215
const SOLDIER_DAMAGE := 12
const SOLDIER_REACH := 1.95
const SOLDIER_AGGRO_RANGE := 9.5
const SOLDIER_ATTACK_DURATION := 0.38
const SOLDIER_ATTACK_COOLDOWN := 1.1
const SOLDIER_SPEED := 5.2
# Batk_SWD_LS_adds.tres có 2 frame đầu trống; nhân vật nằm thấp về bên trái ô 256×128.
const SOLDIER_ATTACK_START_FRAME := 2
const SOLDIER_ATTACK_OFFSET_X := 33.0
const SOLDIER_ATTACK_OFFSET_Y := 62.0

const WOLF_PIXEL_SIZE := 0.0175
const WOLF_DAMAGE := 9
const WOLF_REACH := 1.75
const WOLF_AGGRO_RANGE := 10.0
const WOLF_ATTACK_DURATION := 0.26
const WOLF_ATTACK_COOLDOWN := 0.85
const WOLF_SPEED := 6.2

const PET_PIXEL_SIZE := 0.019
const PET_SPEED := 4.8

const FOLLOW_DEADZONE := 0.45
const LEASH_DISTANCE := 11.5
const TELEPORT_DISTANCE := 14.0
const MAX_VERTICAL_GAP := 4.0
const BLOCKED_SNAP_TIME := 1.2
const TOAST_DURATION := 2.4

# Giữ lựa chọn đồng hành khi chuyển cảnh trong cùng phiên chơi (cùng quy ước player.gd).
static var ally_mode: int = AllyMode.SOLDIER
static var pet_mode: int = PetMode.CAT
static var riding_horse: bool = false


class Actor extends RefCounted:
	var kind: int = ActorKind.PET
	var root: Node3D
	var sprite: AnimatedSprite3D
	var shadow: MeshInstance3D
	var slash_mesh: MeshInstance3D
	var active: bool = false
	var pixel_size: float = 0.02
	var damage: int = 0
	var reach: float = 1.8
	var aggro_range: float = 0.0
	var attack_duration: float = 0.3
	var attack_cooldown: float = 1.0
	var move_speed: float = 5.0
	var slot_right: float = -1.5
	var slot_back: float = 0.9
	var flank_angle: float = 0.0
	var flip_h: bool = false
	var facing: int = Facing.FRONT
	var current_clip: SpriteFrames
	var target: Node3D
	var attack_timer: float = 0.0
	var cooldown_timer: float = 0.0
	var slash_timer: float = 0.0
	var did_hit: bool = false
	var hit_flash_timer: float = 0.0
	var hop_phase: float = 0.0
	var blocked_timer: float = 0.0
	var lunge_dir: Vector3 = Vector3.ZERO
	var idle_fr: SpriteFrames
	var idle_bk: SpriteFrames
	var idle_ls: SpriteFrames
	var walk_fr: SpriteFrames
	var walk_bk: SpriteFrames
	var walk_ls: SpriteFrames
	var run_fr: SpriteFrames
	var run_bk: SpriteFrames
	var run_ls: SpriteFrames
	var attack_ls: SpriteFrames


var _player: CharacterBody3D
var _player_model: Node3D
var _player_sprite: AnimatedSprite3D
var _world_parent: Node3D
var _actors_ready: bool = false

var _soldier: Actor
var _wolf: Actor
var _pet: Actor
var _actors: Array[Actor] = []

var _horse_root: Node3D
var _horse_sprite: AnimatedSprite3D
var _horse_shadow: MeshInstance3D
var _horse_facing_right: bool = false
var _horse_anim_time: float = 0.0
var _horse_applied: bool = false
var _player_sprite_rest_y: float = 0.0
var _base_move_speed: float = 4.5
var _base_run_speed: float = 7.5

var _soldier_attack_trimmed: SpriteFrames
var _shadow_material: ShaderMaterial
var _slash_material: ShaderMaterial
var _sparks: CPUParticles3D
var _query_shape: SphereShape3D

var _hit_audio: AudioStreamPlayer
var _hoof_audio: AudioStreamPlayer
var _toggle_audio: AudioStreamPlayer

var _hud_layer: CanvasLayer
var _hud_label: Label
var _toast_text: String = ""
var _toast_timer: float = 0.0
var _enemy_scan_timer: float = 0.0
var _cached_enemies: Array[Node3D] = []


func _ready() -> void:
	process_priority = 10
	process_physics_priority = 10
	_player = get_parent() as CharacterBody3D
	if _player == null:
		push_warning("companions.gd cần được gắn làm con của Player (CharacterBody3D).")
		set_process(false)
		set_physics_process(false)
		return
	_player_model = _player.get_node_or_null("Model") as Node3D
	_player_sprite = _player.get_node_or_null("Model/Sprite") as AnimatedSprite3D
	if _player_sprite != null:
		_player_sprite_rest_y = _player_sprite.position.y
	_base_move_speed = float(_player.get("move_speed"))
	_base_run_speed = float(_player.get("run_speed"))

	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = SHADOW_SHADER
	_slash_material = ShaderMaterial.new()
	_slash_material.shader = SLASH_SHADER
	_soldier_attack_trimmed = _trim_attack_frames(SOLDIER_ATTACK_RAW, SOLDIER_ATTACK_START_FRAME)
	_query_shape = SphereShape3D.new()
	_query_shape.radius = maxf(SOLDIER_AGGRO_RANGE, WOLF_AGGRO_RANGE) + 1.5

	_setup_audio()
	_setup_hud()
	if _player.has_signal("footstep"):
		_player.connect("footstep", _on_player_footstep)

	call_deferred("_attach_world_nodes")


func _exit_tree() -> void:
	_restore_player_stats_and_sprite()
	for actor: Actor in _actors:
		if is_instance_valid(actor.root):
			actor.root.queue_free()
	_actors.clear()
	if is_instance_valid(_horse_root):
		_horse_root.queue_free()
	if is_instance_valid(_sparks):
		_sparks.queue_free()
	if is_instance_valid(_hud_layer):
		_hud_layer.queue_free()


func _attach_world_nodes() -> void:
	if not is_inside_tree() or not is_instance_valid(_player):
		return
	_world_parent = _player.get_parent() as Node3D
	if _world_parent == null:
		return

	_soldier = _create_actor(
		ActorKind.SOLDIER,
		"CompanionSoldier",
		SOLDIER_PIXEL_SIZE,
		Vector2(1.0, 0.72),
		SOLDIER_DAMAGE,
		SOLDIER_REACH,
		SOLDIER_AGGRO_RANGE,
		SOLDIER_ATTACK_DURATION,
		SOLDIER_ATTACK_COOLDOWN,
		SOLDIER_SPEED,
		-1.55,
		0.85,
		-0.55
	)
	_soldier.idle_fr = SOLDIER_IDLE_FR
	_soldier.idle_bk = SOLDIER_IDLE_BK
	_soldier.idle_ls = SOLDIER_IDLE_LS
	_soldier.walk_fr = SOLDIER_WALK_FR
	_soldier.walk_bk = SOLDIER_WALK_BK
	_soldier.walk_ls = SOLDIER_WALK_LS
	_soldier.run_fr = SOLDIER_RUN_FR
	_soldier.run_bk = SOLDIER_RUN_BK
	_soldier.run_ls = SOLDIER_RUN_LS
	_soldier.attack_ls = _soldier_attack_trimmed
	_attach_slash_mesh(_soldier)

	_wolf = _create_actor(
		ActorKind.WOLF,
		"CompanionWolf",
		WOLF_PIXEL_SIZE,
		Vector2(1.25, 0.68),
		WOLF_DAMAGE,
		WOLF_REACH,
		WOLF_AGGRO_RANGE,
		WOLF_ATTACK_DURATION,
		WOLF_ATTACK_COOLDOWN,
		WOLF_SPEED,
		1.55,
		0.85,
		0.55
	)
	_wolf.idle_fr = WOLF_IDLE_FR
	_wolf.idle_bk = WOLF_IDLE_BK
	_wolf.idle_ls = WOLF_IDLE_LS
	_wolf.walk_fr = WOLF_WALK_FR
	_wolf.walk_bk = WOLF_WALK_BK
	_wolf.walk_ls = WOLF_WALK_LS
	_wolf.run_fr = WOLF_RUN_FR
	_wolf.run_bk = WOLF_RUN_BK
	_wolf.run_ls = WOLF_RUN_LS

	_pet = _create_actor(
		ActorKind.PET,
		"CompanionPet",
		PET_PIXEL_SIZE,
		Vector2(0.7, 0.5),
		0,
		0.0,
		0.0,
		0.0,
		0.0,
		PET_SPEED,
		-0.85,
		1.45,
		0.0
	)

	_actors = [_soldier, _wolf, _pet]
	_create_horse()
	_create_sparks()
	_actors_ready = true

	_apply_modes(true)
	if riding_horse:
		_apply_mount_visual(true)
	_refresh_hud()


func _create_actor(
	kind: int,
	node_name: String,
	px_size: float,
	shadow_size: Vector2,
	dmg: int,
	reach_dist: float,
	aggro: float,
	atk_dur: float,
	atk_cd: float,
	speed: float,
	slot_r: float,
	slot_b: float,
	flank: float
) -> Actor:
	var actor := Actor.new()
	actor.kind = kind
	actor.pixel_size = px_size
	actor.damage = dmg
	actor.reach = reach_dist
	actor.aggro_range = aggro
	actor.attack_duration = atk_dur
	actor.attack_cooldown = atk_cd
	actor.move_speed = speed
	actor.slot_right = slot_r
	actor.slot_back = slot_b
	actor.flank_angle = flank

	actor.root = Node3D.new()
	actor.root.name = node_name
	actor.root.visible = false
	_world_parent.add_child(actor.root)

	actor.sprite = AnimatedSprite3D.new()
	actor.sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	actor.sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	actor.sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	actor.sprite.alpha_scissor_threshold = 0.4
	actor.sprite.shaded = true
	actor.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.sprite.pixel_size = px_size
	actor.root.add_child(actor.sprite)

	actor.shadow = _make_shadow(shadow_size)
	actor.root.add_child(actor.shadow)
	return actor


func _attach_slash_mesh(actor: Actor) -> void:
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.3, 2.3)
	plane.material = _slash_material
	mesh_instance.mesh = plane
	mesh_instance.position = Vector3(0.0, 0.85, 0.0)
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.visible = false
	actor.root.add_child(mesh_instance)
	actor.slash_mesh = mesh_instance


func _create_horse() -> void:
	_horse_root = Node3D.new()
	_horse_root.name = "CompanionHorse"
	_horse_root.visible = false
	_world_parent.add_child(_horse_root)

	_horse_sprite = AnimatedSprite3D.new()
	_horse_sprite.layers = 3
	_horse_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_horse_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_horse_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_horse_sprite.alpha_scissor_threshold = 0.4
	_horse_sprite.shaded = true
	_horse_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horse_sprite.pixel_size = HORSE_PIXEL_SIZE
	_horse_sprite.sprite_frames = HORSE_IDLE_LS
	_horse_sprite.offset = Vector2(-HORSE_SADDLE_OFFSET_X, HORSE_IDLE_OFFSET_Y)
	_horse_sprite.play(&"default")
	_horse_root.add_child(_horse_sprite)

	_horse_shadow = _make_shadow(Vector2(1.9, 0.88))
	_horse_shadow.top_level = true
	_horse_shadow.visible = false
	_horse_root.add_child(_horse_shadow)


func _create_sparks() -> void:
	_sparks = CPUParticles3D.new()
	_sparks.name = "CompanionSparks"
	var streak := BoxMesh.new()
	streak.size = Vector3(0.025, 0.12, 0.025)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffd573")
	streak.material = glow
	_sparks.mesh = streak
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 14
	_sparks.lifetime = 0.22
	_sparks.explosiveness = 1.0
	_sparks.direction = Vector3.UP
	_sparks.spread = 140.0
	_sparks.initial_velocity_min = 1.8
	_sparks.initial_velocity_max = 4.6
	_sparks.particle_flag_align_y = true
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_parent.add_child(_sparks)


func _make_shadow(size: Vector2) -> MeshInstance3D:
	var shadow_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = _shadow_material
	shadow_mesh.mesh = plane
	shadow_mesh.position = Vector3(0.0, 0.03, 0.0)
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow_mesh


func _setup_audio() -> void:
	_hit_audio = AudioStreamPlayer.new()
	_hit_audio.stream = _build_sound(0.18, 0)
	_hit_audio.volume_db = -5.0
	add_child(_hit_audio)

	_hoof_audio = AudioStreamPlayer.new()
	_hoof_audio.stream = _build_sound(0.11, 1)
	_hoof_audio.volume_db = -8.0
	add_child(_hoof_audio)

	_toggle_audio = AudioStreamPlayer.new()
	_toggle_audio.stream = _build_sound(0.16, 2)
	_toggle_audio.volume_db = -9.0
	add_child(_toggle_audio)


func _build_sound(duration: float, kind: int) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var sample_count: int = int(sound.mix_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 907 + kind * 131
	for i in range(sample_count):
		var t: float = float(i) / float(sound.mix_rate)
		var sample := 0.0
		var noise := rng.randf_range(-1.0, 1.0)
		if kind == 0:
			# Tiếng chém / cắn nhẹ của đồng đội.
			sample = noise * 0.35 * exp(-55.0 * t) + 0.25 * sin(560.0 * t) * exp(-30.0 * t)
		elif kind == 1:
			# Tiếng vó ngựa trầm ngắn.
			sample = (noise * 0.22 + sin(145.0 * t) * 0.55) * exp(-65.0 * t)
		else:
			# Tiếng còi/chuông gọi đồng hành nhẹ.
			var freq := lerpf(540.0, 760.0, t / maxf(duration, 0.01))
			sample = sin(TAU * freq * t) * 0.24 * exp(-12.0 * t)
		pcm.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	sound.data = pcm
	return sound


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "CompanionHUD"
	_hud_layer.layer = 6
	add_child(_hud_layer)

	_hud_label = Label.new()
	_hud_label.anchor_left = 1.0
	_hud_label.anchor_right = 1.0
	_hud_label.anchor_top = 1.0
	_hud_label.anchor_bottom = 1.0
	_hud_label.offset_left = -770.0
	_hud_label.offset_right = -276.0
	_hud_label.offset_top = -62.0
	_hud_label.offset_bottom = -20.0
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_label.add_theme_font_size_override("font_size", 16)
	_hud_label.add_theme_color_override("font_color", Color("f4dfad"))
	_hud_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_hud_label.add_theme_constant_override("shadow_offset_y", 2)
	_hud_label.add_theme_constant_override("outline_size", 5)
	_hud_layer.add_child(_hud_label)


func _show_toast(message: String) -> void:
	_toast_text = message
	_toast_timer = TOAST_DURATION
	_refresh_hud()


func _refresh_hud() -> void:
	if not is_instance_valid(_hud_label):
		return
	if _toast_timer > 0.0 and not _toast_text.is_empty():
		_hud_label.text = _toast_text
		_hud_label.modulate = Color(1.0, 0.93, 0.72, clampf(_toast_timer / 0.45, 0.0, 1.0))
		return
	var horse_tag := "Đang cưỡi" if riding_horse else "Xuống ngựa"
	_hud_label.text = "B · %s   |   Shift+B · %s   |   V · %s" % [
		ALLY_MODE_NAMES[ally_mode],
		PET_MODE_NAMES[pet_mode],
		horse_tag,
	]
	_hud_label.modulate = Color(0.95, 0.89, 0.76, 0.78)


func _unhandled_input(event: InputEvent) -> void:
	if not _actors_ready or not is_instance_valid(_player) or get_tree().paused:
		return
	if bool(_player.get("is_dead")):
		return
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.alt_pressed or key_event.ctrl_pressed or key_event.meta_pressed:
		return
	var code: int = key_event.physical_keycode
	if code == KEY_B:
		if key_event.shift_pressed:
			pet_mode = (pet_mode + 1) % PET_MODE_NAMES.size()
			_apply_modes(false)
			_play_toggle(1.22 if pet_mode != PetMode.NONE else 0.78)
			_show_toast("Thú cưng: " + PET_MODE_NAMES[pet_mode])
		else:
			ally_mode = (ally_mode + 1) % ALLY_MODE_NAMES.size()
			_apply_modes(false)
			_play_toggle(1.0 if ally_mode != AllyMode.NONE else 0.72)
			_show_toast("Đồng đội: " + ALLY_MODE_NAMES[ally_mode])
		get_viewport().set_input_as_handled()
	elif code == KEY_V:
		if not riding_horse and _is_player_busy_for_mount():
			_show_toast("Đợi hết đòn đánh hoặc cú lăn để lên ngựa")
			get_viewport().set_input_as_handled()
			return
		riding_horse = not riding_horse
		_apply_mount_visual(false)
		_play_toggle(0.88 if riding_horse else 0.68)
		_show_toast("Đã lên ngựa (tốc độ cao)" if riding_horse else "Đã xuống ngựa")
		get_viewport().set_input_as_handled()


func _is_player_busy_for_mount() -> bool:
	if bool(_player.get("is_rolling")):
		return true
	var atk_anim := _player.get_node_or_null("AttackAnimation") as AnimationPlayer
	return atk_anim != null and atk_anim.is_playing()


func _play_toggle(pitch: float) -> void:
	if is_instance_valid(_toggle_audio):
		_toggle_audio.pitch_scale = pitch
		_toggle_audio.play()


func _on_player_footstep() -> void:
	if not riding_horse or not _actors_ready or not is_instance_valid(_player):
		return
	if bool(_player.get("is_dead")) or not _player.is_on_floor():
		return
	if is_instance_valid(_hoof_audio):
		_hoof_audio.pitch_scale = randf_range(0.9, 1.12)
		_hoof_audio.play()


func _apply_modes(force_snap: bool) -> void:
	if not _actors_ready:
		return
	var use_soldier := ally_mode == AllyMode.SOLDIER or ally_mode == AllyMode.BOTH
	var use_wolf := ally_mode == AllyMode.WOLF or ally_mode == AllyMode.BOTH
	var use_pet := pet_mode != PetMode.NONE

	if ally_mode == AllyMode.BOTH:
		_soldier.slot_right = -1.7
		_soldier.slot_back = 0.85
		_wolf.slot_right = 1.7
		_wolf.slot_back = 0.85
		_pet.slot_right = 0.0
		_pet.slot_back = 1.8
	elif ally_mode == AllyMode.SOLDIER:
		_soldier.slot_right = -1.55
		_soldier.slot_back = 0.85
		_pet.slot_right = 1.2
		_pet.slot_back = 1.1
	elif ally_mode == AllyMode.WOLF:
		_wolf.slot_right = 1.55
		_wolf.slot_back = 0.85
		_pet.slot_right = -1.2
		_pet.slot_back = 1.1
	else:
		_pet.slot_right = -1.1
		_pet.slot_back = 0.85

	_configure_pet_frames()

	var states := {
		_soldier: use_soldier,
		_wolf: use_wolf,
		_pet: use_pet,
	}
	for actor: Actor in _actors:
		var want: bool = bool(states[actor])
		var was_active := actor.active
		actor.active = want
		actor.root.visible = want
		if not want:
			_reset_actor_combat(actor)
		elif force_snap or not was_active:
			_snap_actor_to_slot(actor)
			_show_actor_clip(actor, actor.idle_fr, false)


func _configure_pet_frames() -> void:
	_pet.idle_fr = null
	_pet.idle_bk = null
	_pet.idle_ls = null
	_pet.walk_fr = null
	_pet.walk_bk = null
	_pet.walk_ls = null
	_pet.run_fr = null
	_pet.run_bk = null
	_pet.run_ls = null
	if pet_mode == PetMode.CAT:
		_pet.idle_fr = CAT_IDLE
		_pet.idle_ls = CAT_IDLE
		_pet.idle_bk = CAT_IDLE
	elif pet_mode == PetMode.DOG:
		_pet.idle_fr = DOG_IDLE
		_pet.idle_ls = DOG_IDLE
		_pet.idle_bk = DOG_IDLE
		_pet.walk_fr = DOG_WALK
		_pet.walk_ls = DOG_WALK
		_pet.walk_bk = DOG_WALK
	elif pet_mode == PetMode.RABBIT:
		_pet.idle_fr = RABBIT_IDLE
		_pet.idle_ls = RABBIT_IDLE
		_pet.idle_bk = RABBIT_IDLE
	if _pet.active and _pet.idle_fr != null:
		_pet.current_clip = null
		_show_actor_clip(_pet, _pet.idle_fr, false)


func _apply_mount_visual(from_scene_load: bool) -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_horse_root):
		return
	if riding_horse:
		if not _horse_applied:
			_base_move_speed = float(_player.get("move_speed"))
			_base_run_speed = float(_player.get("run_speed"))
			_horse_applied = true
		_player.set("move_speed", HORSE_MOVE_SPEED)
		_player.set("run_speed", HORSE_RUN_SPEED)
		_horse_root.visible = true
		if is_instance_valid(_horse_shadow):
			_horse_shadow.visible = true
		if not from_scene_load:
			_update_horse_visual(0.0)
	else:
		_restore_player_stats_and_sprite()


func _restore_player_stats_and_sprite() -> void:
	if is_instance_valid(_player) and _horse_applied:
		_player.set("move_speed", _base_move_speed)
		_player.set("run_speed", _base_run_speed)
	_horse_applied = false
	if is_instance_valid(_player_sprite):
		_player_sprite.position.y = _player_sprite_rest_y
	if is_instance_valid(_horse_root):
		_horse_root.visible = false
	if is_instance_valid(_horse_shadow):
		_horse_shadow.visible = false


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		_refresh_hud()
	if not _actors_ready or not is_instance_valid(_player):
		return
	if riding_horse and not bool(_player.get("is_dead")):
		_update_horse_visual(delta)


func _physics_process(delta: float) -> void:
	if is_instance_valid(_player) and not _player.is_physics_processing():
		return
	if not _actors_ready or not is_instance_valid(_player):
		return
	if bool(_player.get("is_dead")):
		if riding_horse:
			riding_horse = false
			_restore_player_stats_and_sprite()
			_refresh_hud()
		for actor: Actor in _actors:
			if actor.active:
				_reset_actor_combat(actor)
				_show_actor_clip(actor, actor.idle_fr, actor.flip_h)
		return

	if riding_horse and not _horse_applied:
		_apply_mount_visual(false)

	_enemy_scan_timer -= delta
	if _enemy_scan_timer <= 0.0:
		_enemy_scan_timer = 0.2
		_scan_nearby_enemies()

	for actor: Actor in _actors:
		if not actor.active:
			continue
		_tick_actor(actor, delta)


func _update_horse_visual(delta: float) -> void:
	if not is_instance_valid(_horse_root) or not is_instance_valid(_horse_sprite):
		return
	var cam := _active_camera()
	var cam_right := Vector3.RIGHT
	var cam_back := Vector3.BACK
	if cam != null:
		cam_right = cam.global_basis.x.slide(Vector3.UP)
		cam_back = cam.global_basis.z.slide(Vector3.UP)
		cam_right = cam_right.normalized() if cam_right.length_squared() > 0.0001 else Vector3.RIGHT
		cam_back = cam_back.normalized() if cam_back.length_squared() > 0.0001 else Vector3.BACK

	var vel := _player.velocity.slide(Vector3.UP)
	var speed := vel.length()
	var moving := speed > 0.25
	var sprinting := Input.is_action_pressed("sprint") and speed > HORSE_MOVE_SPEED * 0.85

	var screen_vx := vel.dot(cam_right)
	if absf(screen_vx) > 0.2:
		_horse_facing_right = screen_vx > 0.0
	else:
		var player_facing := str(_player.get("facing"))
		if player_facing.ends_with("right"):
			_horse_facing_right = true
		elif player_facing.ends_with("left"):
			_horse_facing_right = false

	_horse_anim_time += delta
	var target_frames: SpriteFrames = HORSE_WALK_LS if moving else HORSE_IDLE_LS
	var target_offset_y := HORSE_WALK_OFFSET_Y if moving else HORSE_IDLE_OFFSET_Y
	if _horse_sprite.sprite_frames != target_frames:
		_horse_sprite.sprite_frames = target_frames
		_horse_sprite.play(&"default")
	_horse_sprite.flip_h = _horse_facing_right
	_horse_sprite.offset = Vector2(
		HORSE_SADDLE_OFFSET_X if _horse_facing_right else -HORSE_SADDLE_OFFSET_X,
		target_offset_y
	)
	_horse_sprite.speed_scale = 1.65 if sprinting else (1.05 if moving else 1.0)

	var anchor := _player.get_global_transform_interpolated().origin
	if _player_model != null:
		anchor.y += _player_model.position.y
	_horse_root.global_position = anchor - cam_back * HORSE_DEPTH_BEHIND_RIDER

	if _player_sprite != null:
		var bob := 0.0
		if _player.is_on_floor():
			if sprinting:
				bob = 0.055 * absf(sin(_horse_anim_time * 14.0))
			elif moving:
				bob = 0.03 * absf(sin(_horse_anim_time * 9.0))
			else:
				bob = 0.015 * sin(_horse_anim_time * 3.0)
		_player_sprite.position.y = _player_sprite_rest_y + HORSE_RIDER_LIFT + bob

	if is_instance_valid(_horse_shadow):
		var ground := _probe_ground(anchor + Vector3.UP * 0.25, 8.0)
		_horse_shadow.visible = not ground.is_empty()
		if not ground.is_empty():
			var hit_pos: Vector3 = ground["position"]
			_horse_shadow.global_position = hit_pos + Vector3.UP * 0.028
			var lift := maxf(anchor.y - hit_pos.y, 0.0)
			_horse_shadow.scale = Vector3.ONE * (1.0 + minf(lift, 3.0) * 0.18)


func _tick_actor(actor: Actor, delta: float) -> void:
	actor.cooldown_timer = maxf(0.0, actor.cooldown_timer - delta)
	if actor.hit_flash_timer > 0.0:
		actor.hit_flash_timer = maxf(0.0, actor.hit_flash_timer - delta)
		actor.sprite.modulate = Color(1.5, 1.35, 0.9, 1.0) if actor.hit_flash_timer > 0.0 else Color.WHITE
	if actor.slash_timer > 0.0:
		actor.slash_timer = maxf(0.0, actor.slash_timer - delta)
		if actor.slash_mesh != null:
			actor.slash_mesh.visible = actor.slash_timer > 0.0

	var player_pos := _player.global_position
	var to_player := (player_pos - actor.root.global_position).slide(Vector3.UP)
	var dist_to_player := to_player.length()
	var dy_to_player := absf(player_pos.y - actor.root.global_position.y)

	if dist_to_player > TELEPORT_DISTANCE or dy_to_player > MAX_VERTICAL_GAP:
		_snap_actor_to_slot(actor)
		return

	if dist_to_player > 3.5 and not _has_line_of_sight(actor.root.global_position, player_pos):
		actor.blocked_timer += delta
		if actor.blocked_timer >= BLOCKED_SNAP_TIME:
			_snap_actor_to_slot(actor)
			return
	else:
		actor.blocked_timer = 0.0

	if actor.attack_timer > 0.0:
		_tick_actor_attack(actor, delta)
		return

	if actor.kind != ActorKind.PET:
		if dist_to_player > LEASH_DISTANCE:
			actor.target = null
		else:
			if not _is_valid_enemy(actor.target):
				actor.target = _pick_enemy(actor)
			elif _horizontal_dist(actor.target.global_position, player_pos) > LEASH_DISTANCE + 0.5:
				actor.target = null

		if actor.target != null:
			_tick_actor_combat(actor, delta)
			return

	_tick_actor_follow(actor, delta)


func _tick_actor_combat(actor: Actor, delta: float) -> void:
	var enemy_pos := actor.target.global_position
	var offset := (enemy_pos - actor.root.global_position).slide(Vector3.UP)
	var dist := offset.length()
	var has_los := _has_line_of_sight(actor.root.global_position, enemy_pos)

	if dist <= actor.reach and has_los and actor.cooldown_timer <= 0.0:
		_start_actor_attack(actor, offset.normalized() if dist > 0.01 else Vector3.FORWARD)
		return

	var desired_dir := offset.normalized() if dist > 0.01 else Vector3.FORWARD
	if absf(actor.flank_angle) > 0.01 and dist > actor.reach * 0.9:
		desired_dir = desired_dir.rotated(Vector3.UP, actor.flank_angle * 0.35)
	var stop_dist := actor.reach * 0.78
	if dist > stop_dist or not has_los:
		var speed := actor.move_speed * (1.2 if dist > 3.5 else 1.0)
		var moved := _move_actor(actor, desired_dir, speed, delta)
		_update_actor_anim(actor, desired_dir, moved, speed > 3.8)
	else:
		_update_actor_anim(actor, offset, 0.0, false)


func _start_actor_attack(actor: Actor, dir: Vector3) -> void:
	actor.attack_timer = actor.attack_duration
	actor.cooldown_timer = actor.attack_cooldown
	actor.did_hit = false
	actor.lunge_dir = dir
	actor.hit_flash_timer = actor.attack_duration * 0.65

	var cam := _active_camera()
	var screen_dx := dir.dot(cam.global_basis.x.slide(Vector3.UP).normalized()) if cam != null else dir.x
	if absf(screen_dx) > 0.05:
		actor.flip_h = screen_dx > 0.0

	if actor.kind == ActorKind.SOLDIER and actor.attack_ls != null:
		_show_actor_clip(actor, actor.attack_ls, actor.flip_h, true)
		actor.sprite.offset = Vector2(
			-SOLDIER_ATTACK_OFFSET_X if actor.flip_h else SOLDIER_ATTACK_OFFSET_X,
			SOLDIER_ATTACK_OFFSET_Y
		)
	else:
		_update_actor_anim(actor, dir, 0.5, true)


func _tick_actor_attack(actor: Actor, delta: float) -> void:
	actor.attack_timer = maxf(0.0, actor.attack_timer - delta)
	var progress := 1.0 - (actor.attack_timer / maxf(actor.attack_duration, 0.01))

	if actor.kind == ActorKind.WOLF:
		# Sói lao nhẹ về trước khi cắn vì bộ sprite không có clip Batk riêng.
		var lunge_speed := 3.2 if progress < 0.5 else -1.8
		_move_actor(actor, actor.lunge_dir, lunge_speed, delta, false)

	if not actor.did_hit and progress >= 0.42:
		actor.did_hit = true
		if _is_valid_enemy(actor.target):
			var enemy_pos := actor.target.global_position
			var dist := _horizontal_dist(actor.root.global_position, enemy_pos)
			if dist <= actor.reach + 0.65 and _has_line_of_sight(actor.root.global_position, enemy_pos):
				var hit_dir := (enemy_pos - actor.root.global_position).slide(Vector3.UP)
				if hit_dir.is_zero_approx():
					hit_dir = actor.lunge_dir
				else:
					hit_dir = hit_dir.normalized()
				actor.target.call("take_damage", actor.damage, hit_dir)
				_trigger_attack_fx(actor, enemy_pos, hit_dir)

	if actor.attack_timer <= 0.0:
		actor.sprite.modulate = Color.WHITE
		if actor.kind == ActorKind.SOLDIER:
			_show_actor_clip(actor, _directional_clip(actor, false, false), actor.flip_h)


func _trigger_attack_fx(actor: Actor, enemy_pos: Vector3, hit_dir: Vector3) -> void:
	if actor.slash_mesh != null:
		actor.slash_mesh.rotation.y = atan2(-hit_dir.x, -hit_dir.z)
		actor.slash_mesh.visible = true
		actor.slash_timer = 0.2
	if is_instance_valid(_sparks):
		_sparks.global_position = enemy_pos.lerp(actor.root.global_position, 0.25) + Vector3.UP * 0.9
		_sparks.restart()
	if is_instance_valid(_hit_audio):
		_hit_audio.pitch_scale = randf_range(0.92, 1.15)
		_hit_audio.play()


func _tick_actor_follow(actor: Actor, delta: float) -> void:
	var slot := _desired_slot_position(actor)
	var offset := (slot - actor.root.global_position).slide(Vector3.UP)
	var dist := offset.length()
	if dist <= FOLLOW_DEADZONE:
		actor.sprite.position.y = lerpf(actor.sprite.position.y, 0.0, 1.0 - exp(-16.0 * delta))
		_update_actor_anim(actor, Vector3.ZERO, 0.0, false)
		return

	var player_speed := _player.velocity.slide(Vector3.UP).length()
	var base_follow := maxf(actor.move_speed, player_speed * 1.12)
	var speed := base_follow * (1.28 if dist > 3.5 else (0.72 if dist < 1.3 else 1.0))
	var dir := offset.normalized()
	var step := minf(dist, speed * delta)
	var moved := _move_actor(actor, dir, step / maxf(delta, 0.0001), delta)
	var running := moved > 0.01 and (speed > 4.2 or dist > 3.2)

	if actor.kind == ActorKind.PET and pet_mode != PetMode.DOG and moved > 0.005:
		actor.hop_phase += delta * (12.0 if running else 8.5)
		actor.sprite.position.y = absf(sin(actor.hop_phase)) * 0.14
	else:
		actor.sprite.position.y = lerpf(actor.sprite.position.y, 0.0, 1.0 - exp(-16.0 * delta))

	_update_actor_anim(actor, dir, moved, running)


func _move_actor(actor: Actor, dir: Vector3, speed: float, delta: float, slide: bool = true) -> float:
	if dir.length_squared() < 0.0001 or absf(speed) < 0.01:
		return 0.0
	var horiz := dir.slide(Vector3.UP).normalized()
	var travel := horiz * speed * delta
	var cur := actor.root.global_position
	var chosen := _try_step(cur, travel)
	if not chosen.is_finite() and slide:
		for angle: float in [PI * 0.42, -PI * 0.42]:
			var alt := travel.rotated(Vector3.UP, angle) * 0.78
			chosen = _try_step(cur, alt)
			if chosen.is_finite():
				break
	if not chosen.is_finite():
		return 0.0
	var moved := _horizontal_dist(cur, chosen)
	actor.root.global_position = chosen
	return moved


func _try_step(origin: Vector3, travel: Vector3) -> Vector3:
	if travel.length_squared() < 0.000001:
		return Vector3.INF
	var space := _player.get_world_3d().direct_space_state
	var waist_from := origin + Vector3.UP * 0.65
	var probe_dir := travel.normalized()
	var waist_to := waist_from + probe_dir * (travel.length() + 0.34)
	var waist_query := PhysicsRayQueryParameters3D.create(waist_from, waist_to, WORLD_LAYER_MASK)
	if not space.intersect_ray(waist_query).is_empty():
		return Vector3.INF

	var target_xz := origin + travel
	var ground := _probe_ground(target_xz + Vector3.UP * 1.4, 5.2)
	if ground.is_empty():
		return Vector3.INF
	var normal: Vector3 = ground["normal"]
	if normal.y < 0.65:
		return Vector3.INF
	var hit_pos: Vector3 = ground["position"]
	if absf(hit_pos.y - origin.y) > 1.35:
		return Vector3.INF
	return hit_pos


func _update_actor_anim(actor: Actor, move_dir: Vector3, moved_dist: float, running: bool) -> void:
	var moving := moved_dist > 0.004
	if moving and move_dir.length_squared() > 0.0001:
		var cam := _active_camera()
		var cam_right := cam.global_basis.x.slide(Vector3.UP).normalized() if cam != null else Vector3.RIGHT
		var cam_back := cam.global_basis.z.slide(Vector3.UP).normalized() if cam != null else Vector3.BACK
		var sx := move_dir.dot(cam_right)
		var sz := move_dir.dot(cam_back)
		if absf(sx) >= absf(sz) * 0.85:
			actor.facing = Facing.SIDE
			actor.flip_h = sx > 0.0
		elif sz > 0.0:
			actor.facing = Facing.FRONT
			actor.flip_h = false
		else:
			actor.facing = Facing.BACK
			actor.flip_h = false

	var clip := _directional_clip(actor, moving, running)
	_show_actor_clip(actor, clip, actor.flip_h)


func _directional_clip(actor: Actor, moving: bool, running: bool) -> SpriteFrames:
	var fr: SpriteFrames = actor.idle_fr
	var bk: SpriteFrames = actor.idle_bk
	var ls: SpriteFrames = actor.idle_ls
	if moving:
		if running and actor.run_fr != null:
			fr = actor.run_fr
			bk = actor.run_bk
			ls = actor.run_ls
		elif actor.walk_fr != null:
			fr = actor.walk_fr
			bk = actor.walk_bk
			ls = actor.walk_ls
	if actor.facing == Facing.SIDE and ls != null:
		return ls
	if actor.facing == Facing.BACK and bk != null:
		return bk
	return fr


func _show_actor_clip(actor: Actor, clip: SpriteFrames, flipped: bool, restart: bool = false) -> void:
	if clip == null or not is_instance_valid(actor.sprite):
		return
	actor.sprite.flip_h = flipped
	if actor.current_clip != clip or restart:
		actor.current_clip = clip
		actor.sprite.sprite_frames = clip
		var frame_tex := clip.get_frame_texture(&"default", 0)
		var frame_h: float = float(frame_tex.get_height()) if frame_tex != null else 32.0
		actor.sprite.offset = Vector2(0.0, frame_h * 0.5)
		actor.sprite.frame = 0
		actor.sprite.play(&"default")
	elif not actor.sprite.is_playing():
		actor.sprite.play(&"default")


func _desired_slot_position(actor: Actor) -> Vector3:
	var cam := _active_camera()
	var cam_right := Vector3.RIGHT
	var cam_back := Vector3.BACK
	if cam != null:
		cam_right = cam.global_basis.x.slide(Vector3.UP)
		cam_back = cam.global_basis.z.slide(Vector3.UP)
		cam_right = cam_right.normalized() if cam_right.length_squared() > 0.0001 else Vector3.RIGHT
		cam_back = cam_back.normalized() if cam_back.length_squared() > 0.0001 else Vector3.BACK
	return _player.global_position + cam_right * actor.slot_right + cam_back * actor.slot_back


func _snap_actor_to_slot(actor: Actor) -> void:
	_reset_actor_combat(actor)
	var player_pos := _player.global_position
	var desired := _desired_slot_position(actor)
	var space := _player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(
		player_pos + Vector3.UP * 0.7,
		desired + Vector3.UP * 0.7,
		WORLD_LAYER_MASK
	)
	var hit := space.intersect_ray(ray)
	var spawn := desired
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		var pullback := (player_pos - hit_pos).slide(Vector3.UP)
		if pullback.length() > 0.65:
			spawn = hit_pos + pullback.normalized() * 0.55
		else:
			spawn = player_pos
	var ground := _probe_ground(Vector3(spawn.x, player_pos.y + 1.4, spawn.z), 5.0)
	if not ground.is_empty():
		var gpos: Vector3 = ground["position"]
		actor.root.global_position = gpos
	else:
		actor.root.global_position = player_pos
	actor.root.reset_physics_interpolation()
	actor.blocked_timer = 0.0


func _reset_actor_combat(actor: Actor) -> void:
	actor.target = null
	actor.attack_timer = 0.0
	actor.did_hit = false
	actor.hit_flash_timer = 0.0
	actor.slash_timer = 0.0
	if is_instance_valid(actor.sprite):
		actor.sprite.modulate = Color.WHITE
		actor.sprite.position.y = 0.0
	if is_instance_valid(actor.slash_mesh):
		actor.slash_mesh.visible = false


func _scan_nearby_enemies() -> void:
	_cached_enemies.clear()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _query_shape
	query.transform = Transform3D(Basis.IDENTITY, _player.global_position + Vector3.UP * 0.8)
	query.collision_mask = ENEMY_LAYER_MASK
	query.exclude = [_player.get_rid()]
	var results := _player.get_world_3d().direct_space_state.intersect_shape(query, 16)
	for entry: Dictionary in results:
		var body := entry.get("collider") as Node3D
		if _is_valid_enemy(body) and not _cached_enemies.has(body):
			_cached_enemies.append(body)


func _pick_enemy(actor: Actor) -> Node3D:
	var best: Node3D
	var best_score := INF
	var player_pos := _player.global_position
	var actor_pos := actor.root.global_position
	for enemy: Node3D in _cached_enemies:
		if not _is_valid_enemy(enemy):
			continue
		var enemy_pos := enemy.global_position
		if absf(enemy_pos.y - player_pos.y) > 3.0:
			continue
		var d_player := _horizontal_dist(enemy_pos, player_pos)
		if d_player > actor.aggro_range:
			continue
		if not _has_line_of_sight(actor_pos, enemy_pos):
			continue
		var score := _horizontal_dist(enemy_pos, actor_pos) * 0.65 + d_player * 0.35
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _is_valid_enemy(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node) or node == _player:
		return false
	if not node.has_method("take_damage"):
		return false
	var hp_variant: Variant = node.get("health")
	if hp_variant == null:
		return false
	return int(hp_variant) > 0


func _probe_ground(origin: Vector3, depth: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + Vector3.DOWN * depth,
		WORLD_LAYER_MASK
	)
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


func _has_line_of_sight(from_pos: Vector3, to_pos: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		from_pos + Vector3.UP * 0.85,
		to_pos + Vector3.UP * 0.85,
		WORLD_LAYER_MASK
	)
	return _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _active_camera() -> Camera3D:
	var player_cam := _player.get("camera") as Camera3D
	if is_instance_valid(player_cam):
		return player_cam
	return get_viewport().get_camera_3d()


func _horizontal_dist(a: Vector3, b: Vector3) -> float:
	return (a - b).slide(Vector3.UP).length()


func _trim_attack_frames(source: SpriteFrames, start_index: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if not frames.has_animation(&"default"):
		frames.add_animation(&"default")
	else:
		frames.clear(&"default")
	frames.set_animation_loop(&"default", false)
	frames.set_animation_speed(&"default", source.get_animation_speed(&"default"))
	var count := source.get_frame_count(&"default")
	for i in range(start_index, count):
		frames.add_frame(
			&"default",
			source.get_frame_texture(&"default", i),
			source.get_frame_duration(&"default", i)
		)
	return frames
