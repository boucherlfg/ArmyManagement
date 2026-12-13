class_name Ground
extends Node2D
## An endless grassy floor: one small procedurally painted tile, repeated across
## the whole field so the ground visibly slides when the camera moves.

const TILE := 256
const EXTENT := 30000.0   # how far the floor reaches in every direction

var base_color := Color("7fae5a")
var _texture: ImageTexture

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_texture = ImageTexture.create_from_image(_paint_tile())
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(_texture, Rect2(-EXTENT, -EXTENT, EXTENT * 2.0, EXTENT * 2.0), true)

# Paints one seamless tile: soft light/dark patches, speckles and grass tufts.
# Everything wraps around the edges so repeats line up.
func _paint_tile() -> Image:
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	img.fill(base_color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20241213   # same floor every run

	# Big soft patches of slightly different green.
	for i in 12:
		var centre := Vector2i(rng.randi_range(0, TILE - 1), rng.randi_range(0, TILE - 1))
		var radius := rng.randi_range(16, 34)
		var tint := base_color.lightened(0.07) if rng.randf() < 0.5 else base_color.darkened(0.07)
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if dx * dx + dy * dy <= radius * radius:
					_put(img, centre.x + dx, centre.y + dy, tint)

	# Speckles.
	for i in 500:
		var shade := base_color.darkened(0.12) if rng.randf() < 0.5 else base_color.lightened(0.12)
		_put(img, rng.randi_range(0, TILE - 1), rng.randi_range(0, TILE - 1), shade)

	# Grass tufts: a few little blades fanning up.
	var blades := [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, -3), Vector2i(1, -3), Vector2i(-2, -2), Vector2i(2, -2)]
	for i in 90:
		var pos := Vector2i(rng.randi_range(0, TILE - 1), rng.randi_range(0, TILE - 1))
		var shade := base_color.darkened(0.25) if rng.randf() < 0.6 else base_color.lightened(0.2)
		for b: Vector2i in blades:
			_put(img, pos.x + b.x, pos.y + b.y, shade)
	return img

func _put(img: Image, x: int, y: int, color: Color) -> void:
	img.set_pixel(posmod(x, TILE), posmod(y, TILE), color)
