extends GutTest
## Plays a whole run through the real screens, from the title to the end, by pressing
## buttons at their positions. The team is made strong so that the run is won, and the
## computer chooses the team's commands in battle. test_battle_screen.gd covers
## playing battles by hand.

const SCREEN := Vector2i(1280, 720)
const PATH: String = "user://test_run_screens.save"

var current: Node
var next_scene: String = ""
var seen: Dictionary[String, int] = {}
var _uses_touch: bool = false
var _size_before: Vector2i
var _path_before: String
var _hidden: Array[CanvasLayer] = []


func before_all() -> void:
	_size_before = get_tree().root.size
	get_tree().root.size = SCREEN
	_path_before = RunSession.path
	RunSession.path = PATH
	SaveFile.remove(PATH)
	for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).visible:
			(layer as CanvasLayer).visible = false
			_hidden.append(layer as CanvasLayer)


func after_all() -> void:
	get_tree().root.size = _size_before
	SaveFile.remove(PATH)
	RunSession.path = _path_before
	RunSession.run = null
	for layer: CanvasLayer in _hidden:
		layer.visible = true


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


func _press(button: Button) -> void:
	await _frames(2)
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		fail_test("a button can't be pressed: %s" % (button.text if is_instance_valid(button) else "gone"))
		return
	# Bring it into view, as a player would by scrolling.
	var above: Node = button.get_parent()
	while above:
		if above is ScrollContainer:
			(above as ScrollContainer).ensure_control_visible(button)
		above = above.get_parent()
	await _frames(2)
	var at: Vector2 = button.get_global_rect().get_center()
	if not Rect2(Vector2.ZERO, SCREEN).encloses(button.get_global_rect()):
		fail_test("a button is partly outside the screen: %s %s" % [button.text, button.get_global_rect()])
	var name_of_button: String = "%s %s" % [button.text, button.get_path()]
	var pressed: Array[bool] = [false]
	var note: Callable = func() -> void: pressed[0] = true
	button.pressed.connect(note)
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
	var above_it: Control = get_tree().root.gui_get_hovered_control()
	assert_true(pressed[0], "the press reaches \"%s\" at %s (there: %s)" % [name_of_button, at, above_it])
	await _frames(1)


## The buttons below a node that can be pressed now.
func _buttons(parent: Node) -> Array[Button]:
	var found: Array[Button] = []
	for node: Node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not button.disabled and not button.is_queued_for_deletion():
			found.append(button)
	return found


func _named(parent: Node, text: String) -> Button:
	for button: Button in _buttons(parent):
		if button.text == text:
			return button
	fail_test("no button \"%s\"" % text)
	return null


func _pick_first_girl() -> void:
	for child: Node in get_tree().root.get_children():
		if child is MemberPicker and not child.is_queued_for_deletion():
			await _press(_buttons(child)[0])
			seen["picker"] = seen.get("picker", 0) + 1
			return


func _step_screen(random: RandomNumberGenerator) -> void:
	var scene := current as RunScene
	var run: Run = RunSession.run
	var name_of_screen: String = (scene.screen.get_script() as Script).get_global_name()
	seen[name_of_screen] = seen.get(name_of_screen, 0) + 1
	if run and run.is_calm():
		await _use_overlays(scene, run)
	var screen: RunScreen = scene.screen
	if screen is LeadScreen:
		# The game takes the run's seed from here.
		seed(21)
		await _press(_buttons(screen)[2])
		for member: RunMember in RunSession.run.members:
			for stat: String in RunMember.MAIN_STATS:
				member.boost(stat, 900)
			member.hp = member.max_hp()
	elif screen is RouteScreen:
		var open: PackedInt32Array = run.open_nodes()
		# Prefer kinds of places that have not been seen yet.
		var best: int = open[0]
		for node: int in open:
			if not seen.has(RunMap.Place.find_key(run.map.nodes[node].place)):
				best = node
		seen[RunMap.Place.find_key(run.map.nodes[best].place)] = 1
		await _press((screen as RouteScreen).spots[best])
	elif screen is DeployScreen:
		var girls: Array[Button] = _buttons((screen as DeployScreen)._girls)
		await _press(girls[0])
		await _press(_buttons((screen as DeployScreen)._girls)[0])
		await _press((screen as DeployScreen)._start)
	elif screen is RewardScreen:
		await _press(_buttons(screen)[0])
	elif screen is EventScreen:
		await _play_event(screen as EventScreen, random)
	elif screen is CampScreen:
		var options: Array[Button] = _buttons(screen)
		await _press(options[run.area % options.size()])
		await _pick_first_girl()
	elif screen is ShopScreen:
		var before: int = run.money
		var offers: Array[Button] = _buttons(screen)
		if offers.size() > 1:
			await _press(offers[0])
			assert_lt(run.money, before)
		await _press(_named((current as RunScene).screen, tr("SHOP_LEAVE")))
	elif screen is EndScreen:
		await _press(_buttons(screen)[0])


func _play_event(screen: EventScreen, random: RandomNumberGenerator) -> void:
	for i: int in 60:
		if not screen._next.visible:
			break
		var line: int = screen._shown
		screen._words.visible_ratio = 0.5
		screen._typing.kill()
		await _press(screen._next)
		assert_eq(screen._shown, line, "the first press shows the whole line")
		await _press(screen._next)
	var choices: Array[Button] = _buttons(screen._choices)
	await _press(choices[random.randi() % choices.size()])
	await _pick_first_girl()
	if screen._skip.visible:
		await _press(screen._skip)
	await _press(_named(screen._choices, tr("SCENE_END")))


## Pulls, equips and uses items.
func _use_overlays(scene: RunScene, run: Run) -> void:
	if run.tickets > 0:
		await _press(_named(scene._bar, tr("RUN_GACHA")))
		var gacha := scene.overlay as GachaScreen
		await _press(gacha._ten if not gacha._ten.disabled else gacha._one)
		gacha.skip()
		seen["gacha"] = 1
		await _press(_named(scene._bar, tr("RUN_CLOSE")))
	if run.items.size() > 3:
		await _press(_named(scene._bar, tr("RUN_TEAM")))
		var team := scene.overlay as TeamScreen
		for button: Button in _buttons(team._list):
			if is_instance_valid(button):
				await _press(button)
				break
		for i: int in 2:
			var before: String = str(run.items)
			for card: Node in team._bag.get_children():
				if card is Button and not card.is_queued_for_deletion():
					await _press(card as Button)
					await _pick_first_girl()
					break
			if str(run.items) != before:
				seen["bag"] = 1
		await _press(_named(scene._bar, tr("RUN_CLOSE")))


func _until_ready(scene: BattleScene) -> void:
	for i: int in 5000:
		if scene.mode != BattleScene.Mode.BUSY:
			return
		await get_tree().process_frame
	fail_test("the battle hangs")


func _fight() -> void:
	var scene := current as BattleScene
	for turn: int in 300:
		await _until_ready(scene)
		if scene.mode == BattleScene.Mode.OVER:
			break
		# Leave and come back in the middle of the third battle.
		if turn == 2 and not seen.has("resumed") and seen.get("battles", 0) == 2:
			seen["resumed"] = 1
			var before: String = var_to_str(RunSession.run.to_dict())
			scene.hud.leave_pressed.emit()
			assert_eq(next_scene, RunSession.TITLE)
			await _open(RunSession.TITLE)
			await _press((current as TitleScreen).go_on)
			assert_eq(var_to_str(RunSession.run.to_dict()), before, "nothing is lost")
			await _open(next_scene)
			await _open(next_scene)
			scene = current as BattleScene
			await _until_ready(scene)
		var plan: Array[Dictionary] = BattleAi.plan(scene.battle)
		var id: int = scene.battle.active_id
		for command: Dictionary in plan:
			if scene.battle.active_id != id or scene.mode == BattleScene.Mode.OVER:
				break
			scene._command(command)
			await _until_ready(scene)
		if scene.mode != BattleScene.Mode.OVER and scene.battle.active_id == id:
			scene.end_turn()
	seen["battles"] = seen.get("battles", 0) + 1
	gut.p("%s: %d rounds at %d ms" % [
		RunSession.run.plan["encounter"], scene.battle.timeline.round_number(), Time.get_ticks_msec()])
	assert_eq(scene.mode, BattleScene.Mode.OVER, "the battle ends")
	assert_true(scene.hud._result.visible)
	await _press(_buttons(scene.hud._result)[0])
	assert_eq(next_scene, RunSession.SCENE)


func test_a_whole_run_can_be_played_and_won() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 8
	await _open(RunSession.TITLE)
	assert_null((current as TitleScreen).go_on, "there is no run to go on with")
	await _press((current as TitleScreen).new_run)
	await _open(next_scene)
	var ended: bool = false
	for i: int in 200:
		_uses_touch = i % 2 == 0
		if current is RunScene:
			if (current as RunScene).screen is EndScreen:
				assert_eq(RunSession.run.phase, Run.Phase.WON)
				ended = true
			await _step_screen(random)
		elif current is BattleScene:
			await _fight()
		if next_scene != "":
			await _open(next_scene)
		if ended:
			break
	assert_true(ended, "the run ends")
	assert_true(current is TitleScreen)
	assert_null((current as TitleScreen).go_on, "the finished run is gone")
	for what: String in [
		"LeadScreen", "RouteScreen", "DeployScreen", "RewardScreen", "EventScreen", "CampScreen",
		"EndScreen", "gacha", "bag", "resumed",
	]:
		assert_true(seen.has(what), "%s was used" % what)
	gut.p(seen)
	current.free()
	current = null
