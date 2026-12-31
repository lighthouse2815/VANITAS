extends "res://scripts/enemy.gd"

@onready var barrier: MeshInstance3D = $Barrier

var _emm_damage := 0
var _emm_left := 0.0
var _emm_cooldown := 0.0


func _physics_process(delta: float) -> void:
	_emm_cooldown = maxf(0.0, _emm_cooldown - delta)
	if _emm_left > 0.0:
		_emm_left = maxf(0.0, _emm_left - delta)
		if _emm_left == 0.0:
			barrier.hide()
			_update_health_label()
	super(delta)


func take_damage(amount: int, direction: Vector3, stagger: bool = true, tint: Color = Color(1, 0.84, 0.55, 1)) -> void:
	if _emm_left > 0.0:
		return
	var before := health
	super(amount, direction, stagger, tint)
	if health <= 0 or _emm_cooldown > 0.0:
		return
	_emm_damage += before - health
	if _emm_damage >= 250:
		_emm_damage = 0
		_emm_left = 1.5
		_emm_cooldown = 12.0
		barrier.show()
		_update_health_label()


func _update_health_label() -> void:
	super()
	if _emm_left > 0.0:
		health_label.text += " · E.M.M"
