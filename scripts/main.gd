extends Node2D

const PLAIN_COLOR := Color("7fae5a")
const FIELD_LIMIT := 100000.0  # effectively unbounded: the player may roam anywhere on their side
const SPACING := 42.0

var player_army: Army
var computer_army: Army
var message: Label
var battle_started := false
var battle_over := false
var result_bar: HBoxContainer
var money := GameState.money
var deployed := false     # shop finished and the player's troops are on the field
var bar: HBoxContainer
var shop: Shop

# Camera: mouse wheel zooms (towards the cursor), middle-mouse drag pans.
const ZOOM_MIN := 0.5
const ZOOM_MAX := 3.0
const ZOOM_STEP := 1.12
var camera: Camera2D
var _panning := false
var _touches := {}               # finger index -> screen position, for pinch / two-finger pan
var _gesture_mid := Vector2.ZERO
var _gesture_dist := 0.0
var money_label: Label
var shop_holder: Control
var roster_box: VFlowContainer
var fullscreen_button: Button

const FORMATION_PATH := "user://formation.json"  # persists between runs (browser storage on the web)
const BUTTON_BAR_HEIGHT := 90.0  # bottom strip reserved for the on-screen buttons

var selection: Selection
var start_button: Button
var army_dialog: ArmyDialog
var mode_button: Button   # placement phase: switches between selecting units and moving them

func _ready() -> void:
	y_sort_enabled = true  # soldiers nearer the bottom of the screen draw in front
	_apply_ui_scale()
	var size := get_viewport_rect().size
	var centre_x := size.x / 2.0

	RenderingServer.set_default_clear_color(PLAIN_COLOR)  # grass past the field's edge when zoomed out
	var ground := Ground.new()
	ground.base_color = PLAIN_COLOR
	ground.z_index = -100  # behind everything
	add_child(ground)

	camera = Camera2D.new()
	camera.position = size / 2.0
	add_child(camera)

	# Player army at the bottom, facing up. Computer army at the top, facing down.
	# The player's army starts empty: it is bought in the shop first.
	var enemy_types: Array = GameState.enemy_override if not GameState.enemy_override.is_empty() else Levels.roster(GameState.level)
	player_army = _make_army("PlayerArmy", Unit.Faction.PLAYER, Vector2(centre_x, size.y / 2.0 + 90.0), Vector2.UP, [])
	computer_army = _make_army("ComputerArmy", Unit.Faction.COMPUTER, Vector2(centre_x, size.y / 2.0 - 90.0), Vector2.DOWN, enemy_types, Levels.health_multiplier(GameState.level))
	player_army.enemy = computer_army
	computer_army.enemy = player_army
	player_army.defeated.connect(_on_defeated)
	computer_army.defeated.connect(_on_defeated)

	# The player earns $1 for every enemy unit killed.
	computer_army.unit_died.connect(_on_enemy_unit_died)

	selection = Selection.new()
	selection.army = player_army
	selection.allowed_area = _player_half()
	add_child(selection)

	var layer := CanvasLayer.new()
	add_child(layer)
	message = Label.new()
	message.position = Vector2(0, 56)
	message.size = Vector2(size.x, 100)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 24)
	message.add_theme_color_override("font_outline_color", Color.BLACK)
	message.add_theme_constant_override("outline_size", 6)
	layer.add_child(message)

	money_label = Label.new()
	money_label.position = Vector2(16, 12)
	money_label.add_theme_font_size_override("font_size", 28)
	money_label.add_theme_color_override("font_color", Color("ffe066"))
	money_label.add_theme_color_override("font_outline_color", Color.BLACK)
	money_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(money_label)
	# In the shop, clicking the money display gives free money.
	money_label.mouse_filter = Control.MOUSE_FILTER_STOP
	money_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	money_label.tooltip_text = "Shop: click for free money (scaled by x1 / x10 / x100 / MAX)"
	money_label.gui_input.connect(_on_money_input)

	# The armies the player owns, under the money.
	roster_box = VFlowContainer.new()
	roster_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roster_box.position = Vector2(16, 52)
	roster_box.add_theme_constant_override("v_separation", 6)
	roster_box.add_theme_constant_override("h_separation", 6)
	roster_box.size = Vector2(600, 520)   # a full list wraps into a second column
	layer.add_child(roster_box)
	player_army.unit_died.connect(func(_u): _update_roster_label())
	_update_money_label()

	# On-screen buttons so everything is playable on a phone.
	bar = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE  # taps between buttons fall through
	bar.position = Vector2(16, size.y - BUTTON_BAR_HEIGHT + 14.0)
	bar.size = Vector2(size.x - 32.0, 62.0)
	bar.add_theme_constant_override("separation", 10)
	layer.add_child(bar)
	start_button = _add_button(bar, "Start battle", _start_battle)
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_button.custom_minimum_size = Vector2(320, 62)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	# Fullscreen toggle, top right.
	fullscreen_button = Button.new()
	fullscreen_button.text = "Fullscreen"
	fullscreen_button.focus_mode = Control.FOCUS_NONE
	fullscreen_button.custom_minimum_size = Vector2(150, 44)
	fullscreen_button.add_theme_font_size_override("font_size", 20)
	fullscreen_button.pressed.connect(_toggle_fullscreen)
	layer.add_child(fullscreen_button)
	mode_button = Button.new()
	mode_button.focus_mode = Control.FOCUS_NONE
	mode_button.custom_minimum_size = Vector2(190, 62)
	mode_button.add_theme_font_size_override("font_size", 22)
	mode_button.pressed.connect(_toggle_mode)
	mode_button.visible = false
	layer.add_child(mode_button)
	_update_mode_button()
	_layout_ui()
	get_viewport().size_changed.connect(_layout_ui)  # the screen shape can change (e.g. rotating a phone)
	bar.visible = false  # shown once the troops are deployed

	shop = Shop.new()
	var owned := {}
	for t in GameState.troops:
		owned[t] = owned.get(t, 0) + 1
	shop.setup(money, owned)
	shop.deployed.connect(_on_shop_deployed)
	shop.changed.connect(_on_shop_changed)
	shop.reset_requested.connect(_on_reset_army)
	shop.armies_requested.connect(_open_army_dialog)
	_update_roster_label()
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_holder = Control.new()   # the shop is scaled down inside this when the screen is small
	shop_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_holder.add_child(shop)
	centre.add_child(shop_holder)
	layer.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout_ui()

func _on_money_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if deployed or not is_instance_valid(shop):
			return   # only works while shopping
		var amount: int = shop.money_click_amount()   # $10, scaled by the x1 / x10 / x100 / MAX toggle
		money += amount
		GameState.money = money
		shop.add_money(amount)   # also refreshes the shop and (through `changed`) the label

# Import / export of armies as text codes.
func _open_army_dialog() -> void:
	if army_dialog != null and is_instance_valid(army_dialog):
		return
	var current: Array = GameState.troops.duplicate()
	for t: String in shop.counts:
		for i in shop.counts[t]:
			current.append(t)   # include what is picked in the shop but not yet deployed
	army_dialog = ArmyDialog.new()
	army_dialog.setup(ArmyCode.encode(current))
	army_dialog.import_player.connect(_import_player_army)
	army_dialog.import_enemy.connect(_import_enemy_army)
	army_dialog.clear_enemy.connect(_set_enemy_army.bind([]))
	army_dialog.closed.connect(func(): army_dialog.queue_free())
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(army_dialog)
	army_dialog.tree_exited.connect(func(): holder.queue_free())
	var layer: Node = bar.get_parent()   # the UI layer
	layer.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# Replaces the player's whole roster (free) and restarts the shop with it.
func _import_player_army(types: Array) -> void:
	var order := Unit.TYPES.keys()
	types.sort_custom(func(a, b): return order.find(a) < order.find(b))
	GameState.troops = types.duplicate()
	if FileAccess.file_exists(FORMATION_PATH):
		DirAccess.remove_absolute(FORMATION_PATH)
	get_tree().reload_current_scene()

func _import_enemy_army(types: Array) -> void:
	_set_enemy_army(types)

# Swaps the enemy's soldiers in place; an empty list goes back to the level's own army.
func _set_enemy_army(types: Array) -> void:
	GameState.enemy_override = types.duplicate()
	var level_army := types.is_empty()
	if level_army:
		types = Levels.roster(GameState.level)
	for u in computer_army.units.duplicate():
		u.queue_free()
	computer_army.units.clear()
	computer_army.bearers.clear()
	var health_mult := Levels.health_multiplier(GameState.level) if level_army else 1.0
	computer_army.spawn_formation(Unit.Faction.COMPUTER, Vector2.DOWN, types, SPACING, health_mult)

# Sells the whole army back at full price and restarts the shop with an empty roster.
func _on_reset_army() -> void:
	var refund := 0
	for t: String in GameState.troops:
		refund += Unit.TYPES[t]["cost"]
	GameState.money += refund
	GameState.troops = []
	if FileAccess.file_exists(FORMATION_PATH):
		DirAccess.remove_absolute(FORMATION_PATH)   # the saved formation belonged to the old army
	get_tree().reload_current_scene()

# Live feedback while buying: the money and the roster update with every purchase.
func _on_shop_changed(counts: Dictionary) -> void:
	money_label.text = "$%d" % (money - shop.spent())
	_update_roster_label(counts)

func _on_shop_deployed(purchases: Dictionary) -> void:
	var types: Array = GameState.troops.duplicate()  # everyone bought in earlier rounds is still here
	for type_id: String in purchases:
		for i in purchases[type_id]:
			types.append(type_id)
		money -= purchases[type_id] * Unit.TYPES[type_id]["cost"]
	_update_money_label()
	# Front-line troops first, so ranged units end up in the back ranks.
	var order := Unit.TYPES.keys()
	types.sort_custom(func(a, b): return order.find(a) < order.find(b))
	GameState.troops = types.duplicate()  # the roster only grows: new recruits join the existing army
	player_army.spawn_formation(Unit.Faction.PLAYER, Vector2.UP, types, SPACING)
	_load_formation()  # same-sized army as last time: put it back where it stood
	shop.get_parent().queue_free()
	bar.visible = true
	mode_button.visible = true   # only while placing troops
	deployed = true
	queue_redraw()   # show the deployment zone
	_update_roster_label()
	message.text = ""

# Saves where each of the player's soldiers is standing, with the army's makeup.
func _save_formation() -> void:
	var types: Array = []
	var points: Array = []
	for u in player_army.units:
		types.append(u.unit_type)
		points.append([u.global_position.x, u.global_position.y])
	var file := FileAccess.open(FORMATION_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"types": types, "points": points}))

# Puts the soldiers back where they stood when the last battle started. Each
# type keeps its saved spots in order; any extra recruits of a type go to free
# places near their default spot, so buying troops never scrambles the formation.
func _load_formation() -> void:
	if not FileAccess.file_exists(FORMATION_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FORMATION_PATH))
	if not (data is Dictionary) or not data.has("types") or not data.has("points"):
		return  # missing, damaged, or saved by an older version
	var saved_types: Variant = data["types"]
	var points: Variant = data["points"]
	if not (saved_types is Array) or not (points is Array) or points.size() != saved_types.size():
		return
	var saved := {}   # type -> saved positions, in order
	for i in points.size():
		var p: Variant = points[i]
		if not (p is Array) or p.size() != 2:
			return
		if not saved.has(saved_types[i]):
			saved[saved_types[i]] = []
		saved[saved_types[i]].append(Vector2(p[0], p[1]))
	var area := _player_half()
	var used := {}
	var recruits: Array[Unit] = []
	var placed: Array[Vector2] = []
	for u in player_army.units:
		var n: int = used.get(u.unit_type, 0)
		used[u.unit_type] = n + 1
		if saved.has(u.unit_type) and n < saved[u.unit_type].size():
			u.global_position = (saved[u.unit_type][n] as Vector2).clamp(area.position, area.end)
			placed.append(u.global_position)
		else:
			recruits.append(u)
	# New recruits join their own kind (or, failing that, the army as a whole) and take
	# the nearest free place, so they never end up far from the rest.
	var offsets: Array[Vector2] = []
	for col in range(-8, 9):
		for row in range(-8, 9):
			offsets.append(Vector2(col, row) * SPACING)
	offsets.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.length_squared() < q.length_squared())
	for u in recruits:
		var anchor := u.global_position   # its default spot, if nobody was saved
		var mates: Array = saved.get(u.unit_type, [])
		var pool: Array = mates if not mates.is_empty() else placed
		if not pool.is_empty():
			anchor = Vector2.ZERO
			for p: Vector2 in pool:
				anchor += p
			anchor /= pool.size()
		var spot := anchor.clamp(area.position, area.end)
		for off in offsets:
			var candidate: Vector2 = (anchor + off).clamp(area.position, area.end)
			if _is_free(candidate, placed):
				spot = candidate
				break
		u.global_position = spot
		placed.append(spot)

func _is_free(point: Vector2, others: Array[Vector2]) -> bool:
	for o in others:
		if o.distance_to(point) < SPACING * 0.9:
			return false
	return true

# Where the player may send units: anywhere except the enemy's half.
func _player_half() -> Rect2:
	var size := get_viewport_rect().size
	# Only the enemy's half is off limits; everything else is open now that the camera can roam.
	return Rect2(-FIELD_LIMIT, size.y / 2.0, FIELD_LIMIT * 2.0, FIELD_LIMIT)

func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE  # so Space/Enter don't "press" a focused button
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 62)
	button.add_theme_font_size_override("font_size", 22)
	if callback.is_valid():
		button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _make_army(army_name: String, faction: Unit.Faction, front: Vector2, facing: Vector2, types: Array, health_mult: float = 1.0) -> Army:
	var army := Army.new()
	army.name = army_name
	army.position = front
	add_child(army)
	army.spawn_formation(faction, facing, types, SPACING, health_mult)
	return army

func _unhandled_input(event: InputEvent) -> void:
	if _handle_camera(event):
		return
	if deployed and not battle_started and not battle_over and event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		_start_battle()

# Returns true if the event was a camera control.
func _handle_camera(event: InputEvent) -> bool:
	# Touch: pinch to zoom and drag with two fingers to pan.
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2:
			selection.suppressed = true   # a camera gesture, not a selection
			selection.cancel_drag()
			_reset_gesture()
		elif _touches.is_empty():
			selection.suppressed = false
		return false
	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var points: Array = _touches.values()
			var mid: Vector2 = (points[0] + points[1]) / 2.0
			var dist: float = points[0].distance_to(points[1])
			camera.position -= (mid - _gesture_mid) / camera.zoom.x
			if _gesture_dist > 1.0 and dist > 1.0:
				_zoom_at(mid, dist / _gesture_dist)
			_gesture_mid = mid
			_gesture_dist = dist
			return true
		return false
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
			return true
		if event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var factor := ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP
			_zoom_at(get_viewport().get_mouse_position(), factor)
			return true
	elif event is InputEventMouseMotion and _panning:
		camera.position -= event.relative / camera.zoom.x
		return true
	return false

func _reset_gesture() -> void:
	var points: Array = _touches.values()
	_gesture_mid = (points[0] + points[1]) / 2.0
	_gesture_dist = points[0].distance_to(points[1])

# Zoom while keeping the world point under `screen_pos` where it is.
func _zoom_at(screen_pos: Vector2, factor: float) -> void:
	var old_zoom := camera.zoom.x
	var new_zoom := clampf(old_zoom * factor, ZOOM_MIN, ZOOM_MAX)
	var half := get_viewport_rect().size / 2.0
	var world_point := camera.position + (screen_pos - half) / old_zoom
	camera.zoom = Vector2.ONE * new_zoom
	camera.position = world_point - (screen_pos - half) / new_zoom

func _start_battle() -> void:
	if not deployed or battle_started or battle_over:
		return
	battle_started = true
	queue_redraw()   # the zone overlay goes away
	_update_roster_label()
	# Orders stay possible during the fight, and now reach the enemy's half too.
	selection.allowed_area = Rect2(-FIELD_LIMIT, -FIELD_LIMIT, FIELD_LIMIT * 2.0, FIELD_LIMIT * 2.0)
	selection.clear_selection()
	_save_formation()  # remember the formation the player went into battle with
	player_army.fighting = true
	computer_army.fighting = true
	message.text = ""
	start_button.disabled = true
	mode_button.visible = false
	selection.mode = Selection.Mode.SELECT

func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	fullscreen_button.text = "Fullscreen" if full else "Exit fullscreen"

# Keeps the HUD pinned to the screen edges when the visible area changes shape.
# On a small screen (a phone held sideways) everything would be tiny, so the
# whole interface is scaled up until it's comfortable to read and touch.
func _apply_ui_scale() -> void:
	var factor := 1.0
	if OS.has_feature("web"):
		var css_short: float = float(JavaScriptBridge.eval("Math.min(window.innerWidth, window.innerHeight)", true))
		if css_short > 0.0:
			factor = clampf(0.9 / (css_short / 648.0), 1.0, 1.8)
	if not is_equal_approx(get_window().content_scale_factor, factor):
		get_window().content_scale_factor = factor

# Select: click units to select them. Move: click anywhere to send the selection there.
func _toggle_mode() -> void:
	selection.mode = Selection.Mode.SELECT if selection.mode == Selection.Mode.MOVE else Selection.Mode.MOVE
	_update_mode_button()

func _update_mode_button() -> void:
	var moving := selection.mode == Selection.Mode.MOVE
	mode_button.text = "Mode: Move" if moving else "Mode: Select"
	mode_button.modulate = Color("ffe066") if moving else Color.WHITE

func _layout_ui() -> void:
	_apply_ui_scale()
	var size := get_viewport_rect().size
	roster_box.size = Vector2(600, maxf(120.0, size.y - roster_box.position.y - BUTTON_BAR_HEIGHT))
	if shop_holder != null and is_instance_valid(shop):
		# Use more columns on wide screens, then shrink the shop to fit whatever is left.
		shop.set_columns_for(size)
		shop.reset_size()
		var wanted := shop.get_combined_minimum_size()
		var fit := minf(1.0, minf((size.y - 16.0) / wanted.y, (size.x - 16.0) / wanted.x))
		shop.scale = Vector2.ONE * fit
		shop_holder.custom_minimum_size = wanted * fit
	message.size = Vector2(size.x, 100)
	fullscreen_button.position = Vector2(size.x - 150.0 - 16.0, 12.0)
	bar.position = Vector2(16, size.y - BUTTON_BAR_HEIGHT + 14.0)
	bar.size = Vector2(size.x - 32.0, 62.0)
	mode_button.position = bar.position
	if result_bar != null:
		result_bar.position = bar.position
		result_bar.size = bar.size

func _roster_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

# Lists what the player owns. In the shop it includes what was just bought; in
# battle it shows survivors out of the total, e.g. "Militia: 5/8".
func _update_roster_label(pending: Dictionary = {}) -> void:
	var total := {}
	for t in GameState.troops:
		total[t] = total.get(t, 0) + 1
	for t in pending:
		total[t] = total.get(t, 0) + pending[t]
	var alive := {}
	if deployed:
		for u in player_army.units:
			alive[u.base_type] = alive.get(u.base_type, 0) + 1
	for child in roster_box.get_children():
		child.queue_free()
	for type_id: String in Unit.TYPES:
		if not total.has(type_id) or total[type_id] == 0:
			continue
		var text := "%d" % total[type_id]
		if battle_started and not battle_over:
			text = "%d/%d" % [alive.get(type_id, 0), total[type_id]]
		# Clicking a type's line selects every unit of that type, so it looks like a button.
		var line := Button.new()
		line.text = text
		line.icon = Unit.icon(type_id)
		line.tooltip_text = Unit.TYPES[type_id]["name"]
		line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		line.focus_mode = Control.FOCUS_NONE
		line.disabled = not deployed
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.custom_minimum_size = Vector2(124, 52)
		line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		line.add_theme_font_size_override("font_size", 24)
		line.add_theme_constant_override("icon_max_width", 48)
		line.add_theme_stylebox_override("normal", _roster_style(Color(0.06, 0.08, 0.1, 0.78), Color(1, 1, 1, 0.55)))
		line.add_theme_stylebox_override("hover", _roster_style(Color(0.2, 0.18, 0.05, 0.9), Color("ffe066")))
		line.add_theme_stylebox_override("pressed", _roster_style(Color("ffe066"), Color.WHITE))
		line.add_theme_stylebox_override("disabled", _roster_style(Color(0.06, 0.08, 0.1, 0.5), Color(1, 1, 1, 0.25)))
		line.add_theme_color_override("font_pressed_color", Color.BLACK)
		line.add_theme_color_override("font_hover_color", Color("ffe066"))
		line.pressed.connect(func():
			selection.select_type(type_id, Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)))
		roster_box.add_child(line)

func _on_enemy_unit_died(_unit: Unit) -> void:
	money += 1
	_update_money_label()

func _update_money_label() -> void:
	money_label.text = "$%d" % money

func _on_defeated(army: Army) -> void:
	battle_over = true
	player_army.fighting = false
	computer_army.fighting = false
	var won := army == computer_army

	# Carry the money over. The army itself is kept as bought: soldiers who fell
	# in this fight are back for the next one.
	GameState.money = money

	bar.visible = false
	result_bar = HBoxContainer.new()
	result_bar.position = bar.position
	result_bar.size = bar.size
	result_bar.add_theme_constant_override("separation", 10)
	bar.get_parent().add_child(result_bar)
	if won:
		message.text = "Victory!"
		_add_button(result_bar, "Next army", func():
			GameState.level += 1
			GameState.enemy_override = []   # an imported enemy only lasts for its own fight
			get_tree().reload_current_scene())
		_add_button(result_bar, "Replay this army", func(): get_tree().reload_current_scene())
	else:
		message.text = "Defeat!"
		_add_button(result_bar, "Try again", func(): get_tree().reload_current_scene())
	# Brief delay so a mashed tap can't skip past the result.
	var buttons := result_bar.get_children()
	for b in buttons:
		b.disabled = true
	get_tree().create_timer(1.0).timeout.connect(func():
		for b in buttons:
			if is_instance_valid(b):
				b.disabled = false)

func _draw() -> void:
	var size := get_viewport_rect().size
	if deployed and not battle_started and not battle_over:
		# Placement phase: make the player's zone obvious, and the enemy's off limits.
		draw_rect(Rect2(-4000.0, size.y / 2.0, 8000.0, 4000.0), Color(0.3, 1.0, 0.4, 0.10))
		draw_rect(Rect2(-4000.0, size.y / 2.0 - 4000.0, 8000.0, 4000.0), Color(1.0, 0.25, 0.2, 0.10))
		draw_line(Vector2(-4000.0, size.y / 2.0), Vector2(4000.0, size.y / 2.0), Color(1, 1, 1, 0.9), 4.0)
		var font := ThemeDB.fallback_font
		var label_pos := Vector2(size.x / 2.0 - 150.0, size.y / 2.0 + 34.0)
		draw_string(font, label_pos + Vector2(1, 2), "Your deployment zone", HORIZONTAL_ALIGNMENT_CENTER, 300.0, 26, Color(0, 0, 0, 0.6))
		draw_string(font, label_pos, "Your deployment zone", HORIZONTAL_ALIGNMENT_CENTER, 300.0, 26, Color(0.85, 1.0, 0.85, 0.95))
	# Dashed midline marking the edge of the player's half, running far past the screen.
	var x := -4000.0
	while x < 4000.0:
		draw_line(Vector2(x, size.y / 2.0), Vector2(x + 14.0, size.y / 2.0), Color(1, 1, 1, 0.35), 2.0)
		x += 28.0
