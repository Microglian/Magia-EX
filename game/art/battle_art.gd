class_name BattleArt
extends RefCounted
## One battle picture, measured so that any file size and margin works.

var texture: Texture2D
## World units for each pixel, for a unit one world unit tall.
var pixel_size: float
## Moves the picture so that the feet are at the sprite's origin.
var offset: Vector2
var is_placeholder: bool = false
## The part of the picture that is not empty.
var visible_part: Rect2i


## Measures the visible part of `image`. With `base`, a pose drawn on the same canvas
## keeps the size and position of the base picture.
static func from_image(image: Image, base: BattleArt = null) -> BattleArt:
	var art := BattleArt.new()
	var canvas: Vector2i = image.get_size()
	var visible: Rect2i = visible_rect(image)
	if visible.size == Vector2i.ZERO:
		visible = Rect2i(Vector2i.ZERO, canvas)
	art.visible_part = visible
	if base and Vector2i(base.texture.get_size()) == canvas:
		art.pixel_size = base.pixel_size
		art.offset = base.offset
	else:
		art.pixel_size = 1.0 / visible.size.y
		art.offset = Vector2(
			canvas.x / 2.0 - (visible.position.x + visible.size.x / 2.0),
			visible.end.y - canvas.y / 2.0
		)
	image.generate_mipmaps()
	art.texture = ImageTexture.create_from_image(image)
	return art


## The part of a picture that people can see. Background removers often leave specks
## that are almost invisible, which must not change a character's size or position.
static func visible_rect(image: Image) -> Rect2i:
	var copy: Image = image.duplicate() as Image
	copy.clear_mipmaps()
	# With only 16 levels of transparency, anything under about 7% becomes fully clear.
	copy.convert(Image.FORMAT_RGBA4444)
	return copy.get_used_rect()


## Roughly where the face is, for small round pictures.
func face() -> Rect2:
	var part := Rect2(visible_part)
	var side: float = minf(part.size.x, part.size.y * 0.45)
	return Rect2(part.position + Vector2((part.size.x - side) / 2.0, part.size.y * 0.02), Vector2(side, side))
