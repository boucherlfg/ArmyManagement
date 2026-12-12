class_name Unit
extends Node2D

enum Faction { PLAYER, COMPUTER }

# Stats per unit type. Add new unit types here later.
const TYPES := {
	"militia": {
		"name": "Militia",
		"health": 10,
		"attack": 2,
		"radius": 14.0,
		"speed": 60.0,
		"reach": 36.0,         # centre-to-centre distance at which it can strike
		"attack_cooldown": 0.8,
	},
}

const FACTION_COLORS := {
	Faction.PLAYER: Color("3a6fd8"),
	Faction.COMPUTER: Color("c9483f"),
}

var faction: Faction = Faction.PLAYER
var unit_type: String = "militia"
var health: int = 10
var alive := true
var army: Army          # set by Army when spawning

# Per-unit personality, so no two units behave identically.
var _speed_mul := 1.0
var _cooldown_mul := 1.0
var _phase := 0.0       # offset for wobble
var _react_delay := 0.0 # how long after the battle starts before it moves

var _velocity := Vector2.ZERO
var _target: Unit
var _retarget_in := 0.0
var _cooldown := 0.0
var _windup := -1.0     # >= 0 while swinging
var _lunge := 0.0       # 0..1 visual spear thrust
var _hurt_flash := 0.0
var _time := 0.0
var _was_fighting := false

const ACCEL := 220.0
const TURN_SPEED := 8.0
const WINDUP_TIME := 0.3

func setup(p_faction: Faction, p_type: String = "militia") -> void:
	faction = p_faction
	unit_type = p_type
	health = TYPES[p_type]["health"]
	_speed_mul = randf_range(0.8, 1.2)
	_cooldown_mul = randf_range(0.85, 1.25)
	_phase = randf() * TAU
	_react_delay = randf_range(0.0, 1.2)
	_cooldown = randf() * TYPES[p_type]["attack_cooldown"]
	queue_redraw()

func _process(delta: float) -> void:
	if not alive:
		return
	_time += delta
	if _hurt_flash > 0.0 or _lunge > 0.0:
		_hurt_flash = maxf(0.0, _hurt_flash - delta)
		_lunge = maxf(0.0, _lunge - delta * 5.0)
		queue_redraw()
	if not army or not army.fighting or not army.enemy:
		return

	var stats: Dictionary = TYPES[unit_type]

	# Soldiers don't all react at the same instant when the battle starts.
	if not _was_fighting:
		_was_fighting = true
	if _react_delay > 0.0:
		_react_delay -= delta
		return

	_cooldown = maxf(0.0, _cooldown - delta)

	# Stick with a target for a while rather than flipping every frame.
	_retarget_in -= delta
	if _target == null or not is_instance_valid(_target) or not _target.alive or _retarget_in <= 0.0:
		_target = army.enemy.nearest_to(global_position)
		_retarget_in = randf_range(1.0, 2.5)
	if _target == null:
		return

	var to_target := _target.global_position - global_position
	var dist := to_target.length()
	var dir := to_target / maxf(dist, 0.001)

	# Face the target smoothly.
	rotation = lerp_angle(rotation, dir.angle(), minf(1.0, TURN_SPEED * delta))

	# Swing in progress: strike lands when the wind-up finishes.
	if _windup >= 0.0:
		_windup -= delta
		_lunge = 1.0 - clampf(_windup / WINDUP_TIME, 0.0, 1.0)
		if _windup < 0.0:
			_strike(stats)
		_velocity = _velocity.move_toward(Vector2.ZERO, ACCEL * 2.0 * delta)
	elif dist <= stats["reach"]:
		_velocity = _velocity.move_toward(Vector2.ZERO, ACCEL * 2.0 * delta)
		if _cooldown <= 0.0:
			_windup = WINDUP_TIME * randf_range(0.8, 1.3)
	else:
		# Advance with a slight weaving so the line isn't a rigid march.
		var weave := dir.rotated(sin(_time * 2.3 + _phase) * 0.18)
		var desired: Vector2 = weave * stats["speed"] * _speed_mul
		_velocity = _velocity.move_toward(desired, ACCEL * delta)

	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

func _strike(stats: Dictionary) -> void:
	_lunge = 1.0
	_cooldown = stats["attack_cooldown"] * _cooldown_mul * randf_range(0.85, 1.3)
	if _target != null and is_instance_valid(_target) and _target.alive \
			and global_position.distance_to(_target.global_position) <= stats["reach"] * 1.25:
		_target.take_damage(stats["attack"], (_target.global_position - global_position).normalized())

# Push away from anyone (friend or foe) that is too close.
func _separation() -> Vector2:
	var min_dist: float = TYPES[unit_type]["radius"] * 2.0
	var push := Vector2.ZERO
	for a: Army in [army, army.enemy]:
		for other: Unit in a.units:
			if other == self or not other.alive:
				continue
			var d: Vector2 = global_position - other.global_position
			var l: float = d.length()
			if l > 0.001 and l < min_dist:
				push += d / l * (min_dist - l) / min_dist
	return push

func take_damage(amount: int, from_dir: Vector2 = Vector2.ZERO) -> void:
	if not alive:
		return
	health -= amount
	_hurt_flash = 0.12
	_velocity += from_dir * 70.0  # small knockback
	if health <= 0:
		alive = false
		army.on_unit_died(self)
		queue_free()
	else:
		queue_redraw()

# The unit is drawn facing +x; rotate the node to change its facing.
func _draw() -> void:
	var r: float = TYPES[unit_type]["radius"]
	var col: Color = FACTION_COLORS[faction]
	if _hurt_flash > 0.0:
		col = col.lightened(0.6)
	draw_circle(Vector2.ZERO, r, col)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, col.darkened(0.5), 2.0)
	# Spear showing which way the unit faces.
	var tip := r + 10.0 + _lunge * 9.0
	draw_line(Vector2(0, 0), Vector2(tip, 0), Color("4a3520"), 3.0)
	draw_circle(Vector2(tip, 0), 3.0, Color("d9d9d9"))
	# Health bar (drawn unrotated, above the unit).
	var max_hp: int = TYPES[unit_type]["health"]
	if health < max_hp:
		draw_set_transform(Vector2.ZERO, -rotation)
		var w := r * 2.0
		draw_rect(Rect2(-r, -r - 9, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-r, -r - 9, w * float(health) / max_hp, 4), Color("5fd35f"))
