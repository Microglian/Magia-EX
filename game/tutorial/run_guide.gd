class_name RunGuide
extends Node
## Explains the screens between battles during the tutorial run.

var scene: RunScene
var coach := Coach.new()

var _section: String = ""
var _shown: TutorialData.Step


func _ready() -> void:
	add_child(coach)
	coach.find_target = _find_target
	coach.next_pressed.connect(func() -> void: _finish())
	coach.end_pressed.connect(func() -> void:
		RunSession.finish()
		scene.leave())


func _run() -> TutorialRun:
	return RunSession.run as TutorialRun


func _overlay() -> String:
	if scene.overlay is TeamScreen:
		return "team"
	return "gacha" if scene.overlay is GachaScreen else ""


func _process(_delta: float) -> void:
	var run: TutorialRun = _run()
	if run == null or run.phase == Run.Phase.BATTLE:
		coach.visible = false
		return
	var now: String = run.section(_overlay())
	if now != _section:
		# Steps that end with leaving a screen are done once it is gone.
		var before: TutorialData.Step = run.step_of(_section)
		if before and (before.task == "leave" or run.is_met(before, _overlay())):
			run.finish_step(_section)
		_section = now
		_shown = null
		RunSession.save()
	var step: TutorialData.Step = run.step_of(_section)
	while step and run.is_met(step, _overlay()):
		run.finish_step(_section)
		RunSession.save()
		step = run.step_of(_section)
	var gacha := scene.overlay as GachaScreen
	if step == null or (gacha and gacha.is_showing):
		coach.visible = false
		_shown = null
		return
	if step != _shown:
		_shown = step
		coach.blocks = not step.is_free
		coach.set_hole_open(step.task != "next")
		_scroll_to_target()
		coach.show_step(step)


func _finish() -> void:
	_run().finish_step(_section)
	RunSession.save()


func _controls() -> Array[Control]:
	if _shown == null or _shown.point == "":
		return []
	return scene.find_parts(_shown.point)


func _find_target() -> PackedVector2Array:
	return Coach.around(_controls())


func _scroll_to_target() -> void:
	for control: Control in _controls():
		var above: Node = control.get_parent()
		while above:
			if above is ScrollContainer:
				(above as ScrollContainer).ensure_control_visible(control)
			above = above.get_parent()
