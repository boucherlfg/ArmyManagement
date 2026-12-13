class_name Levels
## Enemy armies are bought, not hand-written. Each level has a budget; the
## computer picks a strategy for that level and spends the budget on units in
## random picks weighted by the strategy. Difficulty comes from the budget.
## Everything is seeded by the level number, so replaying a level gives the
## same army.

const BASE_BUDGET := 25.0     # level 1: exactly five militia
const BUDGET_GROWTH := 1.55   # each level has this much more to spend
const HEALTH_PER_LEVEL := 0.0 # optional extra: tougher soldiers per level (0 = off)

# Types that appear from this level on (0 = the first army).
const UNLOCK_LEVEL := {
	"militia": 0, "archer": 1, "pikeman": 2, "cavalry": 3, "bearer": 3,
	"heavy": 4, "priest": 4, "catapult": 5, "mage": 5, "necromancer": 6, "cultist": 4,
}

# How the computer likes to spend, as relative weights per unit type
# (a type missing from a strategy is never bought by it).
const STRATEGIES := {
	"Balanced": {"militia": 4, "archer": 2.5, "pikeman": 1.5, "cavalry": 2, "heavy": 1.5, "catapult": 1,
			"bearer": 1, "priest": 1, "mage": 1.2, "necromancer": 0.8, "cultist": 0.8},
	"Horde": {"militia": 8, "archer": 1, "pikeman": 1, "cavalry": 1, "bearer": 1.5},
	"Gunline": {"militia": 3, "archer": 5, "heavy": 1.5, "pikeman": 0.5, "catapult": 2.5, "mage": 2, "priest": 1},
	"Cavalry rush": {"militia": 2, "archer": 1, "pikeman": 0.3, "cavalry": 6, "bearer": 1},
	"Shield wall": {"militia": 2, "archer": 1.5, "pikeman": 3, "heavy": 4, "catapult": 1, "priest": 2, "bearer": 1.5},
	"Cult": {"militia": 3, "cultist": 6, "archer": 1.5, "heavy": 2, "priest": 1},
	"Dark arts": {"militia": 3, "archer": 1.5, "mage": 3, "necromancer": 3, "priest": 1},
}

static func budget(level: int) -> int:
	return roundi(BASE_BUDGET * pow(BUDGET_GROWTH, level))

static func health_multiplier(level: int) -> float:
	return 1.0 + HEALTH_PER_LEVEL * level

# Builds the army for a level: {"strategy": String, "counts": {type: n}}.
static func plan(level: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210 + level * 7919
	var names: Array = STRATEGIES.keys()
	var strategy: String = names[rng.randi_range(0, names.size() - 1)]
	if level == 0:
		strategy = "Horde"   # the first army is a plain militia crowd
	var weights: Dictionary = STRATEGIES[strategy]

	var remaining := budget(level)
	var counts := {}
	while true:
		# Which unlocked types can still be afforded?
		var options: Array[String] = []
		var total_weight := 0.0
		for type_id: String in Unit.TYPES:
			if UNLOCK_LEVEL.get(type_id, 99) > level:
				continue
			if Unit.TYPES[type_id]["cost"] > remaining:
				continue
			options.append(type_id)
			total_weight += weights.get(type_id, 0.0)
		if options.is_empty() or total_weight <= 0.0:
			break
		# Weighted random pick.
		var roll := rng.randf() * total_weight
		var pick := options[0]
		for type_id in options:
			roll -= weights.get(type_id, 0.0)
			if roll <= 0.0:
				pick = type_id
				break
		counts[pick] = counts.get(pick, 0) + 1
		remaining -= Unit.TYPES[pick]["cost"]
	return {"strategy": strategy, "counts": counts}

# One entry per soldier, front-line types first.
static func roster(level: int) -> Array:
	var counts: Dictionary = plan(level)["counts"]
	var out: Array = []
	for type_id: String in Unit.TYPES:
		for i in counts.get(type_id, 0):
			out.append(type_id)
	return out

static func describe(level: int) -> String:
	var info := plan(level)
	var counts: Dictionary = info["counts"]
	var parts: Array[String] = []
	for type_id: String in Unit.TYPES:
		if counts.get(type_id, 0) > 0:
			parts.append("%d %s" % [counts[type_id], Unit.TYPES[type_id]["name"]])
	var text := "%s: %s" % [info["strategy"], ", ".join(parts)]
	if HEALTH_PER_LEVEL > 0.0 and level > 0:
		text += " (+%d%% health)" % roundi(HEALTH_PER_LEVEL * level * 100.0)
	return text
