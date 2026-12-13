class_name GameState
## What carries over from one fight to the next. Static, so it survives the
## scene reload that happens between fights (but not a page refresh).

const START_MONEY := 40

static var money: int = START_MONEY
static var troops: Array = []   # unit type of every soldier the player owns (casualties come back)
static var fights_won := 0

static func reset() -> void:
	money = START_MONEY
	troops = []
	fights_won = 0
