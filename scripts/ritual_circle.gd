class_name RitualCircle
extends Node2D
## A summoning circle. Up to MAX_MEMBERS cultists chant in it; each adds RATE
## points a second. At GOAL points a demon appears and the chanters are consumed.
## Progress belongs to the circle, so it survives the death of its cultists.

const GOAL := 30.0
const RATE := 0.5
const MAX_MEMBERS := 8
const RING := 38.0          # chanters stand on this ring
const CHANT_RANGE := 56.0   # a cultist this close to the centre is contributing

var army: Army
var members: Array[Unit] = []
var progress := 0.0
var _time := 0.0

func _init() -> void:
	z_index = -1   # on the ground, under the soldiers

func has_room(cap: int = MAX_MEMBERS) -> bool:
	return members.size() < mini(cap, MAX_MEMBERS)

func join(unit: Unit) -> void:
	if not members.has(unit):
		members.append(unit)

func slot_position(unit: Unit) -> Vector2:
	var i := members.find(unit)
	return global_position + Vector2.from_angle(TAU * i / MAX_MEMBERS - PI / 2.0) * RING * Vector2(1.0, 0.6)

func _process(delta: float) -> void:
	_time += delta
	var live: Array[Unit] = []
	for u in members:
		if is_instance_valid(u) and u.alive:
			live.append(u)
	members = live
	if members.is_empty() and progress <= 0.0:
		army.circles.erase(self)
		queue_free()
		return
	var chanting := 0
	for u in members:
		var close := u.global_position.distance_to(global_position) <= CHANT_RANGE
		u.set_chanting(close)
		if close:
			chanting += 1
	if army.fighting:
		progress += RATE * chanting * delta
	if progress >= GOAL:
		_complete()
		return
	queue_redraw()

func _complete() -> void:
	army.circles.erase(self)
	var demon := Unit.new()
	demon.army = army
	army.add_child(demon)
	demon.global_position = global_position
	demon.setup(army.faction, "demon")
	army.units.append(demon)   # added first, so the army never looks empty mid-ritual
	for u in members:
		u.sacrifice()
	members.clear()
	var burst := BurstEffect.new()
	burst.radius = 90.0
	burst.tint = Color(1.0, 0.3, 0.2)
	get_parent().add_child(burst)
	burst.global_position = global_position
	queue_free()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	var r := RING + 18.0
	draw_circle(Vector2.ZERO, r, Color(0.25, 0.0, 0.08, 0.28))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.55, 0.1, 0.2, 0.55), 2.0)
	# Pentagram.
	var pts: Array[Vector2] = []
	for k in 5:
		pts.append(Vector2.from_angle(TAU * k / 5.0 - PI / 2.0) * (r - 4.0))
	for k in 5:
		draw_line(pts[k], pts[(k + 2) % 5], Color(0.7, 0.15, 0.25, 0.4 + 0.2 * pulse), 1.5)
	# Progress: a bright arc around the rim.
	var frac := clampf(progress / GOAL, 0.0, 1.0)
	if frac > 0.0:
		draw_arc(Vector2.ZERO, r + 4.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color(1.0, 0.35 + 0.3 * pulse, 0.15), 4.0)
