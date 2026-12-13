class_name Unit
extends Node2D

enum Faction { PLAYER, COMPUTER }

# Stats per unit type. Add new unit types here later.
const TYPES := {
	"militia": {
		"name": "Militia",
		"cost": 5,
		"health": 10,
		"attack": 2,
		"radius": 14.0,
		"speed": 60.0,
		"reach": 36.0,         # centre-to-centre distance at which it can strike
		"attack_cooldown": 0.8,
	},
	"pikeman": {
		"name": "Pikeman",
		"cost": 5,
		"health": 9,
		"attack": 2,
		"radius": 14.0,
		"speed": 52.0,
		"reach": 68.0,          # a long pike keeps enemies at a distance
		"attack_cooldown": 1.0,
		"bonus_vs": {"cavalry": 3.0},   # damage multiplier against mounted units
	},
	"heavy": {
		"name": "Heavy infantry",
		"cost": 8,
		"health": 22,
		"attack": 3,
		"radius": 16.0,
		"speed": 38.0,
		"reach": 38.0,
		"attack_cooldown": 1.0,
		"ranged_damage_taken": 0.5,    # shield and armour: arrows do half damage
	},
	"cavalry": {
		"name": "Cavalry",
		"cost": 8,
		"health": 7,           # 70% of a militia's health
		"dismounts_into": "dismounted",  # when "killed", the rider fights on foot
		"attack": 3,
		"radius": 17.0,
		"speed": 135.0,        # much faster than infantry
		"accel": 420.0,        # quick to get going and to turn
		"reach": 44.0,
		"attack_cooldown": 1.4,
		"hit_and_run": true,   # rides through its target and loops back for another pass
		"turn_rate": 2.2,      # radians/second at most: a horse can't turn on the spot
	},
	# Not sold in the shop: what a cavalry rider becomes when his horse goes down.
	"dismounted": {
		"name": "Dismounted rider",
		"hidden": true,
		"cost": 0,
		"health": 7,           # 70% of a militia's health
		"attack": 2,
		"radius": 14.0,
		"speed": 60.0,
		"reach": 36.0,
		"attack_cooldown": 0.8,
	},
	"catapult": {
		"name": "Catapult",
		"cost": 12,
		"health": 12,
		"attack": 6,
		"radius": 18.0,
		"speed": 24.0,
		"reach": 400.0,        # outranges everything
		"attack_cooldown": 3.2,
		"ranged": true,
		"projectile": "boulder",
		"splash": 50.0,        # radius of the blast
	},
	"archer": {
		"name": "Archer",
		"cost": 5,
		"health": 6,
		"attack": 2,
		"radius": 14.0,
		"speed": 55.0,
		"reach": 230.0,        # shoots from far away
		"attack_cooldown": 0.8,
		"ranged": true,
	},
}

const FACTION_COLORS := {
	Faction.PLAYER: Color("3a6fd8"),
	Faction.COMPUTER: Color("c9483f"),
}

# Sprite layers per unit type. "clothes" is grayscale and gets tinted with the
# faction colour, so one sprite serves every front.
const SPRITES := {
	"militia": {
		"legs": "res://assets/militia/legs.png",
		"clothes": "res://assets/militia/clothes.png",
		"body": "res://assets/militia/body.png",
		"weapon": "res://assets/militia/sword.png",
		"weapon_pivot": Vector2(-1.5, -11.0),  # texture point that sits in the hand
	},
	"pikeman": {
		"legs": "res://assets/militia/legs.png",
		"clothes": "res://assets/militia/clothes.png",
		"body": "res://assets/pikeman/body.png",
		"weapon": "res://assets/pikeman/pike.png",
		"weapon_pivot": Vector2(-1.5, -24.0),
	},
	"heavy": {
		"legs": "res://assets/militia/legs.png",
		"clothes": "res://assets/heavy/clothes.png",
		"body": "res://assets/heavy/body.png",
		"shield": "res://assets/heavy/shield.png",   # tinted overlay, drawn over the body
		"weapon": "res://assets/militia/sword.png",
		"weapon_pivot": Vector2(-1.5, -11.0),
	},
	"catapult": {
		"legs": "res://assets/catapult/legs.png",     # the wooden frame and wheels
		"clothes": "res://assets/catapult/clothes.png",
		"body": "res://assets/catapult/body.png",      # arm and bucket
	},
	"cavalry": {
		"legs": "res://assets/cavalry/legs.png",   # the horse
		"clothes": "res://assets/cavalry/clothes.png",
		"body": "res://assets/cavalry/body.png",
		"weapon": "res://assets/militia/spear.png",  # used as a lance
		"weapon_pivot": Vector2(-1.5, -14.0),
		"weapon_pos": Vector2(13.0, -37.0),          # the rider's right hand
	},
	"dismounted": {
		"legs": "res://assets/militia/legs.png",
		"clothes": "res://assets/militia/clothes.png",
		"body": "res://assets/militia/body.png",
		"weapon": "res://assets/militia/sword.png",
		"weapon_pivot": Vector2(-1.5, -11.0),
	},
	"archer": {
		"legs": "res://assets/militia/legs.png",
		"clothes": "res://assets/militia/clothes.png",
		"body": "res://assets/archer/body.png",
		"hood": "res://assets/archer/hood.png",   # optional extra tinted layer, drawn over the face
		"weapon": "res://assets/archer/bow.png",
		"weapon_pivot": Vector2(-2.5, -12.0),
	},
}
const SPRITE_SCALE := 2.0

# A small picture of a unit type, for menus and lists.
static func icon(type_id: String) -> Texture2D:
	return load("res://assets/icons/%s.png" % type_id)

var faction: Faction = Faction.PLAYER
var unit_type: String = "militia"
var base_type: String = "militia"   # what it was bought as (stays the same if it dismounts)
var health: int = 10
var max_health: int = 10
var _health_mult := 1.0       # enemy armies get tougher soldiers at higher levels
var alive := true
var army: Army          # set by Army when spawning

# Per-unit personality, so no two units behave identically.
var _speed_mul := 1.0
var _cooldown_mul := 1.0
var _phase := 0.0       # offset for wobble
var _react_delay := 0.0 # how long after the battle starts before it moves

var _velocity := Vector2.ZERO
var _target: Unit
var _retarget_in := 0.0
var _cooldown := 0.0
var _windup := -1.0     # >= 0 while swinging
var _lunge := 0.0       # 0..1 visual attack lunge
var _swing_dir := Vector2.DOWN  # direction of the current attack
var _hurt_flash := 0.0
var _time := 0.0
var _was_fighting := false
var _heading := NAN          # hit-and-run units: the direction they are galloping in (radians)

var selected := false
var slot := Vector2.ZERO     # place in the army's original formation (used to re-form it)
var has_order := false       # walking to a player-given destination
var _order_pos := Vector2.ZERO
var _order_timeout := 0.0    # gives up if blocked, so units never get stuck forever

var _visuals: Node2D
var _sprite_height := 48.0   # on-screen height of the sprite, for the health bar
var _clothes: Sprite2D
var _weapon: Sprite2D

const ACCEL := 220.0
const WINDUP_TIME := 0.3

func setup(p_faction: Faction, p_type: String = "militia", health_mult: float = 1.0) -> void:
	faction = p_faction
	unit_type = p_type
	base_type = p_type
	_health_mult = health_mult
	max_health = roundi(TYPES[p_type]["health"] * health_mult)
	health = max_health
	_speed_mul = randf_range(0.8, 1.2)
	_cooldown_mul = randf_range(0.85, 1.25)
	_phase = randf() * TAU
	_react_delay = randf_range(0.0, 1.2)
	_cooldown = randf() * TYPES[p_type]["attack_cooldown"]
	_build_sprites()
	queue_redraw()

func _build_sprites() -> void:
	var paths: Dictionary = SPRITES[unit_type]
	_visuals = Node2D.new()
	_visuals.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # keep pixel art crisp
	add_child(_visuals)

	# Layers, back to front. All are 16x24 front-view images with the feet on
	# the bottom edge; the unit's position is where it stands.
	_add_layer(paths["legs"])

	# The weapon is held in the right hand, so it goes behind the hand/body layer.
	# (Siege engines have none.)
	_weapon = null
	if paths.has("weapon"):
		_weapon = Sprite2D.new()
		_weapon.texture = load(paths["weapon"])
		_weapon.centered = false
		_weapon.offset = paths["weapon_pivot"]   # pivot at the grip
		_weapon.position = paths.get("weapon_pos", Vector2(13.0, -29.0))  # the right hand
		_weapon.scale = Vector2.ONE * SPRITE_SCALE
		_visuals.add_child(_weapon)

	_clothes = _add_layer(paths["clothes"])
	_clothes.modulate = FACTION_COLORS[faction]  # faction colouring
	_add_layer(paths["body"])
	# Optional tinted overlays drawn over the body (archer hood, heavy shield).
	for overlay in ["hood", "shield"]:
		if paths.has(overlay):
			var layer_sprite := _add_layer(paths[overlay])
			layer_sprite.modulate = FACTION_COLORS[faction].darkened(0.1)
	_update_visuals()

func _add_layer(path: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)  # feet at the node's origin
	_sprite_height = sprite.texture.get_height() * SPRITE_SCALE
	sprite.scale = Vector2.ONE * SPRITE_SCALE
	_visuals.add_child(sprite)
	return sprite

func _update_visuals() -> void:
	# Little hop while walking.
	var bob := 0.0
	if _velocity.length() > 8.0:
		bob = -absf(sin(_time * 11.0 + _phase)) * 2.5
	if TYPES[unit_type].get("ranged", false):
		# Archers recoil a little as they loose an arrow.
		_visuals.position = -_swing_dir * _lunge * 3.0 + Vector2(0, bob)
		if _weapon:
			_weapon.rotation = 0.0
	else:
		# Lunge toward the target and point the spear at it.
		_visuals.position = _swing_dir * _lunge * 7.0 + Vector2(0, bob)
		if _weapon:
			_weapon.rotation = lerp_angle(0.0, _swing_dir.angle() + PI / 2.0, _lunge)
	# Brief white flash when hit.
	_visuals.modulate = Color(1.8, 1.8, 1.8) if _hurt_flash > 0.0 else Color.WHITE

func set_selected(value: bool) -> void:
	if selected != value:
		selected = value
		queue_redraw()

# Where the soldier's body is on screen (used for click / box selection).
func body_center() -> Vector2:
	return global_position + Vector2(0, -22)

# Walk to a world position. Overrides fighting until the unit arrives.
func order_move(dest: Vector2) -> void:
	has_order = true
	_order_pos = dest
	_windup = -1.0
	_heading = NAN
	_target = null
	var stats: Dictionary = TYPES[unit_type]
	_order_timeout = global_position.distance_to(dest) / (stats["speed"] * 0.7) + 3.0

func _follow_order(delta: float) -> void:
	var stats: Dictionary = TYPES[unit_type]
	var to := _order_pos - global_position
	var dist := to.length()
	_order_timeout -= delta
	if dist < 8.0 or _order_timeout <= 0.0:
		has_order = false
		return
	var speed: float = stats["speed"] * _speed_mul * minf(1.0, dist / 30.0 + 0.2)
	_velocity = _velocity.move_toward(to / dist * speed, stats.get("accel", ACCEL) * delta)
	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

func _process(delta: float) -> void:
	if not alive:
		return
	_time += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_lunge = maxf(0.0, _lunge - delta * 5.0)
	_update_visuals()
	if has_order:
		_follow_order(delta)
		return
	if not army or not army.fighting or not army.enemy:
		# Idle: just settle any leftover momentum.
		if _velocity != Vector2.ZERO:
			_velocity = _velocity.move_toward(Vector2.ZERO, ACCEL * 2.0 * delta)
			position += _velocity * delta
		return

	var stats: Dictionary = TYPES[unit_type]

	# Soldiers don't all react at the same instant when the battle starts.
	if not _was_fighting:
		_was_fighting = true
	if _react_delay > 0.0:
		_react_delay -= delta
		return

	_cooldown = maxf(0.0, _cooldown - delta)

	# Stick with a target for a while rather than flipping every frame.
	_retarget_in -= delta
	if _target == null or not is_instance_valid(_target) or not _target.alive or _retarget_in <= 0.0:
		_target = army.enemy.nearest_to(global_position)
		_retarget_in = randf_range(1.0, 2.5)
	if _target == null:
		return

	var to_target := _target.global_position - global_position
	var dist := to_target.length()
	var dir := to_target / maxf(dist, 0.001)


	var accel: float = stats.get("accel", ACCEL)
	var hit_and_run: bool = stats.get("hit_and_run", false)

	if hit_and_run:
		# Cavalry gallop at their target with a limited turning rate. After a
		# strike they carry on straight and have to swing round in a wide loop
		# before they can charge again.
		if is_nan(_heading):
			_heading = dir.angle()
		if dist <= stats["reach"] and _cooldown <= 0.0:
			_swing_dir = dir
			_strike(stats)
		var max_turn: float = stats.get("turn_rate", 2.2) * delta
		_heading += clampf(angle_difference(_heading, dir.angle()), -max_turn, max_turn)
		var gallop: Vector2 = Vector2.from_angle(_heading) * stats["speed"] * _speed_mul
		_velocity = _velocity.move_toward(gallop, accel * delta)
	# Swing in progress: strike lands when the wind-up finishes.
	elif _windup >= 0.0:
		_windup -= delta
		_lunge = 1.0 - clampf(_windup / WINDUP_TIME, 0.0, 1.0)
		if _windup < 0.0:
			_strike(stats)
		_velocity = _velocity.move_toward(Vector2.ZERO, ACCEL * 2.0 * delta)
	elif dist <= stats["reach"]:
		_velocity = _velocity.move_toward(Vector2.ZERO, ACCEL * 2.0 * delta)
		if _cooldown <= 0.0:
			_windup = WINDUP_TIME * randf_range(0.8, 1.3)
			_swing_dir = dir
	else:
		# Advance with a slight weaving so the line isn't a rigid march.
		var weave := dir.rotated(sin(_time * 2.3 + _phase) * 0.18)
		var desired: Vector2 = weave * stats["speed"] * _speed_mul
		_velocity = _velocity.move_toward(desired, accel * delta)

	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

func _strike(stats: Dictionary) -> void:
	_lunge = 1.0
	_cooldown = stats["attack_cooldown"] * _cooldown_mul * randf_range(0.85, 1.3)
	if stats.get("ranged", false):
		if _target != null and is_instance_valid(_target) and _target.alive:
			var start := global_position + Vector2(0, -28)
			if stats.get("projectile", "arrow") == "boulder":
				# Lobbed stone: lands on the predicted spot and bursts.
				var aim_point := Arrow.predict(start, _target.global_position, _target._velocity, Boulder.SPEED)
				_swing_dir = (aim_point - start).normalized()
				var boulder := Boulder.new()
				boulder.destination = aim_point
				boulder.damage = stats["attack"]
				boulder.splash = stats["splash"]
				boulder.enemy = army.enemy
				army.get_parent().add_child(boulder)
				boulder.global_position = global_position + Vector2(0, -6)
				boulder.setup_flight()
			else:
				# Lead the target: aim where it will be, given how it is moving now.
				var aim := Arrow.predict(start, _target.body_center(), _target._velocity)
				var heading := (aim - start).normalized()
				_swing_dir = heading
				var arrow := Arrow.new()
				arrow.velocity = heading * Arrow.SPEED
				arrow.rotation = heading.angle()
				arrow.damage = stats["attack"]
				arrow.enemy = army.enemy
				army.get_parent().add_child(arrow)
				arrow.global_position = start
		return
	if _target != null and is_instance_valid(_target) and _target.alive \
			and global_position.distance_to(_target.global_position) <= stats["reach"] * 1.25:
		# Some weapons are especially good against certain unit types (pikes vs cavalry).
		var multiplier: float = stats.get("bonus_vs", {}).get(_target.unit_type, 1.0)
		_target.take_damage(roundi(stats["attack"] * multiplier), (_target.global_position - global_position).normalized())

# Push away from anyone (friend or foe) that is too close.
func _separation() -> Vector2:
	var min_dist: float = TYPES[unit_type]["radius"] * 2.0
	var push := Vector2.ZERO
	for a: Army in [army, army.enemy]:
		for other: Unit in a.units:
			if other == self or not other.alive:
				continue
			var d: Vector2 = global_position - other.global_position
			var l: float = d.length()
			if l > 0.001 and l < min_dist:
				push += d / l * (min_dist - l) / min_dist
	return push

# The mount is lost: carry on the fight as infantry, with fresh (reduced) health.
func _dismount() -> void:
	unit_type = TYPES[unit_type]["dismounts_into"]
	max_health = roundi(TYPES[unit_type]["health"] * _health_mult)
	health = max_health
	_velocity = Vector2.ZERO
	_windup = -1.0
	_heading = NAN
	_lunge = 0.0
	_visuals.queue_free()
	_build_sprites()
	queue_redraw()

func take_damage(amount: int, from_dir: Vector2 = Vector2.ZERO) -> void:
	if not alive:
		return
	health -= amount
	_hurt_flash = 0.12
	_velocity += from_dir * 70.0  # small knockback
	if health <= 0 and TYPES[unit_type].has("dismounts_into"):
		_dismount()
	elif health <= 0:
		alive = false
		selected = false
		army.on_unit_died(self)
		queue_free()
	else:
		queue_redraw()

# Only the ground shadow and health bar are drawn here; the soldier is sprites.
func _draw() -> void:
	var r: float = TYPES[unit_type]["radius"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.25))
	if selected:
		draw_arc(Vector2.ZERO, r + 5.0, 0.0, TAU, 32, Color("8dff8d"), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if health < max_health:
		var w := r * 2.0
		var top := -_sprite_height - 8.0
		draw_rect(Rect2(-r, top, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-r, top, w * float(health) / max_health, 4), Color("5fd35f"))
