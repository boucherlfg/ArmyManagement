class_name Army
extends Node2D

signal defeated(army: Army)
signal unit_died(unit: Unit)

var faction: Unit.Faction = Unit.Faction.PLAYER
var units: Array[Unit] = []
var enemy: Army
var fighting := false

func _init() -> void:
	y_sort_enabled = true  # units lower on screen draw in front

# Places the army's front-centre at this node's position, facing `facing`,
# with ranks stretching out behind it.
func spawn_formation(p_faction: Unit.Faction, facing: Vector2, unit_type: String, ranks: int, files: int, spacing: float) -> void:
	faction = p_faction
	var side := facing.orthogonal()
	for rank in ranks:
		for file in files:
			var offset := side * (file - (files - 1) / 2.0) * spacing - facing * rank * spacing
			var unit := Unit.new()
			unit.position = offset
			unit.army = self
			unit.slot = offset
			add_child(unit)
			unit.setup(faction, unit_type)
			units.append(unit)

# Closest living unit to a world-space point.
func nearest_to(world_pos: Vector2) -> Unit:
	var best: Unit = null
	var best_d := INF
	for u in units:
		if not u.alive:
			continue
		var d := world_pos.distance_squared_to(u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best

func alive_count() -> int:
	return units.size()

func on_unit_died(unit: Unit) -> void:
	units.erase(unit)
	unit_died.emit(unit)
	if units.is_empty():
		fighting = false
		defeated.emit(self)
