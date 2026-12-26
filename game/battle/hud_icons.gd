class_name HudIcons
extends RefCounted
## Small button pictures, drawn from shapes.

const SHAPES: Dictionary[String, String] = {
	"left": '<path d="M24 10 A12 12 0 1 1 9 20" fill="none"/><path d="M3 20 L16 20 L9 9 Z" fill="#2b2145"/>',
	"right": '<path d="M16 10 A12 12 0 1 0 31 20" fill="none"/><path d="M37 20 L24 20 L31 9 Z" fill="#2b2145"/>',
	"tilt": '<path d="M6 28 L20 34 L34 28 L20 22 Z" fill="none"/><path d="M20 4 L20 16 M14 11 L20 17 L26 11" fill="none"/>',
	"leave": '<path d="M10 10 L30 30 M30 10 L10 30" fill="none"/>',
}

static var _cache: Dictionary[String, Texture2D] = {}


static func get_icon(id: String) -> Texture2D:
	if not _cache.has(id):
		var image := Image.new()
		image.load_svg_from_string(
			'<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40">'
			+ '<g stroke="#2b2145" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">'
			+ SHAPES[id] + "</g></svg>"
		)
		_cache[id] = ImageTexture.create_from_image(image)
	return _cache[id]
