class_name RunSession
extends RefCounted
## The run being played, and its save file. The run is saved after every step, so the
## game can be closed at any moment.

const SCENE: String = "res://game/run/run_scene.tscn"
const BATTLE: String = "res://game/battle/battle_scene.tscn"
const TITLE: String = "res://game/title/title.tscn"

## Tests use another file.
static var path: String = "user://run.save"
static var run: Run = null


static func begin(lead: ProtagonistData, seed_value: int) -> void:
	run = Run.start(lead, seed_value)
	save()


static func save() -> void:
	if run and not SaveFile.write(path, run.to_dict()):
		push_error("The run could not be saved")


static func can_resume() -> bool:
	return not SaveFile.read(path, Run.VERSION).is_empty()


static func resume() -> bool:
	var data: Dictionary = SaveFile.read(path, Run.VERSION)
	if data.is_empty():
		return false
	run = Run.from_dict(data)
	return true


## Forgets the run, after it has ended.
static func finish() -> void:
	run = null
	SaveFile.remove(path)


static func is_in_battle() -> bool:
	return run != null and run.phase == Run.Phase.BATTLE
