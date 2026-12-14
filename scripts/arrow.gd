class_name Arrow
extends Node2D
## A flying arrow. It flies in a straight line (no homing) and hits the first
## enemy it touches, so shooters have to lead their targets.

const SPEED := 420.0
const MAX_DISTANCE := 450.0
const HIT_MARGIN := 3.0     # added to a unit's radius when testing for a hit

var velocity := Vector2.ZERO
var damage := 1
var enemy: Army             # the army this arrow can hurt
var fire := false           # a mage's fireball instead of an arrow
var ignite := 0.0           # seconds of burning it inflicts
var _travelled := 0.0

# Where to aim so an arrow shot from `from` meets a target at `pos` that keeps
# moving at `vel`. Falls back to the target's current position if it can't be reached.
static func predict(from: Vector2, pos: Vector2, vel: Vector2, speed: float = SPEED) -> Vector2:
	var d := pos - from
	var a := vel.dot(vel) - speed * speed
	var b := 2.0 * d.dot(vel)
	var c := d.dot(d)
	var t := -1.0
	if absf(a) < 0.001:
		if absf(b) > 0.001:
			t = -c / b
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			var t1 := (-b - root) / (2.0 * a)
			var t2 := (-b + root) / (2.0 * a)
			# Smallest positive solution.
			if t1 > 0.0 and (t2 <= 0.0 or t1 < t2):
				t = t1
			elif t2 > 0.0:
				t = t2
	if t <= 0.0:
		return pos
	return pos + vel * t

func _process(delta: float) -> void:
	var step := velocity * delta
	global_position += step
	_travelled += step.length()
	if enemy != null:
		# Only soldiers near the arrow can be hit (their bodies sit ~22px above their feet).
		for u: Unit in UnitGrid.near(enemy, global_position + Vector2(0, 22), 30.0):
			if not u.alive or u.army != enemy:
				continue
			var reach: float = Unit.TYPES[u.unit_type]["radius"] + HIT_MARGIN
			if u.body_center().distance_to(global_position) <= reach:
				# Armoured units (heavy infantry) shrug off part of the damage.
				var taken: float = Unit.TYPES[u.unit_type].get("ranged_damage_taken", 1.0)
				u.take_damage(maxi(1, roundi(damage * taken)), velocity.normalized())
				if ignite > 0.0:
					u.ignite(ignite)
				queue_free()
				return
	if _travelled >= MAX_DISTANCE:
		queue_free()   # missed

func _draw() -> void:
	if fire:
		# A ball of flame with a short trail behind it.
		draw_circle(Vector2(-8, 0), 4.0, Color(1.0, 0.4, 0.1, 0.35))
		draw_circle(Vector2(-4, 0), 6.0, Color(1.0, 0.5, 0.1, 0.6))
		draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.45, 0.08))
		draw_circle(Vector2(1, 0), 4.5, Color(1.0, 0.88, 0.35))
		return
	# Drawn pointing along +x; the node is rotated along its flight path.
	draw_line(Vector2(-9, 0), Vector2(7, 0), Color("7a5430"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -3), Vector2(12, 0), Vector2(7, 3)]), Color("d7dae0"))
	draw_line(Vector2(-9, 0), Vector2(-12, -3), Color("e8e8e8"), 1.5)
	draw_line(Vector2(-9, 0), Vector2(-12, 3), Color("e8e8e8"), 1.5)
