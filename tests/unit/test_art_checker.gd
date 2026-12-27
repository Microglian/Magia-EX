extends GutTest
## Checks the character and enemy pictures in the project, and the checker itself.

const ArtChecker: GDScript = preload("res://tools/art/art_checker.gd")
const ROOT: String = "user://test_art"
const FORM: String = "test_girl/form_1"

var _checker: ArtChecker


func before_each() -> void:
	_remove(ROOT)
	DirAccess.make_dir_recursive_absolute(ROOT)
	_checker = ArtChecker.new()
	_checker.sizes = PictureSizes.new()
	# The test figure covers rows 225 to 675 of 900. This makes her 5 heads tall.
	_checker.sizes.pictures[FORM + "/battle_front"] = Vector4i(600, 900, 225, 315)


func after_all() -> void:
	_remove(ROOT)


func test_project_pictures_have_no_errors() -> void:
	_checker.sizes = load(PictureSizes.FILE)
	_checker.check_characters("res://assets/characters")
	_checker.check_enemies("res://assets/enemies")
	assert_eq(_checker.errors, [] as Array[String])


func test_good_pictures_pass() -> void:
	_save(FORM + "/battle_front.png", _figure(Vector2i(600, 900)))
	_save(FORM + "/battle_front_attack.png", _figure(Vector2i(600, 900)))
	_save(FORM + "/portrait_smile.png", _figure(Vector2i(300, 400)))
	_save(FORM + "/gacha.png", _opaque())
	_checker.check_characters(ROOT)
	assert_eq(_checker.errors, [] as Array[String])
	assert_eq(_checker.warnings, [] as Array[String])
	assert_eq(_checker.picture_count, 4)


func test_unusual_proportions_are_a_warning() -> void:
	_save(FORM + "/battle_front.png", _figure(Vector2i(600, 900)))
	for chin: int in [275, 375]:
		_checker.sizes.pictures[FORM + "/battle_front"] = Vector4i(600, 900, 225, chin)
		_checker.warnings.clear()
		_checker.check_characters(ROOT)
		assert_eq(_checker.warnings.size(), 1)
		assert_string_contains("\n".join(_checker.warnings), "heads tall")


func test_unmeasured_picture_is_a_warning() -> void:
	_save(FORM + "/battle_front.png", _figure(Vector2i(700, 900)))
	_checker.check_characters(ROOT)
	assert_eq(_checker.errors, [] as Array[String])
	assert_string_contains("\n".join(_checker.warnings), "not measured")


func test_wrong_file_name_is_an_error() -> void:
	_save(FORM + "/Front.png", _figure(Vector2i(600, 900)))
	_expect_one_error("does not use this file name")


func test_wrong_form_folder_is_an_error() -> void:
	_save("test_girl/magic/icon.png", _opaque())
	_expect_one_error("name the folder civilian")


func test_wrong_character_folder_is_an_error() -> void:
	_save("Test-Girl/form_1/icon.png", _opaque())
	_expect_one_error("lowercase")


func test_picture_outside_a_form_is_an_error() -> void:
	_save("test_girl/icon.png", _opaque())
	_expect_one_error("form folder")


func test_opaque_battle_picture_is_an_error() -> void:
	_save(FORM + "/battle_front.png", _opaque())
	_expect_one_error("not transparent")


func test_empty_picture_is_an_error() -> void:
	_save(FORM + "/portrait.png", Image.create_empty(64, 64, false, Image.FORMAT_RGBA8))
	_expect_one_error("empty")


func test_renamed_jpg_is_an_error() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT.path_join(FORM))
	_opaque().save_jpg(ROOT.path_join(FORM + "/icon.png"))
	_expect_one_error("not really a PNG")


func test_small_picture_and_uneven_pose_are_warnings() -> void:
	_save(FORM + "/battle_front.png", _figure(Vector2i(600, 900)))
	_save(FORM + "/battle_front_hit.png", _figure(Vector2i(200, 300)))
	_checker.check_characters(ROOT)
	assert_eq(_checker.errors, [] as Array[String])
	assert_eq(_checker.warnings.size(), 2)


func test_enemy_pictures_need_no_form_folder() -> void:
	_save("test_ghoul/battle_front.png", _figure(Vector2i(600, 900)))
	_checker.check_enemies(ROOT)
	assert_eq(_checker.errors, [] as Array[String])
	assert_eq(_checker.picture_count, 1)


func test_wrong_enemy_file_name_is_an_error() -> void:
	_save("test_ghoul/front.png", _figure(Vector2i(600, 900)))
	_checker.check_enemies(ROOT)
	assert_eq(_checker.errors.size(), 1)


func _expect_one_error(text: String) -> void:
	_checker.check_characters(ROOT)
	assert_eq(_checker.errors.size(), 1)
	assert_string_contains("\n".join(_checker.errors), text)


func _figure(size: Vector2i) -> Image:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(size / 4, size / 2), Color.HOT_PINK)
	return image


func _opaque() -> Image:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	image.fill(Color.HOT_PINK)
	return image


func _save(path: String, image: Image) -> void:
	var full_path: String = ROOT.path_join(path)
	DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	image.save_png(full_path)


func _remove(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for folder: String in DirAccess.get_directories_at(path):
		_remove(path.path_join(folder))
	DirAccess.remove_absolute(path)
