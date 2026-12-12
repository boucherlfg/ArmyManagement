extends Node2D

const PLAIN_COLOR := Color("7fae5a")
const RANKS := 4
const FILES := 10
const SPACING := 42.0

var player_army: Army
var computer_army: Army
var message: Label
var battle_started := false
var battle_over := false
var money := 0
var money_label: Label

const HELP_TEXT := "Click / Ctrl+click / drag to select. Right-click to move.\nPress Space to start the battle"

func _ready() -> void:
	y_sort_enabled = true  # soldiers nearer the bottom of the screen draw in front
	var size := get_viewport_rect().size
	var centre_x := size.x / 2.0

	# Player army at the bottom, facing up. Computer army at the top, facing down.
	player_army = _make_army("PlayerArmy", Unit.Faction.PLAYER, Vector2(centre_x, size.y / 2.0 + 90.0), Vector2.UP)
	computer_army = _make_army("ComputerArmy", Unit.Faction.COMPUTER, Vector2(centre_x, size.y / 2.0 - 90.0), Vector2.DOWN)
	player_army.enemy = computer_army
	computer_army.enemy = player_army
	player_army.defeated.connect(_on_defeated)
	computer_army.defeated.connect(_on_defeated)

	# The player earns $1 for every enemy unit killed.
	computer_army.unit_died.connect(_on_enemy_unit_died)

	var selection := Selection.new()
	selection.army = player_army
	selection.allowed_area = _player_half()
	add_child(selection)

	var layer := CanvasLayer.new()
	add_child(layer)
	message = Label.new()
	message.position = Vector2(0, 12)
	message.size = Vector2(size.x, 80)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 28)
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
	_update_money_label()
	message.text = HELP_TEXT

# The bottom half of the field; the player can't send units beyond the midline.
func _player_half() -> Rect2:
	var size := get_viewport_rect().size
	var margin := 24.0
	return Rect2(margin, size.y / 2.0, size.x - margin * 2.0, size.y / 2.0 - margin)

func _make_army(army_name: String, faction: Unit.Faction, front: Vector2, facing: Vector2) -> Army:
	var army := Army.new()
	army.name = army_name
	army.position = front
	add_child(army)
	army.spawn_formation(faction, facing, "militia", RANKS, FILES, SPACING)
	return army

func _unhandled_input(event: InputEvent) -> void:
	if battle_over:
		var again: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed)
		if again:
			get_tree().reload_current_scene()
	elif not battle_started and event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		battle_started = true
		player_army.fighting = true
		computer_army.fighting = true
		message.text = "Battle!"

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
	message.text = ("Victory! " if won else "Defeat! ") + "Click or press any key to restart"

func _draw() -> void:
	draw_rect(get_viewport_rect(), PLAIN_COLOR)
	# Faint dashed midline marking the edge of the player's half.
	var size := get_viewport_rect().size
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, size.y / 2.0), Vector2(x + 14.0, size.y / 2.0), Color(1, 1, 1, 0.35), 2.0)
		x += 28.0
