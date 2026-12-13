class_name Shop
extends PanelContainer
## The pre-battle shop: press a unit's button to buy one, then press Deploy.
## Emits `deployed` with {unit_type: count}, and `changed` after every purchase.

signal deployed(purchases: Dictionary)
signal changed(purchases: Dictionary)

var money := 0
var existing := 0                 # soldiers already in the army from earlier fights
var counts: Dictionary = {}       # unit type -> how many bought this visit
var _rows: Dictionary = {}        # unit type -> {button, count}
var _money_label: Label
var _deploy_button: Button

func setup(p_money: int, p_existing: int = 0, enemy_text: String = "") -> void:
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
	if enemy_text != "":
		box.add_child(_label("Enemy: " + enemy_text, 22, Color("ff9a8f")))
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

		# One button per unit type: each press buys one.
		var buy := Button.new()
		buy.text = "Buy %s  ($%d)" % [stats["name"], stats["cost"]]
		buy.focus_mode = Control.FOCUS_NONE
		buy.custom_minimum_size = Vector2(300, 56)
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy.add_theme_font_size_override("font_size", 26)
		buy.pressed.connect(func(): _buy(type_id))
		row.add_child(buy)

		var count_label := _label("", 26, Color.WHITE)
		count_label.custom_minimum_size = Vector2(70, 0)
		row.add_child(count_label)
		_rows[type_id] = {"button": buy, "count": count_label}

	_deploy_button = Button.new()
	_deploy_button.text = "Deploy troops"
	_deploy_button.focus_mode = Control.FOCUS_NONE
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

func _buy(type_id: String) -> void:
	if spent() + Unit.TYPES[type_id]["cost"] > money:
		return
	counts[type_id] += 1
	_refresh()
	changed.emit(counts.duplicate())

func _refresh() -> void:
	var left := money - spent()
	_money_label.text = "You have $%d to spend" % left
	var total_units := 0
	for type_id: String in counts:
		total_units += counts[type_id]
		var row: Dictionary = _rows[type_id]
		row["count"].text = "x %d" % counts[type_id]
		row["button"].disabled = left < Unit.TYPES[type_id]["cost"]
	_deploy_button.disabled = total_units + existing == 0

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
