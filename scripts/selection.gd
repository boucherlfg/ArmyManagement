class_name Selection
extends Node2D
## RTS-style control of the player's army. What a click/tap does depends on the mode:
##   SELECT (default)  click a unit to select it (double click: all of its type), drag a box to select several,
##                     click empty ground to deselect (Ctrl/Cmd adds to selection)
##   MULTI             click units to add / remove them, drag a box to add to the selection
##   MOVE              click anywhere to send the selected units there
## On a touch screen, tapping empty ground also moves the selection.
## On desktop, right click always moves and Ctrl/Cmd + A selects everyone.
## Moving keeps the squad's formation shape.

enum Mode { SELECT, MULTI, MOVE }

const CLICK_RADIUS := 44.0        # screen pixels, mouse
const TOUCH_RADIUS := 80.0        # screen pixels, finger: bigger, since fingers are less precise
const DRAG_THRESHOLD := 6.0
const FORMATION_SPACING := 42.0
var army: Army
## Area the player may send units to (set by Main: the player's half of the field).
var allowed_area := Rect2()
var _selected: Array[Unit] = []
var _marked: Unit          # the enemy the selection is focusing on
var _dragging := false
var mode := Mode.SELECT
var suppressed := false   # true while a two-finger camera gesture is in progress
var _touch := false       # the current press came from a finger
var can_move := true   # false once the battle starts: units can no longer be ordered around
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO
var _markers: Array = []   # [{pos, age}] move-order feedback

func _init() -> void:
	z_index = 1000  # always drawn above the soldiers

func _additive() -> bool:
	return Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)

func cancel_drag() -> void:
	_dragging = false
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if army == null or suppressed:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch = event.device == InputEvent.DEVICE_ID_EMULATION
				# Double click a unit: select every unit of its type.
				if event.double_click and mode != Mode.MOVE:
					var hit := _unit_at(get_global_mouse_position())
					if hit != null:
						select_type(hit.base_type, mode == Mode.MULTI or _additive())
						_dragging = false
						return
				_dragging = true
				_drag_start = get_global_mouse_position()
				_drag_now = _drag_start
			elif _dragging:
				_dragging = false
				_finish_drag(get_global_mouse_position())
				queue_redraw()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_issue_move(get_global_mouse_position())
	elif event is InputEventMouseMotion and _dragging:
		_drag_now = get_global_mouse_position()
		queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_A and _additive():
		_set_selection(army.units.duplicate())
		get_viewport().set_input_as_handled()

func select_all() -> void:
	_set_selection(army.units.duplicate())

func clear_selection() -> void:
	_set_selection([])

# Selects every unit that was bought as `unit_type` (a dismounted rider still counts
# as cavalry). With `add`, keeps the current selection too.
func select_type(unit_type: String, add: bool = false) -> void:
	var picked: Array[Unit] = []
	for u in army.units:
		if u.base_type == unit_type:
			picked.append(u)
	if add:
		for u in _selected:
			if not picked.has(u):
				picked.append(u)
	_set_selection(picked)

# The nearest soldier to a world point, within a generous radius (it scales with
# the camera zoom, so it stays the same size on screen).
func _unit_at(point: Vector2, include_enemies: bool = false) -> Unit:
	var cam := get_viewport().get_camera_2d()
	var zoom := cam.zoom.x if cam != null else 1.0
	var best: Unit = null
	var best_d := (TOUCH_RADIUS if _touch else CLICK_RADIUS) / zoom
	var pool: Array[Unit] = army.units.duplicate()
	if include_enemies and army.enemy != null:
		pool.append_array(army.enemy.units)
	for u in pool:
		var d := u.body_center().distance_to(point)
		if d < best_d:
			best_d = d
			best = u
	return best

# Sends the selected units after one enemy soldier, until it dies or they get a move order.
func _focus_enemy(enemy: Unit) -> void:
	var units := _live_selection()
	if units.is_empty():
		return
	if _marked != null and is_instance_valid(_marked):
		_marked.set_marked(false)
	_marked = enemy
	enemy.set_marked(true)
	for u in units:
		u.focus_target = enemy

func _finish_drag(end: Vector2) -> void:
	if mode == Mode.MOVE:
		_issue_move(end)
		return
	# A plain click or tap replaces the selection; only Ctrl/Cmd (or multi mode) adds to it.
	var add := mode == Mode.MULTI or _additive()
	var picked: Array[Unit] = []
	if _drag_start.distance_to(end) < DRAG_THRESHOLD:
		var best := _unit_at(end, true)
		if best != null and best.army != army:
			_focus_enemy(best)         # tapping an enemy: the selected units go for it
			return
		if best == null:
			if _touch and mode == Mode.SELECT:
				_issue_move(end)       # on a phone, tapping the ground moves the selection
			return                     # clicking empty ground never deselects
		if add and _selected.has(best):
			var rest := _selected.duplicate()
			rest.erase(best)
			_set_selection(rest)       # clicking a selected unit again removes it
			return
		picked.append(best)
	else:
		var rect := Rect2(_drag_start, end - _drag_start).abs()
		for u in army.units:
			if rect.has_point(u.body_center()):
				picked.append(u)
		if picked.is_empty():
			return                     # a box around nothing keeps the current selection
	if add:
		for u in _selected:
			if not picked.has(u):
				picked.append(u)
	_set_selection(picked)

func _set_selection(units: Array) -> void:
	for u in _selected:
		if is_instance_valid(u):
			u.set_selected(false)
	_selected.clear()
	for u in units:
		if is_instance_valid(u) and u.alive:
			_selected.append(u)
			u.set_selected(true)

func _live_selection() -> Array[Unit]:
	var live: Array[Unit] = []
	for u in _selected:
		if is_instance_valid(u) and u.alive:
			live.append(u)
	_selected = live
	return live

func _issue_move(dest: Vector2) -> void:
	if not can_move:
		return
	var units := _live_selection()
	if units.is_empty():
		return
	# The selected units form a fresh, compact rectangle of their own.
	var offsets := _rectangle_offsets(units)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for u in units:
		lo = lo.min(offsets[u])
		hi = hi.max(offsets[u])
	# Shift the whole group (never individual units) so it fits in the allowed
	# area, i.e. it can't cross into the enemy's half. If it is larger than the
	# area, it is centred on it.
	var bounds := allowed_area
	dest = Vector2(_fit_axis(dest.x, lo.x, hi.x, bounds.position.x, bounds.end.x),
			_fit_axis(dest.y, lo.y, hi.y, bounds.position.y, bounds.end.y))
	for u in units:
		u.order_move(dest + offsets[u])
	_markers.append({"pos": dest, "age": 0.0})

# Arranges `units` into a rectangle roughly twice as wide as it is deep, centred
# on (0, 0). Front-line types (militia) take the front rows and ranged units the
# back; within that, units keep their current left-to-right / front-to-back
# order so they don't cross over each other on the way.
func _rectangle_offsets(units: Array[Unit]) -> Dictionary:
	var count := units.size()
	var cols := clampi(ceili(sqrt(count * 2.0)), 1, count)
	var rows := ceili(float(count) / cols)
	var type_order := Unit.TYPES.keys()
	var ordered := units.duplicate()
	ordered.sort_custom(func(a: Unit, b: Unit) -> bool:
		var ta := type_order.find(a.unit_type)
		var tb := type_order.find(b.unit_type)
		if ta != tb:
			return ta < tb
		return a.global_position.y < b.global_position.y)
	var offsets := {}
	for r in rows:
		var row: Array = ordered.slice(r * cols, mini((r + 1) * cols, count))
		row.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.x < b.global_position.x)
		for c in row.size():
			offsets[row[c]] = Vector2(
				(c - (row.size() - 1) / 2.0) * FORMATION_SPACING,
				(r - (rows - 1) / 2.0) * FORMATION_SPACING)
	return offsets

# Clamp a group's centre so [centre+lo, centre+hi] stays inside [min_v, max_v].
func _fit_axis(c: float, lo: float, hi: float, min_v: float, max_v: float) -> float:
	var low := min_v - lo
	var high := max_v - hi
	if low > high:
		return (low + high) / 2.0
	return clampf(c, low, high)

func _process(delta: float) -> void:
	if _markers.is_empty():
		return
	for m in _markers:
		m["age"] += delta
	_markers = _markers.filter(func(m): return m["age"] < 0.6)
	queue_redraw()

func _draw() -> void:
	if _dragging and mode != Mode.MOVE and _drag_start.distance_to(_drag_now) >= DRAG_THRESHOLD:
		var rect := Rect2(_drag_start, _drag_now - _drag_start).abs()
		draw_rect(rect, Color(0.55, 1.0, 0.55, 0.15))
		draw_rect(rect, Color(0.55, 1.0, 0.55, 0.9), false, 1.5)
	for m in _markers:
		var t: float = m["age"] / 0.6
		draw_set_transform(m["pos"], 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 8.0 + 18.0 * t, 0.0, TAU, 28, Color(0.55, 1.0, 0.55, 1.0 - t), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
