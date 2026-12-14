class_name GameState
## What carries over from one fight to the next. Static, so it survives the
## scene reload that happens between fights (but not a page refresh).

const START_MONEY := 40

static var money: int = START_MONEY
static var troops: Array = []   # unit type of every soldier the player owns (casualties come back)
static var enemy_override: Array = []   # an imported enemy army (empty = the level's own)
static var level := 0           # which enemy army the player is facing (0 = first)

static func reset() -> void:
	money = START_MONEY
	troops = []
	level = 0
	enemy_override = []
