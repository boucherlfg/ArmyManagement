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
	"bearer": {
		"name": "Flag bearer",
		"cost": 8,
		"health": 10,
		"attack": 0,           # carries the flag, doesn't fight
		"radius": 14.0,
		"speed": 55.0,
		"reach": 130.0,        # stays this far back from the enemy
		"attack_cooldown": 1.0,
		"aura_radius": 150.0,  # allies this close hit harder, strike faster and move quicker
	},
	"priest": {
		"name": "Priest",
		"cost": 10,
		"health": 8,
		"attack": 0,
		"radius": 14.0,
		"speed": 52.0,
		"reach": 170.0,        # heal range
		"attack_cooldown": 1.9,
		"heals": 3,            # health restored per cast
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
	"mage": {
		"name": "Mage",
		"cost": 12,
		"health": 6,
		"attack": 2,
		"radius": 14.0,
		"speed": 50.0,
		"reach": 260.0,
		"attack_cooldown": 1.8,
		"ranged": true,
		"projectile": "fireball",
		"projectile_speed": 300.0,
		"ignite": 4.0,         # seconds a hit target keeps burning (1 damage a second)
	},
	"necromancer": {
		"name": "Necromancer",
		"cost": 12,
		"health": 8,
		"attack": 0,
		"radius": 14.0,
		"speed": 48.0,
		"reach": 220.0,        # range at which it can raise a corpse
		"attack_cooldown": 2.0,
		"raises": "skeleton",
		"raise_search": 500.0, # how far it will look for corpses
	},
	"cultist": {
		"name": "Cultist",
		"cost": 4,
		"health": 6,
		"attack": 0,
		"radius": 14.0,
		"speed": 50.0,
		"reach": 40.0,
		"attack_cooldown": 1.0,
		"ritual": true,        # chants in a summoning circle instead of fighting
	},
	"catapult": {
		"name": "Catapult",
		"cost": 12,
		"health": 12,
		"attack": 6,
		"radius": 18.0,
		"speed": 24.0,
		"reach": 320.0,        # fires at targets this close
		"max_range": 340.0,    # a stone never lands further than this from the catapult
		"inaccuracy": 0.18,    # scatter radius as a fraction of the distance (plus a base of 25px)
		"burn_multiplier": 3,  # wooden: burning does triple damage
		"attack_cooldown": 3.2,
		"ranged": true,
		"projectile": "boulder",
		"splash": 50.0,        # radius of the blast
		"no_corpse": true,     # a wrecked engine, not a body
	},
	# Not sold in the shop: summoned by a completed ritual.
	"demon": {
		"name": "Demon",
		"hidden": true,
		"cost": 0,
		"health": 100,
		"attack": 5,
		"radius": 22.0,
		"speed": 72.0,
		"reach": 54.0,
		"attack_cooldown": 1.5,
		"no_corpse": true,
		"no_knockback": true,
		"splash_fraction": 0.5,        # half the damage hits enemies next to the victim
		"splash_radius": 55.0,
		"splash_max_targets": 2,
		"ranged_damage_taken": 0.5,   # thick hide: arrows and fireballs do half damage
	},
	# Not sold in the shop: raised from corpses by necromancers.
	"skeleton": {
		"name": "Skeleton",
		"hidden": true,
		"cost": 0,
		"health": 5,
		"attack": 2,
		"radius": 14.0,
		"speed": 68.0,
		"reach": 34.0,
		"attack_cooldown": 0.9,
		"no_corpse": true,     # skeletons just fall apart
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
	"bearer": {
		"legs": "res://assets/bearer/legs.png",       # includes the flag pole
		"clothes": "res://assets/bearer/clothes.png",
		"body": "res://assets/bearer/body.png",
		"flag": "res://assets/bearer/flag.png",        # tinted overlay: the flag cloth
	},
	"priest": {
		"legs": "res://assets/priest/legs.png",
		"clothes": "res://assets/priest/clothes.png",
		"body": "res://assets/priest/body.png",
		"weapon": "res://assets/priest/staff.png",
		"weapon_pivot": Vector2(-2.5, -18.0),
	},
	"mage": {
		"legs": "res://assets/mage/legs.png",
		"clothes": "res://assets/mage/clothes.png",
		"body": "res://assets/mage/body.png",
		"hat": "res://assets/mage/hat.png",
		"weapon": "res://assets/mage/staff.png",
		"weapon_pivot": Vector2(-1.5, -20.0),
	},
	"necromancer": {
		"legs": "res://assets/necromancer/legs.png",
		"clothes": "res://assets/necromancer/clothes.png",
		"clothes_shade": 0.55,                          # darker robe than other casters
		"body": "res://assets/necromancer/body.png",
		"hood": "res://assets/necromancer/hood.png",
		"weapon": "res://assets/necromancer/staff.png",
		"weapon_pivot": Vector2(-2.5, -22.0),
	},
	"cultist": {
		"legs": "res://assets/cultist/legs.png",
		"clothes": "res://assets/cultist/clothes.png",
		"clothes_shade": 0.45,
		"body": "res://assets/cultist/body.png",
		"hood": "res://assets/cultist/hood.png",
	},
	"demon": {
		"legs": "res://assets/demon/legs.png",
		"clothes": "res://assets/demon/clothes.png",
		"body": "res://assets/demon/body.png",
		"weapon": "res://assets/demon/blade.png",
		"weapon_pivot": Vector2(-2.5, -20.0),
		"weapon_pos": Vector2(24.0, -36.0),
	},
	"skeleton": {
		"legs": "res://assets/skeleton/legs.png",
		"clothes": "res://assets/skeleton/clothes.png",
		"body": "res://assets/skeleton/body.png",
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
var _circle: RitualCircle     # cultist: the summoning circle it chants in
var _chanting := false
var focus_target: Unit        # an enemy the player told this unit to attack
var marked := false           # shown with a target ring: the player's units are focusing on it
var _corpse: Corpse           # necromancer: the corpse it is heading for
var _heading := NAN          # hit-and-run units: the direction they are galloping in (radians)

var selected := false
var slot := Vector2.ZERO     # place in the army's original formation (used to re-form it)
var has_order := false       # walking to a player-given destination
var _order_pos := Vector2.ZERO
var _order_timeout := 0.0    # gives up if blocked, so units never get stuck forever

var _buffed := false         # standing inside a flag bearer's aura
var _burn_time := 0.0        # seconds left on fire
var _burn_tick := 0.0
var _burn_drawn := false
var _fx: UnitFx               # flames / chant glow: borrowed from a shared pool only while needed
var _visuals: Sprite2D        # the whole soldier, baked into one sprite
var _sprite_height := 48.0   # on-screen height of the sprite, for the health bar

const ACCEL := 220.0
const WINDUP_TIME := 0.3
# Flag bearer aura: what allies standing near one gain.
const BUFF_DAMAGE := 1.25
const BUFF_ATTACK_SPEED := 1.25
const BUFF_MOVE := 1.1
const BURN_TICK := 1.0
const FIRE_SPREAD_RANGE := 50.0     # how close a comrade must stand to catch fire
const FIRE_SPREAD_CHANCE := 0.10    # per burning neighbour, per second
const FIRE_SPREAD_DURATION := 3.0   # shorter than a direct fireball hit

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
	if TYPES[p_type].has("aura_radius") and army:
		army.bearers.append(self)
	_build_sprites()
	queue_redraw()

func _build_sprites() -> void:
	# One sprite per soldier: the layers are baked together (per type and side) and shared.
	var baked := UnitSprites.get_baked(unit_type, faction)
	_visuals = Sprite2D.new()
	_visuals.texture = baked["texture"]
	_visuals.centered = false
	_visuals.offset = -(baked["origin"] as Vector2)   # the feet sit at the node's origin
	_visuals.scale = Vector2.ONE * SPRITE_SCALE
	_visuals.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # keep pixel art crisp
	_sprite_height = baked["height"] * SPRITE_SCALE
	add_child(_visuals)
	_update_visuals()

func _update_visuals() -> void:
	# Little hop while walking.
	var bob := 0.0
	if _velocity.length() > 8.0:
		bob = -absf(sin(_time * 11.0 + _phase)) * 2.5
	if TYPES[unit_type].get("ranged", false):
		# Archers recoil a little as they loose an arrow.
		_visuals.position = -_swing_dir * _lunge * 3.0 + Vector2(0, bob)
		_visuals.rotation = 0.0
	else:
		# Lunge toward the target and point the spear at it.
		_visuals.position = _swing_dir * _lunge * 7.0 + Vector2(0, bob)
		_visuals.rotation = clampf(_swing_dir.x, -1.0, 1.0) * _lunge * 0.18   # lean into the blow
	# Brief white flash when hit.
	_visuals.modulate = Color(1.8, 1.8, 1.8) if _hurt_flash > 0.0 else Color.WHITE

func _update_buff() -> void:
	var was := _buffed
	_buffed = false
	if army != null:
		for b in army.bearers:
			if b != self and b.alive and b.global_position.distance_to(global_position) <= TYPES[b.unit_type]["aura_radius"]:
				_buffed = true
				break
	if _buffed != was:
		queue_redraw()

func ignite(duration: float) -> void:
	if not alive:
		return
	if _burn_time <= 0.0:
		_burn_tick = BURN_TICK
	_burn_time = maxf(_burn_time, duration)
	_burn_drawn = true

func _update_burn(delta: float) -> void:
	if _burn_time > 0.0:
		_burn_time -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = BURN_TICK
			take_damage(TYPES[unit_type].get("burn_multiplier", 1))
			if not alive:
				return
			_spread_fire()
	elif _burn_drawn:
		_burn_drawn = false   # the fire just went out

# Each tick, flames may jump to comrades standing close by.
func _spread_fire() -> void:
	for u in army.units:
		if u != self and u.alive and u._burn_time <= 0.0 \
				and u.global_position.distance_to(global_position) <= FIRE_SPREAD_RANGE \
				and randf() < FIRE_SPREAD_CHANCE:
			u.ignite(FIRE_SPREAD_DURATION)

func heal(amount: int) -> void:
	if not alive:
		return
	health = mini(max_health, health + amount)
	queue_redraw()

func _speed_factor() -> float:
	return _speed_mul * (BUFF_MOVE if _buffed else 1.0)

func set_marked(value: bool) -> void:
	marked = value
	queue_redraw()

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
	focus_target = null   # a move order cancels the focus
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
	var speed: float = stats["speed"] * _speed_factor() * minf(1.0, dist / 30.0 + 0.2)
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
	_update_buff()
	if _burn_time > 0.0 or _burn_drawn:
		_update_burn(delta)
		if not alive:
			return
	_sync_fx()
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

	if stats.has("heals"):
		_heal_ai(delta, stats)
		return
	if stats.has("raises"):
		_necro_ai(delta, stats)
		return
	if stats.has("ritual"):
		_ritual_ai(delta, stats)
		return

	# Stick with a target for a while rather than flipping every frame.
	if focus_target != null and (not is_instance_valid(focus_target) or not focus_target.alive):
		focus_target = null
	_retarget_in -= delta
	if focus_target != null:
		_target = focus_target
	elif _target == null or not is_instance_valid(_target) or not _target.alive or _retarget_in <= 0.0:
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
		var gallop: Vector2 = Vector2.from_angle(_heading) * stats["speed"] * _speed_factor()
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
		if _cooldown <= 0.0 and stats["attack"] > 0:
			_windup = WINDUP_TIME * randf_range(0.8, 1.3)
			_swing_dir = dir
	else:
		# Advance with a slight weaving so the line isn't a rigid march.
		var weave := dir.rotated(sin(_time * 2.3 + _phase) * 0.18)
		var desired: Vector2 = weave * stats["speed"] * _speed_factor()
		_velocity = _velocity.move_toward(desired, accel * delta)

	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

func _strike(stats: Dictionary) -> void:
	_lunge = 1.0
	_cooldown = stats["attack_cooldown"] * _cooldown_mul * randf_range(0.85, 1.3) / (BUFF_ATTACK_SPEED if _buffed else 1.0)
	var base_damage := roundi(stats["attack"] * (BUFF_DAMAGE if _buffed else 1.0))
	if stats.get("ranged", false):
		if _target != null and is_instance_valid(_target) and _target.alive:
			var start := global_position + Vector2(0, -28)
			if stats.get("projectile", "arrow") == "boulder":
				# Lobbed stone: lands on the predicted spot and bursts.
				# It's aimed at where the target is NOW (no leading), and it scatters, so
				# moving or spread-out targets are often missed. The stone never homes.
				var aim_point: Vector2 = _target.global_position
				var scatter: float = 25.0 + global_position.distance_to(aim_point) * stats.get("inaccuracy", 0.18)
				aim_point += Vector2.from_angle(randf() * TAU) * scatter * sqrt(randf())
				var from_catapult := aim_point - global_position
				var max_range: float = stats.get("max_range", INF)
				if from_catapult.length() > max_range:
					aim_point = global_position + from_catapult.normalized() * max_range
				_swing_dir = (aim_point - start).normalized()
				var boulder := Boulder.new()
				boulder.destination = aim_point
				boulder.damage = base_damage
				boulder.splash = stats["splash"]
				boulder.enemy = army.enemy
				army.get_parent().add_child(boulder)
				boulder.global_position = global_position + Vector2(0, -6)
				boulder.setup_flight()
			else:
				# Lead the target: aim where it will be, given how it is moving now.
				var speed: float = stats.get("projectile_speed", Arrow.SPEED)
				var aim := Arrow.predict(start, _target.body_center(), _target._velocity, speed)
				var heading := (aim - start).normalized()
				_swing_dir = heading
				var arrow := Arrow.new()
				arrow.velocity = heading * speed
				arrow.rotation = heading.angle()
				arrow.damage = base_damage
				arrow.fire = stats.get("projectile", "arrow") == "fireball"
				arrow.ignite = stats.get("ignite", 0.0)
				arrow.enemy = army.enemy
				army.get_parent().add_child(arrow)
				arrow.global_position = start
		return
	if _target != null and is_instance_valid(_target) and _target.alive \
			and global_position.distance_to(_target.global_position) <= stats["reach"] * 1.25:
		# Some weapons are especially good against certain unit types (pikes vs cavalry).
		var multiplier: float = stats.get("bonus_vs", {}).get(_target.unit_type, 1.0)
		var hit_pos := _target.global_position
		var victim := _target
		victim.take_damage(roundi(base_damage * multiplier), (hit_pos - global_position).normalized())
		# Big weapons splash part of the damage onto enemies standing next to the victim.
		if stats.has("splash_fraction"):
			var splash_damage := maxi(1, roundi(base_damage * multiplier * stats["splash_fraction"]))
			var neighbours: Array[Unit] = []
			for other in army.enemy.units:
				if other != victim and other.alive and other.global_position.distance_to(hit_pos) <= stats["splash_radius"]:
					neighbours.append(other)
			neighbours.sort_custom(func(x: Unit, y: Unit) -> bool:
				return x.global_position.distance_squared_to(hit_pos) < y.global_position.distance_squared_to(hit_pos))
			for other in neighbours.slice(0, stats["splash_max_targets"]):   # only the closest few
				other.take_damage(splash_damage, (other.global_position - global_position).normalized())
			var sweep := BurstEffect.new()
			sweep.radius = stats["splash_radius"]
			sweep.tint = Color(1.0, 0.4, 0.2)
			army.get_parent().add_child(sweep)
			sweep.global_position = hit_pos

# Push away from anyone (friend or foe) that is too close.
func _separation() -> Vector2:
	var min_dist: float = TYPES[unit_type]["radius"] * 2.0
	var push := Vector2.ZERO
	for other: Unit in UnitGrid.near(army, global_position, min_dist):   # only the neighbours
		if other == self or not other.alive:
			continue
		var d: Vector2 = global_position - other.global_position
		var l: float = d.length()
		if l > 0.001 and l < min_dist:
			push += d / l * (min_dist - l) / min_dist
	return push

# The body stays on the battlefield (a necromancer can raise it).
func _leave_corpse() -> void:
	var corpse := Corpse.new()
	corpse.faction = faction
	army.get_parent().add_child(corpse)
	corpse.global_position = global_position
	corpse.rotation = PI / 2.0 if randf() < 0.5 else -PI / 2.0   # lying on its side
	_visuals.modulate = Color.WHITE
	_visuals.position = Vector2.ZERO
	_visuals.rotation = 0.0
	_visuals.reparent(corpse, false)   # keep the local transform, so it rotates with the corpse
	corpse.settle()
	queue_free()

# Priest: walk to the most wounded ally and heal them.
func _heal_ai(delta: float, stats: Dictionary) -> void:
	_retarget_in -= delta
	if _target == null or not is_instance_valid(_target) or not _target.alive \
			or _target.health >= _target.max_health or _retarget_in <= 0.0:
		_target = army.most_wounded(self, 900.0)
		_retarget_in = 0.5
	var desired := Vector2.ZERO
	if _target != null:
		var to := _target.global_position - global_position
		var dist := to.length()
		if dist <= stats["reach"]:
			if _cooldown <= 0.0:
				_cooldown = stats["attack_cooldown"] * _cooldown_mul
				_swing_dir = to.normalized()
				_lunge = 1.0
				_target.heal(stats["heals"])
				var beam := HealEffect.new()
				army.get_parent().add_child(beam)
				beam.global_position = Vector2.ZERO
				beam.start = global_position + Vector2(0, -30)
				beam.end = _target.body_center()
		else:
			desired = to / dist * stats["speed"] * _speed_factor()
	else:
		desired = _stay_with_army(stats)
	_velocity = _velocity.move_toward(desired, stats.get("accel", ACCEL) * delta)
	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

# Necromancer: walk to the nearest corpse and raise it as a skeleton.
func _necro_ai(delta: float, stats: Dictionary) -> void:
	_retarget_in -= delta
	if _retarget_in <= 0.0 or _corpse == null or not is_instance_valid(_corpse) or _corpse.raised:
		_corpse = Corpse.nearest(get_tree(), global_position, stats["raise_search"])
		_retarget_in = 0.5
	var desired := Vector2.ZERO
	if _corpse != null:
		var to := _corpse.global_position - global_position
		var dist := to.length()
		if dist <= stats["reach"]:
			if _cooldown <= 0.0:
				_cooldown = stats["attack_cooldown"] * _cooldown_mul
				_lunge = 1.0
				_swing_dir = to.normalized()
				_raise(_corpse, stats)
				_corpse = null
		else:
			desired = to / dist * stats["speed"] * _speed_factor()
	else:
		desired = _stay_with_army(stats)
	_velocity = _velocity.move_toward(desired, stats.get("accel", ACCEL) * delta)
	_velocity += _separation() * 240.0 * delta
	position += _velocity * delta

func _raise(corpse: Corpse, stats: Dictionary) -> void:
	var skeleton := Unit.new()
	skeleton.army = army
	army.add_child(skeleton)
	skeleton.global_position = corpse.global_position
	skeleton.setup(faction, stats["raises"])
	army.units.append(skeleton)
	var puff := BurstEffect.new()
	puff.radius = 36.0
	puff.tint = Color(0.6, 0.35, 0.9)
	army.get_parent().add_child(puff)
	puff.global_position = corpse.global_position
	corpse.consume()

# Cultist: walk to a summoning circle and chant there.
func _ritual_ai(delta: float, stats: Dictionary) -> void:
	if _circle == null or not is_instance_valid(_circle) or not _circle.members.has(self):
		_circle = army.circle_for(self)
	var to := _circle.slot_position(self) - global_position
	var desired := Vector2.ZERO
	if to.length() > 6.0:
		desired = to.normalized() * stats["speed"] * _speed_factor()
	_velocity = _velocity.move_toward(desired, stats.get("accel", ACCEL) * delta)
	_velocity += _separation() * 120.0 * delta
	position += _velocity * delta

func set_chanting(value: bool) -> void:
	_chanting = value   # the effect node is borrowed in _sync_fx

# Consumed by a finished ritual: no corpse is left.
func sacrifice() -> void:
	if not alive:
		return
	alive = false
	selected = false
	_release_fx()
	army.on_unit_died(self)
	queue_free()

# Support units with nothing to do drift towards the nearest friendly soldier.
func _stay_with_army(stats: Dictionary) -> Vector2:
	var friend := army.nearest_ally(self)
	if friend == null:
		return Vector2.ZERO
	var to := friend.global_position - global_position
	if to.length() > 110.0:
		return to.normalized() * stats["speed"] * _speed_factor()
	return Vector2.ZERO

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
	if not TYPES[unit_type].get("no_knockback", false):
		_velocity += from_dir * 70.0  # small knockback
	if health <= 0 and TYPES[unit_type].has("dismounts_into"):
		_dismount()
	elif health <= 0:
		alive = false
		selected = false
		_release_fx()
		army.on_unit_died(self)
		if TYPES[unit_type].get("no_corpse", false):
			queue_free()
		else:
			_leave_corpse()
	else:
		queue_redraw()

# Only the ground shadow and health bar are drawn here; the soldier is sprites.
func _draw() -> void:
	var r: float = TYPES[unit_type]["radius"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.25))
	if selected:
		draw_arc(Vector2.ZERO, r + 5.0, 0.0, TAU, 32, Color("8dff8d"), 3.0)
	if marked:
		draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 32, Color(1.0, 0.25, 0.2), 3.0)
	if _buffed:
		draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.3, 0.85), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if TYPES[unit_type].has("aura_radius"):
		# The banner's reach: a faint gold circle on the ground.
		draw_arc(Vector2.ZERO, TYPES[unit_type]["aura_radius"], 0.0, TAU, 64, Color(1.0, 0.85, 0.3, 0.28), 2.0)
	if health < max_health:
		var w := r * 2.0
		var top := -_sprite_height - 8.0
		draw_rect(Rect2(-r, top, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-r, top, w * float(health) / max_health, 4), Color("5fd35f"))

# Flames over a burning unit.
# The effect node is only held while the soldier is burning or chanting.
func _sync_fx() -> void:
	var needed := _chanting or _burn_time > 0.0
	if needed and _fx == null:
		_fx = UnitFx.acquire(self)
	elif not needed and _fx != null:
		_release_fx()
	if _fx != null:
		_fx.queue_redraw()

func _release_fx() -> void:
	if _fx != null:
		UnitFx.release(_fx)
		_fx = null

# Draws this soldier's flames / chant glow onto `canvas` (a pooled UnitFx node).
func draw_effects(canvas: CanvasItem) -> void:
	if _chanting:
		# Pulsing red glow while chanting.
		var pulse := 0.5 + 0.5 * sin(_time * 5.0 + _phase)
		canvas.draw_arc(Vector2(0, -20), 14.0 + 4.0 * pulse, 0.0, TAU, 20, Color(1.0, 0.2, 0.25, 0.35 + 0.3 * pulse), 2.0)
		canvas.draw_circle(Vector2(0, -56), 2.0 + pulse * 1.5, Color(1.0, 0.3, 0.3, 0.8))
	if _burn_time <= 0.0:
		return
	for i in 5:
		var phase := _time * 9.0 + i * 1.7
		var x := (i - 2) * 7.0 + sin(phase) * 2.0
		var base_y := -14.0 - (i % 2) * 14.0
		var h := 16.0 + 6.0 * sin(phase * 1.3)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, base_y), Vector2(x, base_y - h), Vector2(x + 6, base_y)]), Color(1.0, 0.42, 0.08, 0.85))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, base_y), Vector2(x, base_y - h * 0.6), Vector2(x + 3, base_y)]), Color(1.0, 0.85, 0.3, 0.9))
