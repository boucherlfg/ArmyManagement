class_name Shop
extends PanelContainer
## The pre-battle shop: a grid of square unit tiles. Press a tile to buy one of
## that unit; each tile shows its price and how many of that unit you own in
## total. Then press Deploy. Emits `changed` after every purchase and `deployed`
## with {unit_type: count bought}.

signal deployed(purchases: Dictionary)
signal changed(purchases: Dictionary)
signal armies_requested   # open the import / export dialog
signal reset_requested   # sell the whole army back for its full price

const TILE_SIZE := 136.0
var _grid: GridContainer
const COLUMNS := 5

var money := 0
var owned: Dictionary = {}        # unit type -> how many the player already had
var counts: Dictionary = {}       # unit type -> how many bought this visit
var _tiles: Dictionary = {}       # unit type -> {button, owned_label}
var _money_label: Label
var _deploy_button: Button
var _undo_button: Button
var _reset_button: Button
var _reset_armed := false   # the first press only asks "are you sure?"
var _history: Array = []   # purchases made this visit, newest last: [type, how many]
var _buy_amount := 1       # units per press; -1 means as many as affordable

func setup(p_money: int, p_owned: Dictionary = {}) -> void:
	money = p_money
	owned = p_owned

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.1, 0.13, 0.94)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(22)
	style.border_color = Color("ffe066")
	style.set_border_width_all(3)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	# Title on the left, the undo button in the top-right corner.
	var header := HBoxContainer.new()
	var title_label := _label("Shop", 36, Color("ffe066"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var armies_button := Button.new()
	armies_button.text = "Import / Export"
	armies_button.focus_mode = Control.FOCUS_NONE
	armies_button.custom_minimum_size = Vector2(0, 60)
	armies_button.add_theme_font_size_override("font_size", 20)
	armies_button.pressed.connect(func(): armies_requested.emit())
	header.add_child(armies_button)
	_reset_button = Button.new()
	_reset_button.text = "Reset army"
	_reset_button.tooltip_text = "Sell every soldier back for its full price"
	_reset_button.focus_mode = Control.FOCUS_NONE
	_reset_button.custom_minimum_size = Vector2(0, 60)
	_reset_button.add_theme_font_size_override("font_size", 20)
	_reset_button.disabled = owned.is_empty()
	_reset_button.pressed.connect(_on_reset_pressed)
	header.add_child(_reset_button)
	_undo_button = Button.new()
	_undo_button.icon = load("res://assets/icons/undo.png")
	_undo_button.expand_icon = true
	_undo_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_undo_button.tooltip_text = "Undo last purchase"
	_undo_button.focus_mode = Control.FOCUS_NONE
	_undo_button.custom_minimum_size = Vector2(60, 60)
	_undo_button.add_theme_constant_override("icon_max_width", 36)
	_undo_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_undo_button.pressed.connect(_undo)
	header.add_child(_undo_button)
	box.add_child(header)
	_money_label = _label("", 26, Color.WHITE)
	box.add_child(_money_label)

	# How many one press buys: 1, 10, 100, or as many as the money allows.
	var amounts := HBoxContainer.new()
	amounts.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for option: Array in [["x1", 1], ["x10", 10], ["x100", 100], ["MAX", -1]]:
		var b := Button.new()
		b.text = option[0]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = option[1] == _buy_amount
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(88, 46)
		b.add_theme_font_size_override("font_size", 22)
		var amount: int = option[1]
		b.pressed.connect(func(): _buy_amount = amount)
		amounts.add_child(b)
	box.add_child(amounts)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	box.add_child(_grid)

	for type_id: String in Unit.TYPES:
		var stats: Dictionary = Unit.TYPES[type_id]
		if stats.get("hidden", false):
			continue   # not for sale
		counts[type_id] = 0
		_add_tile(_grid, type_id, stats)

	_deploy_button = Button.new()
	_deploy_button.text = "Deploy troops"
	_deploy_button.focus_mode = Control.FOCUS_NONE
	_deploy_button.custom_minimum_size = Vector2(0, 64)
	_deploy_button.add_theme_font_size_override("font_size", 26)
	_deploy_button.pressed.connect(func(): deployed.emit(counts.duplicate()))
	_deploy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_deploy_button)
	_refresh()

# One square button: the unit's icon, its price, and how many are owned in total.
func _add_tile(grid: GridContainer, type_id: String, stats: Dictionary) -> void:
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = Vector2(TILE_SIZE, TILE_SIZE)
	tile.tooltip_text = stats["name"]
	tile.add_theme_stylebox_override("normal", _tile_style(Color(0.16, 0.18, 0.23), Color(1, 1, 1, 0.35)))
	tile.add_theme_stylebox_override("hover", _tile_style(Color(0.24, 0.24, 0.2), Color("ffe066")))
	tile.add_theme_stylebox_override("pressed", _tile_style(Color(0.4, 0.36, 0.14), Color.WHITE))
	tile.add_theme_stylebox_override("disabled", _tile_style(Color(0.12, 0.13, 0.16), Color(1, 1, 1, 0.15)))
	tile.pressed.connect(func(): _buy(type_id))
	grid.add_child(tile)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	tile.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	margin.add_child(column)

	var title := _label(stats["name"], 17, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	var icon := TextureRect.new()
	icon.texture = Unit.icon(type_id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var price := _label("$%d" % stats["cost"], 24, Color("ffe066"))
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(price)
	var owned_label := _label("", 24, Color.WHITE)
	owned_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(owned_label)
	_tiles[type_id] = {"button": tile, "owned": owned_label}

# Wider screens get more columns (so fewer rows and a shorter shop).
func set_columns_for(screen: Vector2) -> void:
	if _grid == null:
		return
	var tiles := _grid.get_child_count()
	var fit := int((screen.x - 80.0) / (TILE_SIZE + 12.0))
	_grid.columns = clampi(fit, COLUMNS, maxi(COLUMNS, tiles))

func spent() -> int:
	var total := 0
	for type_id: String in counts:
		total += counts[type_id] * Unit.TYPES[type_id]["cost"]
	return total

func _buy(type_id: String) -> void:
	var cost: int = Unit.TYPES[type_id]["cost"]
	var affordable := (money - spent()) / cost
	var n := affordable if _buy_amount < 0 else mini(_buy_amount, affordable)
	if n <= 0:
		return
	counts[type_id] += n
	_history.append([type_id, n])
	_refresh()
	changed.emit(counts.duplicate())

# What a click on the money display gives: $10 per unit of the buy toggle, $10,000 on MAX.
func money_click_amount() -> int:
	return 10000 if _buy_amount < 0 else 10 * _buy_amount

func add_money(amount: int) -> void:
	money += amount
	_refresh()
	changed.emit(counts.duplicate())

func _on_reset_pressed() -> void:
	if _reset_armed:
		reset_requested.emit()
		return
	_reset_armed = true
	_reset_button.text = "Sure? Tap again"
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(_reset_button):
		_reset_armed = false
		_reset_button.text = "Reset army"

# Takes back the most recent purchase of this visit (repeat to take back more).
func _undo() -> void:
	if _history.is_empty():
		return
	var last: Array = _history.pop_back()   # takes back the whole last press
	counts[last[0]] -= last[1]
	_refresh()
	changed.emit(counts.duplicate())

func _refresh() -> void:
	_undo_button.disabled = _history.is_empty()
	var left := money - spent()
	_money_label.text = "You have $%d to spend" % left
	var total_units := 0
	for type_id: String in _tiles:
		var total: int = owned.get(type_id, 0) + counts[type_id]
		total_units += total
		var tile: Dictionary = _tiles[type_id]
		tile["owned"].text = "x%d" % total   # everything of this type the player owns
		var affordable: bool = left >= Unit.TYPES[type_id]["cost"]
		tile["button"].disabled = not affordable
		tile["button"].modulate = Color.WHITE if affordable else Color(1, 1, 1, 0.55)
	_deploy_button.disabled = total_units == 0

func _tile_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
