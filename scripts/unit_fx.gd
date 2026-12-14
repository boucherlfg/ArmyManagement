class_name UnitFx
extends Node2D
## Flames and the chanting glow, drawn on top of a soldier. Only soldiers that are
## burning or chanting need one, so the nodes come from a shared pool and are handed
## back when the effect ends, instead of every soldier owning its own.

static var _pool: Array[UnitFx] = []

var unit: Unit

func _init() -> void:
	z_index = 2

static func acquire(for_unit: Unit) -> UnitFx:
	var fx: UnitFx = null
	while not _pool.is_empty() and fx == null:
		var candidate: UnitFx = _pool.pop_back()
		if is_instance_valid(candidate):   # pooled nodes can outlive a scene reload
			fx = candidate
	if fx == null:
		fx = UnitFx.new()
	fx.unit = for_unit
	for_unit.add_child(fx)
	return fx

static func release(fx: UnitFx) -> void:
	if not is_instance_valid(fx):
		return
	fx.unit = null
	if fx.get_parent() != null:
		fx.get_parent().remove_child(fx)
	_pool.append(fx)

func _draw() -> void:
	if unit != null:
		unit.draw_effects(self)
