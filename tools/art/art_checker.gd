extends RefCounted
## Checks character and enemy pictures against docs/ART_GUIDE.md.
##
## Errors are pictures the game would not find or would show wrongly.
## Warnings are pictures that work but could look bad or run slowly.

const MAX_SIDE: int = 4096
const MIN_BATTLE_HEIGHT: int = 512
## Head heights in a girl's body. Outside this range, she looks nearer or further away
## than the other girls.
const MIN_HEADS: float = 4.7
const MAX_HEADS: float = 6.8
const IGNORED_FILES: Array[String] = [".gitkeep", "README.md"]
const PNG_SIGNATURE: Array[int] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

var errors: Array[String] = []
var warnings: Array[String] = []
var picture_count: int = 0
var sizes: PictureSizes = load(PictureSizes.FILE)

var _character_name: RegEx = RegEx.create_from_string("^[a-z0-9]+(_[a-z0-9]+)*$")
var _form_name: RegEx = RegEx.create_from_string("^(civilian|form_[1-9][0-9]*)$")
var _battle_name: RegEx = RegEx.create_from_string("^battle_(front|back)(_[a-z0-9]+)*\\.png$")
var _portrait_name: RegEx = RegEx.create_from_string("^portrait(_[a-z0-9]+)*\\.png$")
var _other_name: RegEx = RegEx.create_from_string("^(gacha|icon|cutin)\\.png$")


## Checks a folder laid out as <character>/<form>/<picture>.
func check_characters(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		errors.append("%s: this folder does not exist" % root)
		return
	_reject_loose_files(root)
	for character: String in DirAccess.get_directories_at(root):
		var character_path: String = root.path_join(character)
		_check_id(character_path)
		_reject_loose_files(character_path)
		for form: String in DirAccess.get_directories_at(character_path):
			_check_form(character_path.path_join(form))


## Checks a folder laid out as <enemy>/<picture>. Enemies have no forms.
func check_enemies(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	_reject_loose_files(root)
	for enemy: String in DirAccess.get_directories_at(root):
		_check_id(root.path_join(enemy))
		_check_pictures(root.path_join(enemy))


func _check_id(path: String) -> void:
	if _character_name.search(path.get_file()) == null:
		errors.append("%s: use only lowercase letters, numbers and _ in the folder name" % path)


func _check_form(path: String) -> void:
	if _form_name.search(path.get_file()) == null:
		errors.append("%s: name the folder civilian, form_1, form_2 and so on" % path)
	_check_pictures(path)
	_check_proportions(path)


func _check_proportions(path: String) -> void:
	for view: String in ["battle_front", "battle_back"]:
		var file: String = path.path_join(view + ".png")
		var image: Image = Image.new()
		if not FileAccess.file_exists(file) or image.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) != OK:
			continue
		var key: String = "%s/%s/%s" % [path.get_base_dir().get_file(), path.get_file(), view]
		var girl: Vector2 = sizes.proportions(key, image.get_size(), BattleArt.visible_rect(image))
		if girl.x <= 0.0 or (view == "battle_front" and girl.y <= 0.0):
			warnings.append("%s: her head is not measured in %s, so she may be drawn too large or too small" % [file, PictureSizes.FILE])
		elif girl.y > 0.0 and (girl.x / girl.y < MIN_HEADS or girl.x / girl.y > MAX_HEADS):
			warnings.append("%s: she is %.1f heads tall. Keep girls between %.1f and %.1f, or she looks nearer or further away than the others" % [file, girl.x / girl.y, MIN_HEADS, MAX_HEADS])


func _check_pictures(path: String) -> void:
	for folder: String in DirAccess.get_directories_at(path):
		errors.append("%s: put pictures directly in %s" % [path.path_join(folder), path])
	var sizes: Dictionary[String, Vector2i] = {}
	for file: String in _files(path):
		var size: Vector2i = _check_picture(path.path_join(file))
		if size != Vector2i.ZERO:
			sizes[file] = size
	_compare_poses(path, sizes)


## Returns the picture's size, or zero if it cannot be used.
func _check_picture(path: String) -> Vector2i:
	var file: String = path.get_file()
	var is_battle: bool = _battle_name.search(file) != null
	var is_portrait: bool = _portrait_name.search(file) != null
	if not is_battle and not is_portrait and _other_name.search(file) == null:
		errors.append("%s: the game does not use this file name" % path)
		return Vector2i.ZERO
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.slice(0, 8) != PackedByteArray(PNG_SIGNATURE):
		errors.append("%s: this is not really a PNG. Export it as PNG instead of renaming it" % path)
		return Vector2i.ZERO
	var image: Image = Image.new()
	if image.load_png_from_buffer(bytes) != OK or image.is_empty():
		errors.append("%s: the picture is damaged" % path)
		return Vector2i.ZERO
	picture_count += 1
	var size: Vector2i = image.get_size()
	if is_battle or is_portrait:
		if image.detect_alpha() == Image.ALPHA_NONE:
			errors.append("%s: the background is not transparent" % path)
		elif not BattleArt.visible_rect(image).has_area():
			errors.append("%s: the picture is empty" % path)
	if maxi(size.x, size.y) > MAX_SIDE:
		warnings.append("%s: %d x %d is too large for some phones. Keep each side to %d or less" % [path, size.x, size.y, MAX_SIDE])
	if is_battle and size.y < MIN_BATTLE_HEIGHT:
		warnings.append("%s: only %d pixels tall, so it may look blurry. Use %d or more" % [path, size.y, MIN_BATTLE_HEIGHT])
	return size


func _compare_poses(path: String, sizes: Dictionary[String, Vector2i]) -> void:
	for view: String in ["battle_front", "battle_back"]:
		var base: String = view + ".png"
		if not sizes.has(base):
			continue
		for file: String in sizes:
			if file.begins_with(view + "_") and sizes[file] != sizes[base]:
				warnings.append("%s: not the same size as %s, so she may change size in this pose" % [path.path_join(file), base])


func _reject_loose_files(path: String) -> void:
	for file: String in _files(path):
		errors.append("%s: put pictures inside a character's form folder or an enemy's folder" % path.path_join(file))


func _files(path: String) -> Array[String]:
	var result: Array[String] = []
	for file: String in DirAccess.get_files_at(path):
		if file not in IGNORED_FILES and not file.ends_with(".import"):
			result.append(file)
	return result
