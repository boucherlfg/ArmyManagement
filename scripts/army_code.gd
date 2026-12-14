class_name ArmyCode
## Turns an army into a short text code like "militia:10,archer:5" and back, so
## armies can be copied out of the game and pasted back in.

const MAX_PER_TYPE := 500

static func encode(types: Array) -> String:
	var counts := {}
	for t in types:
		counts[t] = counts.get(t, 0) + 1
	var parts: Array[String] = []
	for type_id: String in Unit.TYPES:   # the game's own unit order
		if counts.has(type_id):
			parts.append("%s:%d" % [type_id, counts[type_id]])
	return ",".join(parts)

# Returns {"ok": bool, "types": Array, "error": String}. Accepts separators of
# commas, spaces or new lines, and a bare name as a count of one.
static func decode(text: String) -> Dictionary:
	var types: Array = []
	var cleaned := text.replace("\n", ",").replace(" ", ",").replace(";", ",")
	for part in cleaned.split(",", false):
		var bits := part.split(":")
		var type_id := bits[0].strip_edges().to_lower()
		if not Unit.TYPES.has(type_id):
			return {"ok": false, "types": [], "error": "Unknown unit: \"%s\"" % type_id}
		var n := 1
		if bits.size() > 1:
			if not bits[1].is_valid_int():
				return {"ok": false, "types": [], "error": "Not a number: \"%s\"" % bits[1]}
			n = int(bits[1])
		for i in clampi(n, 0, MAX_PER_TYPE):
			types.append(type_id)
	if types.is_empty():
		return {"ok": false, "types": [], "error": "That army is empty."}
	return {"ok": true, "types": types, "error": ""}
