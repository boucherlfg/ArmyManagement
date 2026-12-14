class_name UnitSprites
## Bakes a soldier's layers (legs, weapon, clothes, body, overlays) into ONE texture,
## once per unit type and faction. Every soldier of that type and side then shares it,
## so a unit is a single sprite and identical units can be drawn in one batch.

static var _cache := {}   # "type|faction" -> {texture, origin, height}

# Returns {"texture": Texture2D, "origin": Vector2 (the feet, in texture pixels), "height": float}
static func get_baked(type_id: String, faction: int) -> Dictionary:
	var key := "%s|%d" % [type_id, faction]
	if _cache.has(key) and is_instance_valid(_cache[key]["texture"]):
		return _cache[key]
	var baked := _bake(type_id, faction)
	_cache[key] = baked
	return baked

static func _bake(type_id: String, faction: int) -> Dictionary:
	var paths: Dictionary = Unit.SPRITES[type_id]
	var team: Color = Unit.FACTION_COLORS[faction]
	var shade: float = paths.get("clothes_shade", 0.0)
	var scale := Unit.SPRITE_SCALE

	var legs := _load(paths["legs"])
	var w := legs.get_width()
	var h := legs.get_height()

	# Layers back to front, each with its top-left corner relative to the legs image.
	var layers: Array = [[legs, Vector2i.ZERO]]
	if paths.has("weapon"):
		# Held in the right hand, so it goes behind the body. The weapon's grip
		# (weapon_pivot) sits at weapon_pos, measured in on-screen units from the feet.
		var weapon := _load(paths["weapon"])
		var pos: Vector2 = paths.get("weapon_pos", Vector2(13.0, -29.0))
		var pivot: Vector2 = paths["weapon_pivot"]
		var top_left := Vector2(pos.x / scale + pivot.x + w / 2.0, pos.y / scale + pivot.y + h)
		layers.append([weapon, Vector2i(roundi(top_left.x), roundi(top_left.y))])
	layers.append([_tinted(_load(paths["clothes"]), team.darkened(shade)), Vector2i.ZERO])
	layers.append([_load(paths["body"]), Vector2i.ZERO])
	for overlay in ["hood", "shield", "hat", "flag"]:
		if paths.has(overlay):
			layers.append([_tinted(_load(paths[overlay]), team.darkened(0.1 + shade)), Vector2i.ZERO])

	# The canvas has to cover every layer (a pike pokes out above the head).
	var lo := Vector2i.ZERO
	var hi := Vector2i(w, h)
	for entry: Array in layers:
		var img: Image = entry[0]
		var tl: Vector2i = entry[1]
		lo = Vector2i(mini(lo.x, tl.x), mini(lo.y, tl.y))
		hi = Vector2i(maxi(hi.x, tl.x + img.get_width()), maxi(hi.y, tl.y + img.get_height()))
	var canvas := Image.create(hi.x - lo.x, hi.y - lo.y, false, Image.FORMAT_RGBA8)
	for entry: Array in layers:
		var img: Image = entry[0]
		canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (entry[1] as Vector2i) - lo)
	return {
		"texture": ImageTexture.create_from_image(canvas),
		"origin": Vector2(w / 2.0 - lo.x, h - lo.y),   # where the feet are in the image
		"height": float(h),
	}

static func _load(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img

# Multiplies every pixel by `tint`, like a sprite's modulate.
static func _tinted(src: Image, tint: Color) -> Image:
	var img := src.duplicate() as Image
	for x in img.get_width():
		for y in img.get_height():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				img.set_pixel(x, y, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a))
	return img
