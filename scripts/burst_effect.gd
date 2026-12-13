class_name BurstEffect
extends Node2D
## A quick expanding ring, used where a boulder lands.

var radius := 50.0
var tint := Color(0.9, 0.8, 0.6)
var _age := 0.0
const LIFE := 0.35

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := _age / LIFE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * t), Color(tint.r * 0.6, tint.g * 0.55, tint.b * 0.5, 0.35 * (1.0 - t)))
	draw_arc(Vector2.ZERO, radius * t, 0.0, TAU, 32, Color(tint.r, tint.g, tint.b, 1.0 - t), 3.0)
