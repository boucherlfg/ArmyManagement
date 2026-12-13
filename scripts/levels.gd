class_name Levels
## The enemy armies, one per level. Each entry is {unit type: count}. Levels past
## the end of the table keep growing.

const TABLE := [
	{"militia": 5},
	{"militia": 6, "archer": 2},
	{"militia": 10, "archer": 4},
	{"militia": 14, "archer": 8, "cavalry": 4},
	{"militia": 18, "archer": 12, "cavalry": 8},
]

static func composition(level: int) -> Dictionary:
	if level < TABLE.size():
		return TABLE[level]
	var extra := level - TABLE.size() + 1
	return {"militia": 18 + 5 * extra, "archer": 12 + 4 * extra, "cavalry": 8 + 3 * extra}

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
	return ", ".join(parts)
