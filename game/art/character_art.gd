class_name CharacterArt
extends RefCounted
## The only place that knows where character and enemy pictures are.
##
## docs/ART_GUIDE.md explains the folders and file names to the user. A missing pose
## uses the normal picture, a missing back uses the front, and a missing front uses a
## simple placeholder.

const CHARACTERS: String = "res://assets/characters/"
const ENEMIES: String = "res://assets/enemies/"
## Larger pictures are made smaller in memory, to suit phones.
const MAX_SIDE: int = 1024

static var _cache: Dictionary[String, BattleArt] = {}
static var _icons: Dictionary[String, Texture2D] = {}
static var _sizes: PictureSizes


static func folder(unit: UnitData) -> String:
	if unit.family == UnitData.Family.MAGICAL_GIRL:
		return CHARACTERS + "%s/%s/" % [unit.character_id, unit.form_id]
	return ENEMIES + "%s/" % unit.id


## `pose` is "" for the normal picture, or a name such as "attack" or "hit".
static func battle(unit: UnitData, is_back: bool, pose: String = "") -> BattleArt:
	var view: String = "battle_back" if is_back else "battle_front"
	var file: String = folder(unit) + view + ("_" + pose if pose != "" else "") + ".png"
	if _cache.has(file):
		return _cache[file]
	var art: BattleArt
	var image: Image = load_image(file)
	if pose != "":
		var base: BattleArt = battle(unit, is_back)
		art = BattleArt.from_image(image, base) if image else base
	elif image:
		art = BattleArt.from_image(image)
		_fit(art, unit, view, is_back)
	elif is_back and ResourceLoader.exists(folder(unit) + "battle_front.png"):
		art = battle(unit, false)
	else:
		art = BattleArt.from_image(PlaceholderArt.draw(unit, is_back))
		art.is_placeholder = true
	_cache[file] = art
	return art


static func _fit(art: BattleArt, unit: UnitData, view: String, is_back: bool) -> void:
	if unit.family != UnitData.Family.MAGICAL_GIRL:
		return
	if _sizes == null:
		_sizes = load(PictureSizes.FILE)
	var key: String = "%s/%s/%s" % [unit.character_id, unit.form_id, view]
	var file_size := Vector2i((load(folder(unit) + view + ".png") as Texture2D).get_size())
	# Large pictures were made smaller, so the visible part is turned back into file pixels.
	var scale: Vector2 = Vector2(file_size) / art.texture.get_size()
	var part := Rect2i(Rect2(Vector2(art.visible_part.position) * scale, Vector2(art.visible_part.size) * scale))
	var girl: Vector2 = _sizes.proportions(key, file_size, part)
	if girl.x > 0.0 and girl.y == 0.0 and is_back:
		var front: BattleArt = battle(unit, false)
		girl.y = girl.x / front.heads if front.heads > 0.0 else 0.0
	if girl.x > 0.0 and girl.y > 0.0:
		art.fit_to_girl(girl.x, girl.y)


## Her face, from icon.png, or cut from the battle picture if there is no icon.
static func icon(unit: UnitData) -> Texture2D:
	var file: String = folder(unit) + "icon.png"
	if _icons.has(file):
		return _icons[file]
	var image: Image = load_image(file)
	if image == null:
		var art: BattleArt = battle(unit, false)
		image = art.texture.get_image().get_region(Rect2i(art.face()))
		image.clear_mipmaps()
	image.generate_mipmaps()
	_icons[file] = ImageTexture.create_from_image(image)
	return _icons[file]


static func clear_cache() -> void:
	_cache.clear()
	_icons.clear()


## The picture's pixels, or null if there is no such file.
static func load_image(file: String) -> Image:
	if not ResourceLoader.exists(file):
		return null
	var texture: Texture2D = load(file)
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var longest: int = maxi(image.get_width(), image.get_height())
	if longest > MAX_SIDE:
		var scale: float = float(MAX_SIDE) / longest
		image.resize(
			maxi(1, roundi(image.get_width() * scale)),
			maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS
		)
	return image
