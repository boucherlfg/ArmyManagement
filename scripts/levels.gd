class_name Levels
## The enemy armies, one per level. Difficulty is meant to outpace what the
## player can earn, so two things grow with the level:
##   - the number of soldiers (about 45% more each level, starting from 5)
##   - the health of every enemy soldier (+10% per level)
## Higher levels also mix in archers and, from the fourth army, cavalry.

const BASE_COUNT := 5.0
const COUNT_GROWTH := 1.45
const HEALTH_PER_LEVEL := 0.10

static func total_soldiers(level: int) -> int:
	return roundi(BASE_COUNT * pow(COUNT_GROWTH, level))

static func health_multiplier(level: int) -> float:
	return 1.0 + HEALTH_PER_LEVEL * level

static func composition(level: int) -> Dictionary:
	var total := total_soldiers(level)
	var archer_share := 0.0 if level < 1 else minf(0.30, 0.15 + 0.05 * level)
	var cavalry_share := 0.0 if level < 3 else minf(0.25, 0.08 + 0.03 * level)
	var archers := roundi(total * archer_share)
	var cavalry := roundi(total * cavalry_share)
	return {"militia": total - archers - cavalry, "archer": archers, "cavalry": cavalry}

# One entry per soldier, front-line types first.
static func roster(level: int) -> Array:
	var comp := composition(level)
	var out: Array = []
	for type_id: String in Unit.TYPES:
		for i in comp.get(type_id, 0):
			out.append(type_id)
	return out

static func describe(level: int) -> String:
	var comp := composition(level)
	var parts: Array[String] = []
	for type_id: String in Unit.TYPES:
		if comp.get(type_id, 0) > 0:
			parts.append("%d %s" % [comp[type_id], Unit.TYPES[type_id]["name"]])
	var text := ", ".join(parts)
	if level > 0:
		text += " (+%d%% health)" % roundi(HEALTH_PER_LEVEL * level * 100.0)
	return text
