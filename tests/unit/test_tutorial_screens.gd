extends GutTest
## Plays the whole tutorial through the real screens as a new player would: pressing
## only what the arrow points at, and Next. Where the player is free, the test chooses.

const SCREEN := Vector2i(1280, 720)
const RUN_PATH: String = "user://test_tutorial_run.save"
const PATH: String = "user://test_tutorial.save"

var current: Node
var next_scene: String = ""
## If set, a picture of every step is saved in this folder. Needs a real screen and
## --fixed-fps 60, because nothing is drawn between the pictures.
var pictures: String = OS.get_environment("TUTORIAL_PICTURES")
var _uses_touch: bool = false
var _sections: Dictionary[String, int] = {}
var _size_before: Vector2i
var _paths_before: PackedStringArray
var _hidden: Array[CanvasLayer] = []
var _picture: int = 0


func before_all() -> void:
	_size_before = get_tree().root.size
	get_tree().root.size = SCREEN
	_paths_before = [RunSession.path, RunSession.tutorial_path]
	RunSession.path = RUN_PATH
	RunSession.tutorial_path = PATH
	for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).visible:
			(layer as CanvasLayer).visible = false
			_hidden.append(layer as CanvasLayer)


func before_each() -> void:
	SaveFile.remove(PATH)
	SaveFile.remove(RUN_PATH)


func after_all() -> void:
	before_each()
	get_tree().root.size = _size_before
	RunSession.path = _paths_before[0]
	RunSession.tutorial_path = _paths_before[1]
	RunSession.run = null
	for layer: CanvasLayer in _hidden:
		layer.visible = true


func after_each() -> void:
	if current:
		current.free()
		current = null


func _open(path: String) -> void:
	if current:
		current.free()
	next_scene = ""
	current = (load(path) as PackedScene).instantiate()
	current.set("open_scene", func(wanted: String) -> void: next_scene = wanted)
	get_tree().root.add_child(current)
	if current is BattleScene:
		(current as BattleScene).player.speed = 1000.0
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _press(at: Vector2) -> void:
	for is_down: bool in [true, false]:
		if _uses_touch:
			var touch := InputEventScreenTouch.new()
			touch.position = at
			touch.pressed = is_down
			Input.parse_input_event(touch)
		else:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = at
			click.global_position = at
			click.pressed = is_down
			Input.parse_input_event(click)
		Input.flush_buffered_events()
	await _frames(2)


func _coach() -> Coach:
	if current is BattleScene:
		return (current as BattleScene).guide.coach
	for child: Node in current.get_children():
		if child is RunGuide:
			return (child as RunGuide).coach
	return null


func _buttons(parent: Node) -> Array[Button]:
	var found: Array[Button] = []
	for node: Node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not button.disabled and not button.is_queued_for_deletion():
			found.append(button)
	return found


## Whether the shades leave this button free, or the coach's window covers it.
func _is_lit(coach: Coach, button: Button) -> bool:
	var area: Rect2 = button.get_global_rect()
	if coach._panel.get_global_rect().intersects(area):
		return true
	return coach.target_point() != Vector2.INF and coach._bounds().grow(8.0).intersects(area)


## Does what the coach shows, by pressing where it points.
func _follow(coach: Coach) -> void:
	var run := RunSession.run as TutorialRun
	var scene := current as BattleScene
	var overlay: String = ""
	if current is RunScene:
		overlay = "team" if (current as RunScene).overlay is TeamScreen else (
			"gacha" if (current as RunScene).overlay is GachaScreen else "")
		# What is behind the shades can't be pressed.
		if coach.blocks:
			var before: String = var_to_str(run.to_dict())
			for button: Button in _buttons(current):
				if not coach.is_ancestor_of(button) and not _is_lit(coach, button):
					await _press(button.get_global_rect().get_center())
					break
			assert_eq(_difference(before), "", "the shade catches presses")
			assert_eq(next_scene, "")
	else:
		# The view has to come to rest first.
		scene.camera._update_view(1.0)
		await _frames(2)
		scene.camera._update_view(1.0)
		await _frames(1)
	var name: String = run.section(overlay)
	_sections[name] = _sections.get(name, 0) + 1
	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(coach._panel.get_global_rect()),
		"the window is on the screen in %s: %s" % [name, coach._panel.get_global_rect()])
	if pictures != "":
		RenderingServer.render_loop_enabled = true
		await _frames(8)
		_picture += 1
		get_tree().root.get_texture().get_image().save_png("%s/%03d %s.png" % [pictures, _picture, name])
		RenderingServer.render_loop_enabled = false
	if coach.next_button.visible:
		await _press(coach.next_button.get_global_rect().get_center())
		return
	assert_ne(coach.target_point(), Vector2.INF, "\"%s\" points at something" % coach._words.text)
	assert_true(Rect2(Vector2.ZERO, SCREEN).has_point(coach.target_point()),
		"\"%s\" points at the screen" % coach._words.text)
	assert_false(coach._panel.get_global_rect().has_point(coach.target_point()),
		"\"%s\" does not cover what it points at" % coach._words.text)
	var at: Vector2 = coach.target_point()
	if current is RunScene:
		var parts: Array[Control] = (current as RunScene).find_parts(run.step_of(name).point)
		var inside: Array[Button] = []
		for part: Control in parts:
			if part is Button:
				inside.append(part as Button)
			inside.append_array(_buttons(part))
		at = inside[-1].get_global_rect().get_center()
	await _press(at)


## The first line where the run is not as it was.
func _difference(before: String) -> String:
	var old: PackedStringArray = before.split("\n")
	var new: PackedStringArray = var_to_str(RunSession.run.to_dict()).split("\n")
	for i: int in maxi(old.size(), new.size()):
		if i >= old.size() or i >= new.size() or old[i] != new[i]:
			return "line %d: %s, %s" % [i, " ".join(old.slice(i - 1, i + 3)), " ".join(new.slice(i - 1, i + 3))]
	return ""


func _pick_first_girl() -> void:
	for child: Node in get_tree().root.get_children():
		if child is MemberPicker and not child.is_queued_for_deletion():
			await _press(_buttons(child)[0].get_global_rect().get_center())
			return


func _play_freely() -> void:
	var run: Run = RunSession.run
	if current is BattleScene:
		var scene := current as BattleScene
		if scene.mode == BattleScene.Mode.OVER:
			assert_eq(scene.battle.result, Battle.Result.WON)
			await _press(_buttons(scene.hud._result)[0].get_global_rect().get_center())
		elif scene.mode != BattleScene.Mode.BUSY:
			var plan: Array[Dictionary] = BattleAi.plan(scene.battle)
			scene._command(plan[0] if not plan.is_empty() else {"type": "wait"} as Dictionary)
		return
	var gacha := (current as RunScene).overlay as GachaScreen
	if gacha and gacha.is_showing:
		gacha.skip()
		return
	if (current as RunScene).screen is EndScreen:
		await _press(_buttons((current as RunScene).screen)[0].get_global_rect().get_center())
		return
	var screen := (current as RunScene).screen as EventScreen
	if screen == null:
		fail_test("nothing explains %s" % (run as TutorialRun).section())
		return
	screen.skip()
	if run.chosen == -1:
		await _press(_buttons(screen._choices)[0].get_global_rect().get_center())
		await _pick_first_girl()
	else:
		screen.finish()


func test_the_tutorial_can_be_finished_by_following_the_arrow() -> void:
	await _open(RunSession.TITLE)
	await _press((current as TitleScreen).tutorial.get_global_rect().get_center())
	var ended: bool = false
	for i: int in 3000:
		_uses_touch = i % 2 == 0
		if next_scene != "":
			ended = next_scene == RunSession.TITLE
			await _open(next_scene)
			if ended:
				break
			continue
		await _frames(1)
		var coach: Coach = _coach()
		if coach and coach.visible:
			await _follow(coach)
			await _pick_first_girl()
			# Leaving and coming back shows the same step again.
			if i % 17 == 0 and next_scene == "" and (current is RunScene or (current as BattleScene).mode == BattleScene.Mode.MOVE):
				var before: String = var_to_str(RunSession.run.to_dict())
				await _open(RunSession.TITLE)
				await _press((current as TitleScreen).tutorial.get_global_rect().get_center())
				assert_eq(_difference(before), "", "nothing is lost")
		else:
			await _play_freely()
	assert_true(ended, "the tutorial ends")
	assert_false(RunSession.can_resume_tutorial(), "it can be started again from the beginning")
	for section: String in Content.tutorial(TutorialRun.TUTORIAL).sections:
		if section not in ["retry", "fallen", "event join_shield"]:
			assert_true(_sections.has(section), "%s was explained" % section)
	gut.p(_sections)


func test_the_tutorial_leaves_a_saved_run_alone_and_can_be_ended() -> void:
	RunSession.begin(Content.protagonist("s3_hero"), 4)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(RUN_PATH)
	await _open(RunSession.TITLE)
	await _press((current as TitleScreen).tutorial.get_global_rect().get_center())
	await _open(next_scene)
	await _frames(2)
	var end: Button = _coach().end_button
	await _press(end.get_global_rect().get_center())
	assert_eq(next_scene, "", "one press is not enough")
	await _press(end.get_global_rect().get_center())
	assert_eq(next_scene, RunSession.TITLE)
	assert_false(RunSession.can_resume_tutorial())
	assert_eq(FileAccess.get_file_as_bytes(RUN_PATH), before)


func test_other_things_cannot_be_done_during_a_battle_step() -> void:
	RunSession.begin_tutorial()
	RunSession.run.go_to(0)
	RunSession.run.start_battle(RunSession.run.suggested_team())
	await _open(RunSession.BATTLE)
	var scene := current as BattleScene
	for i: int in 2000:
		if scene.mode != BattleScene.Mode.BUSY:
			break
		await _frames(1)
	var id: int = scene.battle.active_id
	scene.end_turn()
	await _frames(2)
	assert_eq(scene.battle.active_id, id)
	assert_eq(scene.hud._hint.text, tr("TUTORIAL_FOLLOW"))
