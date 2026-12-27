class_name RunSession
extends RefCounted
## The run being played, and its save file. The run is saved after every step, so the
## game can be closed at any moment.

const SCENE: String = "res://game/run/run_scene.tscn"
const BATTLE: String = "res://game/battle/battle_scene.tscn"
const TITLE: String = "res://game/title/title.tscn"

## Tests use another file.
static var path: String = "user://run.save"
## The tutorial has its own file, so that it never costs the player a run.
static var tutorial_path: String = "user://tutorial.save"
static var run: Run = null


static func begin(lead: ProtagonistData, seed_value: int) -> void:
	run = Run.start(lead, seed_value)
	save()


static func begin_tutorial() -> void:
	run = TutorialRun.begin()
	save()


static func _path_of_run() -> String:
	return tutorial_path if run is TutorialRun else path


static func save() -> void:
	if run and not SaveFile.write(_path_of_run(), run.to_dict()):
		push_error("The run could not be saved")


static func can_resume() -> bool:
	return not SaveFile.read(path, Run.VERSION).is_empty()


static func resume() -> bool:
	var data: Dictionary = SaveFile.read(path, Run.VERSION)
	if data.is_empty():
		return false
	run = Run.from_dict(data)
	return true


static func can_resume_tutorial() -> bool:
	return not SaveFile.read(tutorial_path, Run.VERSION).is_empty()


static func resume_tutorial() -> bool:
	var data: Dictionary = SaveFile.read(tutorial_path, Run.VERSION)
	if data.is_empty():
		return false
	run = TutorialRun.from_dict(data)
	return true


## Forgets the run, after it has ended.
static func finish() -> void:
	SaveFile.remove(_path_of_run())
	run = null


static func is_in_battle() -> bool:
	return run != null and run.phase == Run.Phase.BATTLE
