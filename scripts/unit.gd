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
var _cooldown := 0.0
var _hurt_flash := 0.0

func setup(p_faction: Faction, p_type: String = "militia") -> void:
	faction = p_faction
	unit_type = p_type
	health = TYPES[p_type]["health"]
	_cooldown = randf() * TYPES[p_type]["attack_cooldown"]  # desync first strikes
	queue_redraw()

func _process(delta: float) -> void:
	if not alive:
		return
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		queue_redraw()
	if not army or not army.fighting or not army.enemy:
		return

	var stats: Dictionary = TYPES[unit_type]
	_cooldown = maxf(0.0, _cooldown - delta)

	var target := army.enemy.nearest_to(global_position)
	if target == null:
		return

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	rotation = to_target.angle()

	if dist <= stats["reach"]:
		if _cooldown <= 0.0:
			_cooldown = stats["attack_cooldown"]
			target.take_damage(stats["attack"])
	else:
		var step: Vector2 = to_target / dist * stats["speed"] * delta
		position += step
		_separate_from_allies(delta)

# Keep friendly units from piling onto the same spot.
func _separate_from_allies(delta: float) -> void:
	var min_dist: float = TYPES[unit_type]["radius"] * 2.0
	for other in army.units:
		if other == self or not other.alive:
			continue
		var d := position - other.position
		var l := d.length()
		if l > 0.001 and l < min_dist:
			position += d / l * (min_dist - l) * minf(1.0, 10.0 * delta)

func take_damage(amount: int) -> void:
	if not alive:
		return
	health -= amount
	_hurt_flash = 0.12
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
	draw_line(Vector2(0, 0), Vector2(r + 10, 0), Color("4a3520"), 3.0)
	draw_circle(Vector2(r + 10, 0), 3.0, Color("d9d9d9"))
	# Health bar (drawn unrotated, above the unit).
	var max_hp: int = TYPES[unit_type]["health"]
	if health < max_hp:
		draw_set_transform(Vector2.ZERO, -rotation)
		var w := r * 2.0
		draw_rect(Rect2(-r, -r - 9, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-r, -r - 9, w * float(health) / max_hp, 4), Color("5fd35f"))
