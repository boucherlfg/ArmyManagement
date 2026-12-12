class_name Unit
extends Node2D

enum Faction { PLAYER, COMPUTER }

# Stats per unit type. Add new unit types here later.
const TYPES := {
	"militia": {"name": "Militia", "health": 10, "attack": 2, "radius": 14.0},
}

const FACTION_COLORS := {
	Faction.PLAYER: Color("3a6fd8"),
	Faction.COMPUTER: Color("c9483f"),
}

var faction: Faction = Faction.PLAYER
var unit_type: String = "militia"
var health: int = 10

func setup(p_faction: Faction, p_type: String = "militia") -> void:
	faction = p_faction
	unit_type = p_type
	health = TYPES[p_type]["health"]
	queue_redraw()

# The unit is drawn facing +x; rotate the node to change its facing.
func _draw() -> void:
	var r: float = TYPES[unit_type]["radius"]
	var col: Color = FACTION_COLORS[faction]
	draw_circle(Vector2.ZERO, r, col)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, col.darkened(0.5), 2.0)
	# Spear showing which way the unit faces.
	draw_line(Vector2(0, 0), Vector2(r + 10, 0), Color("4a3520"), 3.0)
	draw_circle(Vector2(r + 10, 0), 3.0, Color("d9d9d9"))
