class_name Corpse
extends Node2D
## What is left of a fallen soldier. Corpses stay on the battlefield, lying down,
## until a necromancer raises them.

var faction: Unit.Faction = Unit.Faction.PLAYER
var raised := false

func _init() -> void:
	z_index = -1   # soldiers walk over the dead
	add_to_group("corpses")

# Called once the sprites have been moved onto the corpse.
func settle() -> void:
	modulate = Color(0.72, 0.68, 0.68, 0.92)
	queue_redraw()

func _draw() -> void:
	# A dark stain where it fell.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 16.0, Color(0.25, 0.04, 0.04, 0.35))

# Used up by a necromancer: fades away.
func consume() -> void:
	raised = true
	remove_from_group("corpses")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

static func nearest(tree: SceneTree, from: Vector2, max_distance: float) -> Corpse:
	var best: Corpse = null
	var best_d := max_distance
	for node in tree.get_nodes_in_group("corpses"):
		var corpse := node as Corpse
		if corpse == null or corpse.raised:
			continue
		var d := from.distance_to(corpse.global_position)
		if d < best_d:
			best_d = d
			best = corpse
	return best
