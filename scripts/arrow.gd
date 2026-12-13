class_name Arrow
extends Node2D
## A flying arrow: homes in on its target and deals damage on arrival.

const SPEED := 420.0

var target: Unit
var damage := 1

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		queue_free()   # the target died while the arrow was in the air
		return
	var to := target.body_center() - global_position
	var dist := to.length()
	var step := SPEED * delta
	if dist <= step + 6.0:
		target.take_damage(damage, to.normalized())
		queue_free()
		return
	rotation = to.angle()
	global_position += to / dist * step

func _draw() -> void:
	# Drawn pointing along +x; the node is rotated toward its target.
	draw_line(Vector2(-9, 0), Vector2(7, 0), Color("7a5430"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -3), Vector2(12, 0), Vector2(7, 3)]), Color("d7dae0"))
	draw_line(Vector2(-9, 0), Vector2(-12, -3), Color("e8e8e8"), 1.5)
	draw_line(Vector2(-9, 0), Vector2(-12, 3), Color("e8e8e8"), 1.5)
