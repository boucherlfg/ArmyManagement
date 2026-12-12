extends Node2D

const PLAIN_COLOR := Color("7fae5a")
const RANKS := 4
const FILES := 10
const SPACING := 42.0

var player_army: Army
var computer_army: Army

func _ready() -> void:
	var size := get_viewport_rect().size
	var centre_x := size.x / 2.0

	# Player army at the bottom, facing up. Computer army at the top, facing down.
	player_army = _make_army("PlayerArmy", Unit.Faction.PLAYER, Vector2(centre_x, size.y / 2.0 + 90.0), Vector2.UP)
	computer_army = _make_army("ComputerArmy", Unit.Faction.COMPUTER, Vector2(centre_x, size.y / 2.0 - 90.0), Vector2.DOWN)

func _make_army(army_name: String, faction: Unit.Faction, front: Vector2, facing: Vector2) -> Army:
	var army := Army.new()
	army.name = army_name
	army.position = front
	add_child(army)
	army.spawn_formation(faction, facing, "militia", RANKS, FILES, SPACING)
	return army

func _draw() -> void:
	draw_rect(get_viewport_rect(), PLAIN_COLOR)
