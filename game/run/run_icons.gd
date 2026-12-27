class_name RunIcons
extends RefCounted
## Pictures for the kinds of places on the route, drawn from shapes.

const SHAPES: Dictionary[RunMap.Place, String] = {
	RunMap.Place.BATTLE: '<path d="M12 12 L36 40 M52 12 L28 40 M10 44 L22 54 M54 44 L42 54 M16 50 L10 56 M48 50 L54 56"/>',
	RunMap.Place.ELITE: '<path d="M14 26 L8 8 L22 16 L42 16 L56 8 L50 26 C54 44 44 56 32 56 C20 56 10 44 14 26 Z" fill="#2b2145"/><path d="M22 30 L28 34 M42 30 L36 34" stroke="#ff8a8a"/>',
	RunMap.Place.RESCUE: '<circle cx="32" cy="18" r="8"/><path d="M18 54 C18 34 46 34 46 54 M6 30 C10 6 54 6 58 30"/>',
	RunMap.Place.BOSS: '<path d="M8 50 L8 18 L22 32 L32 10 L42 32 L56 18 L56 50 Z" fill="#2b2145"/><path d="M18 44 L46 44" stroke="#ffcf4a"/>',
	RunMap.Place.EVENT: '<path d="M8 12 L56 12 L56 42 L34 42 L22 54 L22 42 L8 42 Z"/><path d="M20 24 L44 24 M20 32 L36 32"/>',
	RunMap.Place.CAMP: '<path d="M6 52 L32 12 L58 52 Z M32 30 L22 52 M32 30 L42 52 M26 6 L38 18"/>',
	RunMap.Place.SHOP: '<path d="M10 24 L14 54 L50 54 L54 24 Z M22 24 C22 6 42 6 42 24"/>',
	RunMap.Place.JOIN: '<path d="M10 34 C10 12 54 12 54 34 L58 40 L6 40 Z" fill="#2b2145"/><path d="M18 48 C22 58 42 58 46 48"/>',
}
const UNKNOWN: String = '<path d="M20 22 C20 6 46 6 44 24 C43 34 32 32 32 42"/><circle cx="32" cy="54" r="2"/>'

static var _cache: Dictionary[String, Texture2D] = {}


static func place(kind: RunMap.Place) -> Texture2D:
	return _draw(SHAPES[kind])


static func unknown() -> Texture2D:
	return _draw(UNKNOWN)


static func _draw(shape: String) -> Texture2D:
	if not _cache.has(shape):
		var image := Image.new()
		image.load_svg_from_string(
			'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
			+ '<g fill="none" stroke="#2b2145" stroke-width="5" stroke-linecap="round" stroke-linejoin="round">'
			+ shape + "</g></svg>", 1.5
		)
		_cache[shape] = ImageTexture.create_from_image(image)
	return _cache[shape]
