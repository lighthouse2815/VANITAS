extends StaticBody3D

signal died

@export_range(1, 1000, 1) var max_health: int = 60

@onready var model: Node3D = $Model
@onready var sprite: Sprite3D = $Model/Sprite
@onready var health_label: Label3D = $HealthLabel
@onready var damage_label: Label3D = $DamageLabel

var health: int
var _hit_tween: Tween
var _popup_tween: Tween


func _ready() -> void:
	health = max_health
	health_label.text = "Quỷ tro · %d/%d" % [health, max_health]


func take_damage(amount: int, direction: Vector3) -> void:
	if health <= 0 or amount <= 0:
		return
	var damage := mini(amount, health)
	health -= damage
	health_label.text = "Quỷ tro · %d/%d" % [health, max_health]
	if is_instance_valid(_popup_tween):
		_popup_tween.kill()
	damage_label.text = "−%d" % damage
	damage_label.modulate = Color(1, 0.84, 0.55, 1)
	damage_label.position.y = 2.65
	damage_label.show()
	_popup_tween = create_tween().set_parallel(true)
	_popup_tween.tween_property(damage_label, "position:y", 3.15, 0.45)
	_popup_tween.tween_property(damage_label, "modulate:a", 0.0, 0.45)
	_popup_tween.chain().tween_callback(damage_label.hide)
	if is_instance_valid(_hit_tween):
		_hit_tween.kill()
	if health == 0:
		set_deferred("collision_layer", 0)
		$IdleAnimation.stop()
		health_label.hide()
		$Shadow.hide()
		var death := create_tween().set_parallel(true)
		death.tween_property(sprite, "modulate:a", 0.0, 0.32)
		death.tween_property(sprite, "position:y", 0.2, 0.32)
		death.chain().tween_callback(queue_free)
		died.emit()
		return
	sprite.modulate = Color(3.0, 2.2, 1.2, 1)
	model.scale = Vector3(0.9, 0.96, 0.9)
	model.position = direction * 0.12
	_hit_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	_hit_tween.tween_property(model, "scale", Vector3.ONE, 0.18)
	_hit_tween.tween_property(model, "position", Vector3.ZERO, 0.18)
