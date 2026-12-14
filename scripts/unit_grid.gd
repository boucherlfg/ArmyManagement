class_name UnitGrid
## A spatial hash of every living soldier, rebuilt at most once per frame. It lets
## a unit look only at its neighbours instead of scanning both armies, which keeps
## big battles fast (collision pushing and arrow hits were O(n^2) before).

const CELL := 64.0
const DRIFT := 8.0   # units keep moving after the grid is built this frame

static var _cells: Dictionary = {}   # Vector2i -> Array of Unit
static var _frame := -1

static func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))

static func _ensure(army: Army) -> void:
	var frame := Engine.get_process_frames()
	if frame == _frame:
		return
	_frame = frame
	_cells.clear()
	for a: Army in [army, army.enemy]:
		if a == null:
			continue
		for u: Unit in a.units:
			if not u.alive:
				continue
			var key := _key(u.global_position)
			if _cells.has(key):
				_cells[key].append(u)
			else:
				_cells[key] = [u]

# Soldiers (either army) whose feet are within `radius` of `point`, plus a few more
# nearby ones; callers still do their own exact distance test.
static func near(army: Army, point: Vector2, radius: float) -> Array:
	_ensure(army)
	var r := radius + DRIFT
	var lo := _key(point - Vector2(r, r))
	var hi := _key(point + Vector2(r, r))
	var out: Array = []
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var cell: Variant = _cells.get(Vector2i(x, y))
			if cell != null:
				out.append_array(cell)
	return out
