class_name Army
extends Node2D

var faction: Unit.Faction = Unit.Faction.PLAYER
var units: Array[Unit] = []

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
			unit.rotation = facing.angle()
			add_child(unit)
			unit.setup(faction, unit_type)
			units.append(unit)
