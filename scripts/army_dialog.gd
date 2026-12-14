class_name ArmyDialog
extends PanelContainer
## Import / export of armies as text. The box starts with the player's current army.

signal import_player(types: Array)
signal import_enemy(types: Array)
signal clear_enemy
signal closed

var _text: TextEdit
var _status: Label

func setup(current_code: String) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.97)
	style.border_color = Color("ffe066")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(560, 0)
	add_child(box)

	var title := Label.new()
	title.text = "Import / Export armies"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffe066"))
	box.add_child(title)

	var hint := Label.new()
	hint.text = "Your army is below. Copy it to share it, or paste a code (unit:count, ...) to load one."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	box.add_child(hint)

	_text = TextEdit.new()
	_text.text = current_code
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.custom_minimum_size = Vector2(0, 110)
	_text.add_theme_font_size_override("font_size", 22)
	box.add_child(_text)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 18)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	box.add_child(row1)
	_button(row1, "Copy", func():
		DisplayServer.clipboard_set(_text.text)
		_status.text = "Copied to the clipboard.")
	_button(row1, "Paste", func():
		_text.text = DisplayServer.clipboard_get()
		_status.text = "")
	_button(row1, "Close", func(): closed.emit())

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	box.add_child(row2)
	_button(row2, "Import as my army", func(): _import(import_player))
	_button(row2, "Import as enemy army", func(): _import(import_enemy))

	_button(box, "Back to the level's enemy army", func():
		clear_enemy.emit()
		_status.text = "The enemy is back to this level's army.")

func _import(target: Signal) -> void:
	var result := ArmyCode.decode(_text.text)
	if not result["ok"]:
		_status.text = result["error"]
		return
	target.emit(result["types"])

func _button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b
