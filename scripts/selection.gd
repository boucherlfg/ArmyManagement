class_name Selection
extends Node2D
## RTS-style control of the player's army:
##   left click        select one unit
##   Ctrl/Cmd + click  add / remove a unit from the selection
##   left drag         box select (hold Ctrl/Cmd to add to the selection)
##   Ctrl/Cmd + A      select every unit
##   right click       move the selected units there (formation shape is kept)

const CLICK_RADIUS := 22.0
const DRAG_THRESHOLD := 6.0
var army: Army
## Area the player may send units to (set by Main: the player's half of the field).
var allowed_area := Rect2()
var _selected: Array[Unit] = []
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO
var _markers: Array = []   # [{pos, age}] move-order feedback

func _init() -> void:
	z_index = 1000  # always drawn above the soldiers

func _additive() -> bool:
	return Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)

func _unhandled_input(event: InputEvent) -> void:
	if army == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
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

func _finish_drag(end: Vector2) -> void:
	var picked: Array[Unit] = []
	if _drag_start.distance_to(end) < DRAG_THRESHOLD:
		# Plain click: pick the closest soldier under the cursor.
		var best: Unit = null
		var best_d := CLICK_RADIUS
		for u in army.units:
			var d := u.body_center().distance_to(end)
			if d < best_d:
				best_d = d
				best = u
		if best != null:
			if _additive() and _selected.has(best):
				var rest := _selected.duplicate()
				rest.erase(best)
				_set_selection(rest)   # ctrl-click toggles off
				return
			picked.append(best)
		elif not _additive():
			_set_selection([])         # click on empty ground deselects
			return
		else:
			return
	else:
		var rect := Rect2(_drag_start, end - _drag_start).abs()
		for u in army.units:
			if rect.has_point(u.body_center()):
				picked.append(u)
	if _additive():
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
	var units := _live_selection()
	if units.is_empty():
		return
	# Keep the group's shape: everyone moves by the same offset from its centre.
	var centre := Vector2.ZERO
	for u in units:
		centre += u.global_position
	centre /= units.size()
	var bounds := allowed_area
	for u in units:
		var target := dest + (u.global_position - centre)
		target = target.clamp(bounds.position, bounds.end)  # never past the enemy's half
		u.order_move(target)
	_markers.append({"pos": dest.clamp(bounds.position, bounds.end), "age": 0.0})

func _process(delta: float) -> void:
	if _markers.is_empty():
		return
	for m in _markers:
		m["age"] += delta
	_markers = _markers.filter(func(m): return m["age"] < 0.6)
	queue_redraw()

func _draw() -> void:
	if _dragging and _drag_start.distance_to(_drag_now) >= DRAG_THRESHOLD:
		var rect := Rect2(_drag_start, _drag_now - _drag_start).abs()
		draw_rect(rect, Color(0.55, 1.0, 0.55, 0.15))
		draw_rect(rect, Color(0.55, 1.0, 0.55, 0.9), false, 1.5)
	for m in _markers:
		var t: float = m["age"] / 0.6
		draw_set_transform(m["pos"], 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 8.0 + 18.0 * t, 0.0, TAU, 28, Color(0.55, 1.0, 0.55, 1.0 - t), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
