class_name Shop
extends PanelContainer
## The pre-battle shop: spend money on units, then press Deploy.
## Emits `deployed` with {unit_type: count}.

signal deployed(purchases: Dictionary)

var money := 0
var existing := 0                 # soldiers already in the army from earlier fights
var counts: Dictionary = {}       # unit type -> how many bought
var _rows: Dictionary = {}        # unit type -> {count, plus, minus}
var _money_label: Label
var _deploy_button: Button

func setup(p_money: int, p_existing: int = 0) -> void:
	money = p_money
	existing = p_existing

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.1, 0.13, 0.94)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	style.border_color = Color("ffe066")
	style.set_border_width_all(3)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	box.add_child(_label("Shop", 36, Color("ffe066")))
	_money_label = _label("", 26, Color.WHITE)
	box.add_child(_money_label)
	if existing > 0:
		box.add_child(_label("Your army: %d soldiers" % existing, 22, Color("9fd3ff")))

	for type_id: String in Unit.TYPES:
		var stats: Dictionary = Unit.TYPES[type_id]
		if stats.get("hidden", false):
			continue   # not for sale
		counts[type_id] = 0
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)

		var name_label := _label(stats["name"], 26, Color.WHITE)
		name_label.custom_minimum_size = Vector2(150, 0)
		row.add_child(name_label)
		var price := _label("$%d" % stats["cost"], 26, Color("ffe066"))
		price.custom_minimum_size = Vector2(60, 0)
		row.add_child(price)

		var minus := _button("-")
		minus.pressed.connect(func(): _change(type_id, -1))
		row.add_child(minus)
		var count_label := _label("0", 28, Color.WHITE)
		count_label.custom_minimum_size = Vector2(50, 0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(count_label)
		var plus := _button("+")
		plus.pressed.connect(func(): _change(type_id, 1))
		row.add_child(plus)
		_rows[type_id] = {"count": count_label, "plus": plus, "minus": minus}

	_deploy_button = _button("Deploy troops")
	_deploy_button.custom_minimum_size = Vector2(0, 64)
	_deploy_button.add_theme_font_size_override("font_size", 26)
	_deploy_button.pressed.connect(func(): deployed.emit(counts.duplicate()))
	box.add_child(_deploy_button)
	_refresh()

func spent() -> int:
	var total := 0
	for type_id: String in counts:
		total += counts[type_id] * Unit.TYPES[type_id]["cost"]
	return total

func _change(type_id: String, delta: int) -> void:
	var cost: int = Unit.TYPES[type_id]["cost"]
	if delta > 0 and spent() + cost > money:
		return
	counts[type_id] = maxi(0, counts[type_id] + delta)
	_refresh()

func _refresh() -> void:
	var left := money - spent()
	_money_label.text = "You have $%d to spend" % left
	var total_units := 0
	for type_id: String in counts:
		total_units += counts[type_id]
		var row: Dictionary = _rows[type_id]
		row["count"].text = str(counts[type_id])
		row["plus"].disabled = left < Unit.TYPES[type_id]["cost"]
		row["minus"].disabled = counts[type_id] == 0
	_deploy_button.disabled = total_units + existing == 0

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(64, 52)
	button.add_theme_font_size_override("font_size", 28)
	return button
