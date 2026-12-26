extends GutTest
## Plays whole battles through the real screen, using only presses at screen
## positions: once with a finger and once with a mouse.

const SCREEN := Vector2i(1280, 720)
const TURN_LIMIT: int = 150

var scene: BattleScene
var _uses_touch: bool = false
var _size_before: Vector2i
var _hidden: Array[CanvasLayer] = []


func before_all() -> void:
	_size_before = get_tree().root.size
	get_tree().root.size = SCREEN
	# The test tool's own window would catch the presses.
	for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).visible:
			(layer as CanvasLayer).visible = false
			_hidden.append(layer as CanvasLayer)


func after_all() -> void:
	get_tree().root.size = _size_before
	for layer: CanvasLayer in _hidden:
		layer.visible = true


func _open(map: String) -> void:
	BattleScene.map_id = map
	scene = (load("res://game/battle/battle_scene.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	scene.player.speed = 500.0
	await _until_ready()


func _until_ready() -> void:
	for i: int in 4000:
		if scene.mode != BattleScene.Mode.BUSY:
			break
		await get_tree().process_frame
	assert_ne(scene.mode, BattleScene.Mode.BUSY, "the player gets a turn")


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
		await get_tree().process_frame


func _press_button(button: Button) -> void:
	# Buttons that just appeared are put in place on the next frame.
	await get_tree().process_frame
	assert_true(button.is_visible_in_tree() and not button.disabled, "%s can be pressed" % button.text)
	await _press(button.get_global_rect().get_center())


## Turns the view until the point is clear of the buttons, as a player would.
func _show_point(world: Callable) -> Vector2:
	var open := Rect2(180, 90, 980, 450)
	for i: int in 4:
		var target: Vector3 = world.call()
		scene.camera.look(target)
		scene.camera._update_view(1.0)
		var at: Vector2 = scene.camera.camera.unproject_position(target)
		if open.has_point(at):
			return at
		scene.camera.rotate_view(1)
	return scene.camera.camera.unproject_position(world.call() as Vector3)


func _set_altitude(altitude: int) -> void:
	var hud: BattleHud = scene.hud
	for i: int in 20:
		if scene.layer == altitude:
			return
		var before: int = scene.layer
		await _press_button(hud._up if altitude > scene.layer else hud._down)
		if scene.layer == before:
			return


func _press_cell(cell: Vector3i) -> void:
	var is_flight: bool = scene.mode == BattleScene.Mode.MOVE and scene._reach.needs_flight(cell)
	if is_flight and not scene._is_flying_shown():
		await _press_button(scene.hud._fly)
	if is_flight or scene.mode == BattleScene.Mode.AIM:
		await _set_altitude(cell.y)
	var middle: Callable = func() -> Vector3: return Vector3(cell) + Vector3(0.5, 0.04, 0.5)
	var at: Vector2 = _show_point(middle)
	# If a building stands in front, turn the view and try again.
	for i: int in 3:
		if scene.cell_under(at) == cell:
			break
		scene.camera.rotate_view(1)
		at = _show_point(middle)
	assert_eq(scene.cell_under(at), cell, "the cell can be pressed")
	await _press(at)


func _press_ability(id: String) -> void:
	var index: int = scene.battle.active_unit().data.ability_ids.find(id)
	var buttons: Array[Node] = scene.hud._abilities.get_children().filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion())
	await get_tree().process_frame
	await _press_button(buttons[index] as Button)


func _aim(command: Dictionary) -> void:
	var target: Vector3i = command["target"]
	var direction: Vector3i = command["direction"]
	match scene.ability.aim:
		AbilityData.Aim.UNIT:
			var unit: BattleUnit = scene.battle.unit_at(target)
			var view: UnitView = scene.player.views[unit.id]
			# If someone stands in front, turn the view and try again.
			for i: int in 4:
				if scene.picked != BattleScene.NOWHERE and scene.battle.unit_at(scene.picked) == unit:
					return
				await _press(_show_point(view.center))
				scene.camera.rotate_view(1)
		AbilityData.Aim.CELL:
			await _press_cell(target)
		AbilityData.Aim.DIRECTION:
			await _press_button(scene.hud._pad_buttons[scene._to_pad(direction)])


func _play_whole_battle(map: String) -> void:
	await _open(map)
	var turns: int = 0
	var moves: int = 0
	var abilities: int = 0
	while scene.mode != BattleScene.Mode.OVER and turns < TURN_LIMIT:
		turns += 1
		var id: int = scene.battle.active_id
		var commands: int = scene.battle.history.size()
		for command: Dictionary in BattleAi.plan(scene.battle):
			if command["type"] == "move":
				var to: Vector3i = command["to"]
				await _press_cell(to)
				if scene.mode == BattleScene.Mode.MOVE and scene.battle.can_move:
					await _press_button(scene.hud._confirm)
				moves += 1
			else:
				await _press_ability(command["id"] as String)
				await _aim(command)
				await _press_button(scene.hud._confirm)
				abilities += 1
			await _until_ready()
			if scene.battle.active_id != id or scene.mode == BattleScene.Mode.OVER:
				break
		if scene.mode != BattleScene.Mode.OVER and scene.battle.active_id == id and scene.battle.can_move != scene.battle.can_act:
			await _press_button(scene.hud._end)
			await _until_ready()
		if scene.battle.history.size() == commands:
			await _press_button(scene.hud._end)
			await _until_ready()
	assert_eq(scene.mode, BattleScene.Mode.OVER, "the battle ends")
	assert_gt(moves, 3)
	assert_gt(abilities, 8)
	assert_true(scene.hud._result.visible)
	gut.p("%s: %d turns, %d moves, %d abilities" % [map, turns, moves, abilities])


func test_a_battle_can_be_played_by_touch() -> void:
	_uses_touch = true
	await _play_whole_battle("rooftops")


func test_a_battle_can_be_played_by_mouse() -> void:
	_uses_touch = false
	await _play_whole_battle("riverside")


func test_a_boss_battle_can_be_played_by_mouse() -> void:
	_uses_touch = false
	await _play_whole_battle("tower_street")


func test_undo_button_takes_back_a_move() -> void:
	_uses_touch = false
	await _open("rooftops")
	var from: Vector3i = scene.battle.active_unit().cell
	var id: int = scene.battle.active_id
	scene.pick_cell(from + Vector3i(-1, 0, 0))
	await _press_button(scene.hud._confirm)
	await _until_ready()
	assert_ne(scene.battle.units[id].cell, from)
	await _press_button(scene.hud._undo)
	assert_eq(scene.battle.units[id].cell, from)
	assert_eq(scene.player.views[id].position, UnitView.place(from, Vector3i.ONE))
