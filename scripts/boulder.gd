class_name Boulder
extends Node2D
## A stone lobbed by a catapult. It flies to the spot it was aimed at (arcing
## through the air) and bursts, hurting every enemy within `splash`.

const SPEED := 260.0

var destination := Vector2.ZERO
var damage := 6
var splash := 50.0
var enemy: Army
var _start := Vector2.ZERO
var _total := 1.0

func setup_flight() -> void:
	_start = global_position
	_total = maxf(1.0, _start.distance_to(destination))

func _process(delta: float) -> void:
	var to := destination - global_position
	var step := SPEED * delta
	if to.length() <= step:
		_burst()
		return
	global_position += to.normalized() * step
	queue_redraw()

func _burst() -> void:
	if enemy != null:
		for u in enemy.units:
			if u.alive and u.global_position.distance_to(destination) <= splash:
				var taken: float = 1.0   # armour doesn't help against falling rocks
				u.take_damage(maxi(1, roundi(damage * taken)), (u.global_position - destination).normalized())
	# A short dust ring where it landed.
	var puff := BurstEffect.new()
	puff.radius = splash
	get_parent().add_child(puff)
	puff.global_position = destination
	queue_free()

func _draw() -> void:
	# The stone rises and falls along an arc; its shadow stays on the ground.
	var progress := clampf(1.0 - global_position.distance_to(destination) / _total, 0.0, 1.0)
	var height := sin(progress * PI) * 70.0
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.25))
	draw_circle(Vector2(0, -height - 8.0), 7.0, Color("6f7076"))
	draw_circle(Vector2(-2, -height - 10.0), 2.5, Color("a1a3aa"))
