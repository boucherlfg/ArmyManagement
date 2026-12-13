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

# Deploys the army with the front-centre at this node's position, facing
# `facing`. Troop types are placed as separate squads, strategically:
#   militia  - a solid block holding the centre of the front line
#   cavalry  - split into two squads on the flanks, ready to ride around
#   archers  - a block behind the militia, shooting over their heads
# `unit_types` lists one entry per soldier; units are created in that order.
func spawn_formation(p_faction: Unit.Faction, facing: Vector2, unit_types: Array, spacing: float, health_mult: float = 1.0) -> void:
	faction = p_faction
	var side := facing.orthogonal()

	var counts := {}
	for t in unit_types:
		counts[t] = counts.get(t, 0) + 1

	# Lateral (x) / depth (y, positive = towards the back) positions for each type.
	var spots := {}
	var militia := int(counts.get("militia", 0))
	var militia_files := clampi(ceili(sqrt(militia * 2.5)), 1, 14) if militia > 0 else 0
	var militia_rows := ceili(float(militia) / militia_files) if militia > 0 else 0
	if militia > 0:
		spots["militia"] = _block(militia, militia_files, 0.0, 0.0, spacing)

	var cavalry := int(counts.get("cavalry", 0))
	if cavalry > 0:
		var left := ceili(cavalry / 2.0)
		var right := cavalry - left
		var wing_files := clampi(ceili(sqrt(left)), 1, 3)
		var reach_out := (militia_files * spacing) / 2.0 + spacing * 1.5 + wing_files * spacing / 2.0
		var spots_c: Array = _block(left, wing_files, -reach_out, spacing * 0.5, spacing)
		if right > 0:
			spots_c += _block(right, clampi(ceili(sqrt(right)), 1, 3), reach_out, spacing * 0.5, spacing)
		spots["cavalry"] = spots_c

	var archers := int(counts.get("archer", 0))
	if archers > 0:
		var archer_files := clampi(ceili(sqrt(archers * 3.0)), 1, 16)
		var start_depth := (militia_rows + 1) * spacing if militia > 0 else 0.0
		spots["archer"] = _block(archers, archer_files, 0.0, start_depth, spacing)

	var used := {}
	for t in unit_types:
		var i: int = used.get(t, 0)
		used[t] = i + 1
		var spot: Vector2 = (spots[t] as Array)[i] if spots.has(t) else Vector2.ZERO
		var unit := Unit.new()
		unit.position = side * spot.x - facing * spot.y
		unit.army = self
		unit.slot = unit.position
		add_child(unit)
		unit.setup(faction, t, health_mult)
		units.append(unit)

# A filled rectangle of `count` spots, `files` wide, centred on lateral position
# `centre_x`, its front rank at `front_y`. A short last rank is centred.
func _block(count: int, files: int, centre_x: float, front_y: float, spacing: float) -> Array:
	var out: Array = []
	for i in count:
		var row := floori(float(i) / files)
		var col := i % files
		var in_row := mini(files, count - row * files)
		out.append(Vector2(centre_x + (col - (in_row - 1) / 2.0) * spacing, front_y + row * spacing))
	return out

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
