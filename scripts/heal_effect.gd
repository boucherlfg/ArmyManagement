class_name HealEffect
extends Node2D
## A quick green beam with a plus sign, from a priest to the soldier being healed.

var start := Vector2.ZERO
var end := Vector2.ZERO
var _age := 0.0
const LIFE := 0.45

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := _age / LIFE
	var fade := 1.0 - t
	draw_line(start, end, Color(0.4, 1.0, 0.5, 0.55 * fade), 3.0)
	var top := end + Vector2(0, -22.0 - 18.0 * t)
	draw_line(top + Vector2(-6, 0), top + Vector2(6, 0), Color(0.5, 1.0, 0.6, fade), 3.0)
	draw_line(top + Vector2(0, -6), top + Vector2(0, 6), Color(0.5, 1.0, 0.6, fade), 3.0)
