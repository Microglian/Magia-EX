extends SceneTree
## Run from the project folder:
##   godot --headless --script res://tools/art/check_art.gd
## Add "-- <folder>" to check another folder of characters. Exits with 1 if there are errors.

const ArtChecker: GDScript = preload("res://tools/art/art_checker.gd")


func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var checker: ArtChecker = ArtChecker.new()
	if arguments.is_empty():
		checker.check_characters("res://assets/characters")
		checker.check_enemies("res://assets/enemies")
	else:
		checker.check_characters(arguments[0])
	for message: String in checker.errors:
		print("ERROR   ", message)
	for message: String in checker.warnings:
		print("WARNING ", message)
	print("%d pictures checked, %d errors, %d warnings" % [checker.picture_count, checker.errors.size(), checker.warnings.size()])
	quit(1 if not checker.errors.is_empty() else 0)
