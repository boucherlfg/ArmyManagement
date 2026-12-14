class_name Army
extends Node2D

signal defeated(army: Army)
signal unit_died(unit: Unit)

var faction: Unit.Faction = Unit.Faction.PLAYER
var units: Array[Unit] = []
var enemy: Army
var fighting := false
var circles: Array[RitualCircle] = []   # summoning circles being chanted
var forward := Vector2.UP       # the direction this army faces
var bearers: Array[Unit] = []   # living flag bearers, whose auras buff nearby allies

func _init() -> void:
	y_sort_enabled = true  # units lower on screen draw in front

# Deploys the army with the front-centre at this node's position, facing
# `facing`. Troop types are placed as separate squads, strategically:
#   heavy infantry - the front-line centre, shielding everyone behind
#   militia        - a block behind them (or at the front if there is no heavy infantry)
#   pikemen        - split onto both sides of the line, with cavalry beyond them
#   cavalry        - squads on the outer flanks, ready to ride around
#   support/ranged - flag bearers, priests, archers, mages, necromancers and cultists:
#                    small squads side by side in a band behind the infantry
#   catapults      - furthest back, with extra room between them
# `unit_types` lists one entry per soldier; units are created in that order.
func spawn_formation(p_faction: Unit.Faction, facing: Vector2, unit_types: Array, spacing: float, health_mult: float = 1.0) -> void:
	faction = p_faction
	forward = facing
	var side := facing.orthogonal()

	var counts := {}
	for t in unit_types:
		counts[t] = counts.get(t, 0) + 1

	# Lateral (x) / depth (y, positive = towards the back) positions for each type.
	var spots := {}
	var depth := 0.0        # where the next central squad starts
	var half_width := 0.0   # half the width of the central column

	for central in ["heavy", "militia"]:
		var n := int(counts.get(central, 0))
		if n == 0:
			continue
		var files := clampi(ceili(sqrt(n * 2.5)), 1, 14)
		spots[central] = _block(n, files, 0.0, depth, spacing)
		depth += ceili(float(n) / files) * spacing
		half_width = maxf(half_width, files * spacing / 2.0)

	# Flank squads, working outwards: pikemen first, then cavalry.
	var wing_edge := half_width + spacing
	for wing: Array in [["pikeman", 0.0], ["cavalry", spacing * 0.5]]:
		var wing_type: String = wing[0]
		var n := int(counts.get(wing_type, 0))
		if n == 0:
			continue
		var left := ceili(n / 2.0)
		var right := n - left
		var wing_files := clampi(ceili(sqrt(left)), 1, 3)
		var centre := wing_edge + wing_files * spacing / 2.0
		var list: Array = _block(left, wing_files, -centre, wing[1], spacing)
		if right > 0:
			list += _block(right, clampi(ceili(sqrt(right)), 1, 3), centre, wing[1], spacing)
		spots[wing_type] = list
		wing_edge += wing_files * spacing + spacing

	# Support and ranged squads sit in one band behind the infantry, side by side
	# (not stacked), so the whole army stays shallow and close to the front line.
	var band: Array = []   # [type, count, files]
	var band_width := 0.0
	for back_type: String in ["bearer", "priest", "archer", "mage", "necromancer", "cultist"]:
		var n := int(counts.get(back_type, 0))
		if n == 0:
			continue
		var files := clampi(ceili(sqrt(n * 1.5)), 1, 6)
		band.append([back_type, n, files])
		band_width += files * spacing
	band_width += maxf(0.0, band.size() - 1) * spacing   # a gap between squads
	var band_start := depth + (spacing if depth > 0.0 else 0.0)
	var band_depth := 0.0
	var cursor := -band_width / 2.0
	for entry: Array in band:
		var files: int = entry[2]
		var centre := cursor + files * spacing / 2.0
		spots[entry[0]] = _block(entry[1], files, centre, band_start, spacing)
		band_depth = maxf(band_depth, ceili(float(entry[1]) / files) * spacing)
		cursor += files * spacing + spacing
	if not band.is_empty():
		depth = band_start + band_depth

	var catapults := int(counts.get("catapult", 0))
	if catapults > 0:
		var gap := spacing * 1.8
		var start := depth + (spacing if depth > 0.0 else 0.0)
		spots["catapult"] = _block(catapults, clampi(ceili(sqrt(catapults * 2.0)), 1, 5), 0.0, start, gap)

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

# The circle a cultist should join. Cultists are split evenly into as few circles
# as possible (9 cultists make 5 + 4, never 8 + 1), and a cultist always joins an
# existing circle with room before a new one is started.
func circle_for(unit: Unit) -> RitualCircle:
	var cultists: Array[Unit] = []
	for u in units:
		if u.alive and u.unit_type == "cultist":
			cultists.append(u)
	var group_count := maxi(1, ceili(float(cultists.size()) / RitualCircle.MAX_MEMBERS))
	var cap := ceili(float(cultists.size()) / group_count)

	var best: RitualCircle = null
	var best_d := INF
	for c in circles:
		if is_instance_valid(c) and c.has_room(cap):
			var d := unit.global_position.distance_to(c.global_position)
			if d < best_d:
				best_d = d
				best = c
	if best == null:
		best = RitualCircle.new()
		best.army = self
		# Start it in the middle of the cultists who haven't joined a circle yet.
		var pos := Vector2.ZERO
		var n := 0
		for u in cultists:
			var joined := false
			for c in circles:
				if is_instance_valid(c) and c.members.has(u):
					joined = true
			if not joined:
				pos += u.global_position
				n += 1
		pos = pos / n if n > 0 else unit.global_position
		for attempt in 12:
			var clear := true
			for c in circles:
				if is_instance_valid(c) and c.global_position.distance_to(pos) < 160.0:
					clear = false
			if clear:
				break
			pos -= forward * 100.0   # slide further back
		get_parent().add_child(best)
		best.global_position = pos
		circles.append(best)
	best.join(unit)
	return best

# The wounded ally most worth healing: low on health and not too far away.
func most_wounded(caller: Unit, max_distance: float) -> Unit:
	var best: Unit = null
	var best_score := INF
	for u in units:
		if u == caller or not u.alive or u.health >= u.max_health:
			continue
		var d := caller.global_position.distance_to(u.global_position)
		if d > max_distance:
			continue
		var score := float(u.health) / u.max_health * 600.0 + d * 0.5
		if score < best_score:
			best_score = score
			best = u
	return best

# The nearest other soldier of this army.
func nearest_ally(caller: Unit) -> Unit:
	var best: Unit = null
	var best_d := INF
	for u in units:
		if u == caller or not u.alive:
			continue
		var d := caller.global_position.distance_squared_to(u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best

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
	bearers.erase(unit)
	unit_died.emit(unit)
	if units.is_empty():
		fighting = false
		defeated.emit(self)
