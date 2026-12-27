class_name BattleScene
extends Node3D
## Plays one battle: takes the player's input, sends commands to the rules, and has
## the events animated.

enum Mode {
	## Animations or the computer's turn.
	BUSY,
	## Choosing where to go: a place to walk to, or a column and then an altitude to fly to.
	MOVE,
	## Aiming the chosen ability.
	AIM,
	OVER,
}

const TEAM: PackedStringArray = [
	"s3_hero_form_1", "s3_lancer_form_1", "s3_brains_form_1", "s3_brawn_form_1", "s3_heart_form_1",
]
const NOWHERE := Vector3i(-1, -1, -1)
## Pixels a finger may slip before a tap becomes a drag.
const DRAG_START: float = 14.0

## The practice battle to play when there is no battle of a run. Set before opening the scene.
static var map_id: String = "rooftops"

## Opens another scene. Tests replace this.
var open_scene: Callable = func(path: String) -> void: get_tree().change_scene_to_file(path)

var battle: Battle
var mode: Mode = Mode.BUSY
## The highlighted altitude.
var layer: int = 0
## Where she would go, or the cell that is aimed at.
var picked: Vector3i = NOWHERE
var ability: AbilityData
## For lines, beams and cones, and for shapes that can be turned.
var direction: Vector3i = Vector3i.ZERO

var hud := BattleHud.new()
var camera := CameraRig.new()
var player := EventPlayer.new()
var badges := UnitBadges.new()
## Only in the tutorial run.
var guide: BattleGuide

var _terrain := TerrainView.new()
var _tiles := CellOverlay.new()
var _path := CellOverlay.new(false, 1)
var _area := CellOverlay.new(true, 2)
var _column := CellOverlay.new(false, 1)
var _warning := CellOverlay.new(false, 1)
var _layer_frame := MeshInstance3D.new()
var _ghost: UnitView
var _reach: MoveMap
## The player pressed Fly while the girl is still on the ground.
var _wants_to_fly: bool = false
var _danger: Dictionary[Vector3i, bool] = {}
var _speed: int = 1
var _press_at: Vector2
var _is_pressed: bool = false
var _is_dragging: bool = false
var _touches: Dictionary[int, Vector2] = {}


func _ready() -> void:
	InputActions.register()
	var is_in_run: bool = RunSession.is_in_battle()
	var map: MapData = BattleMaker.build(RunSession.run.plan) if is_in_run else Content.map(map_id)
	if is_in_run:
		battle = RunSession.run.battle
	else:
		var team: Array[UnitData] = []
		for id: String in TEAM:
			team.append(Content.unit(id))
		battle = Battle.create(map, team)
	add_child(_terrain)
	_terrain.build(battle.grid, map.theme)
	for overlay: Node3D in [_tiles, _path, _column, _warning, _area, _layer_frame]:
		add_child(overlay)
	add_child(camera)
	camera.start(map.size, Vector3(map.size) * Vector3(0.5, 0.35, 0.5))

	var layer_node := CanvasLayer.new()
	add_child(layer_node)
	var words := Control.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	for control: Control in [badges, words, hud]:
		layer_node.add_child(control)

	player.battle = battle
	player.terrain = _terrain
	player.camera = camera
	player.area = _area
	player.warning = _warning
	player.words = words
	add_child(player)
	badges.battle = battle
	badges.camera = camera.camera
	badges.views = player.views
	player.sync()
	player.banner_requested.connect(hud.show_banner)
	player.cut_in_requested.connect(func(unit: UnitData, used: AbilityData) -> void:
		hud.show_cut_in(unit, used, 1.5 / player.speed))
	if is_in_run and RunSession.run is TutorialRun:
		guide = BattleGuide.new()
		guide.scene = self
		add_child(guide)
	_connect_hud()
	hud.hide_unit()
	hud.show_objective(battle)
	# A battle from a saved run goes on where it stopped.
	var events: Array[Dictionary] = []
	if battle.active_id == -1 and battle.result == Battle.Result.ONGOING:
		events = battle.begin()
	_run(events)


func _connect_hud() -> void:
	hud.move_pressed.connect(_enter_move)
	hud.fly_pressed.connect(func() -> void:
		_wants_to_fly = true
		change_altitude(1))
	hud.ability_pressed.connect(choose_ability)
	hud.confirm_pressed.connect(confirm)
	hud.cancel_pressed.connect(cancel)
	hud.undo_pressed.connect(undo)
	hud.end_turn_pressed.connect(end_turn)
	hud.rotate_pressed.connect(_rotate)
	hud.tilt_pressed.connect(camera.next_tilt)
	hud.speed_pressed.connect(_change_speed)
	hud.turn_shape_pressed.connect(_turn_shape)
	hud.altitude_pressed.connect(change_altitude)
	hud.altitude_chosen.connect(set_altitude)
	hud.direction_pressed.connect(func(on_pad: Vector3i) -> void:
		choose_direction(_from_pad(on_pad)))
	hud.unit_pressed.connect(inspect)
	hud.leave_pressed.connect(leave)


## Goes back to the run after the battle, or to the title. A run is saved all the time,
## so leaving in the middle loses nothing.
func leave() -> void:
	open_scene.call(RunSession.SCENE if RunSession.is_in_battle() and mode == Mode.OVER else RunSession.TITLE)


func _save() -> void:
	if RunSession.is_in_battle():
		RunSession.save()


# --- Turns ------------------------------------------------------------------


## Animates events, then lets the computer play until a girl's turn comes.
func _run(events: Array[Dictionary]) -> void:
	mode = Mode.BUSY
	_clear_marks()
	hud.hide_unit()
	hud.show_info("")
	_save()
	await player.play(events)
	while battle.result == Battle.Result.ONGOING and not battle.active_unit().controlled:
		hud.show_timeline(battle)
		hud.show_objective(battle)
		await get_tree().process_frame
		var turn: Array[Dictionary] = BattleAi.take_turn(battle)
		_save()
		await player.play(turn)
	player.sync()
	hud.show_objective(battle)
	if battle.result != Battle.Result.ONGOING:
		mode = Mode.OVER
		hud.show_result(battle.result == Battle.Result.WON)
		return
	hud.show_timeline(battle)
	_find_danger()
	_enter_move()


func _command(command: Dictionary) -> void:
	if guide and not guide.accepts(command):
		hud.show_hint(tr("TUTORIAL_FOLLOW"))
		return
	var lesson: TutorialRun = RunSession.run as TutorialRun if guide else null
	var step: TutorialData.Step = lesson.battle_step() if lesson else null
	var events: Array[Dictionary] = battle.execute(command)
	if battle.last_error != "":
		hud.show_hint(tr(battle.last_error))
		return
	if lesson:
		lesson.note_command(command, step)
	_run(events)


func end_turn() -> void:
	if mode in [Mode.MOVE, Mode.AIM]:
		_command({"type": "wait"})


func undo() -> void:
	if mode in [Mode.MOVE, Mode.AIM] and battle.undo_move():
		if guide:
			(RunSession.run as TutorialRun).note_undo()
		player.sync()
		hud.show_timeline(battle)
		_enter_move()


func confirm() -> void:
	match mode:
		Mode.MOVE:
			if picked != NOWHERE:
				_command({"type": "move", "to": picked})
		Mode.AIM:
			if _is_aimed():
				_command(_ability_command())


func cancel() -> void:
	if mode == Mode.MOVE:
		if picked == NOWHERE:
			_wants_to_fly = false
		picked = NOWHERE
		layer = battle.active_unit().cell.y
		_refresh()
	elif mode == Mode.AIM:
		_enter_move()


func _change_speed() -> void:
	_speed = 1 if _speed == 4 else _speed * 2
	player.speed = _speed
	hud.show_speed(_speed)


# --- Choosing ---------------------------------------------------------------


func _enter_move() -> void:
	if mode == Mode.OVER or battle.active_id == -1:
		return
	mode = Mode.MOVE
	ability = null
	picked = NOWHERE
	direction = Vector3i.ZERO
	_wants_to_fly = false
	var unit: BattleUnit = battle.active_unit()
	layer = unit.cell.y
	_reach = battle.move_map(unit) if battle.can_move else null
	camera.look_at_unit(player.views[unit.id].center())
	_refresh()


func choose_ability(id: String) -> void:
	if mode not in [Mode.MOVE, Mode.AIM]:
		return
	mode = Mode.AIM
	ability = Content.ability(id)
	picked = NOWHERE
	direction = Vector3i.UP if GridShapes.can_turn(ability.shape) else Vector3i.ZERO
	var unit: BattleUnit = battle.active_unit()
	layer = unit.cell.y
	if ability.aim == AbilityData.Aim.SELF:
		picked = unit.cell
	elif ability.aim == AbilityData.Aim.UNIT:
		var targets: Array[BattleUnit] = _valid_targets()
		if targets.size() == 1:
			picked = _target_cell(targets[0])
	_refresh()


func choose_direction(new_direction: Vector3i) -> void:
	if mode == Mode.AIM and ability.aim == AbilityData.Aim.DIRECTION:
		direction = new_direction
		picked = battle.active_unit().cell + direction
		_refresh()


func _turn_shape() -> void:
	const AXES: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1)]
	direction = AXES[(AXES.find(direction) + 1) % 3]
	_refresh()


## Tapping the same cell twice confirms it.
func pick_cell(cell: Vector3i) -> void:
	if cell == picked and mode == Mode.MOVE:
		confirm()
		return
	match mode:
		Mode.MOVE:
			if _reach == null:
				return
			var nearest: Vector3i = _nearest_in_column(cell)
			if nearest != NOWHERE:
				picked = nearest
				layer = nearest.y
				_refresh()
		Mode.AIM:
			if ability.aim == AbilityData.Aim.DIRECTION:
				_aim_towards(cell)
			elif ability.aim == AbilityData.Aim.CELL and battle.can_target(battle.active_unit(), ability, cell):
				if cell == picked:
					confirm()
				else:
					picked = cell
					_refresh()


func pick_unit(id: int) -> void:
	var unit: BattleUnit = battle.units[id]
	if mode == Mode.AIM:
		match ability.aim:
			AbilityData.Aim.UNIT:
				if unit in _valid_targets():
					var cell: Vector3i = _target_cell(unit)
					if cell == picked:
						confirm()
					else:
						picked = cell
						_refresh()
					return
			AbilityData.Aim.CELL:
				var part: Vector3i = _target_cell(unit)
				if part != NOWHERE:
					layer = part.y
					pick_cell(part)
					return
			AbilityData.Aim.DIRECTION:
				if id != battle.active_id:
					_aim_towards(unit.cell)
					return
	inspect(id)


func change_altitude(steps: int) -> void:
	set_altitude(layer + steps)


func set_altitude(altitude: int) -> void:
	if mode not in [Mode.MOVE, Mode.AIM]:
		return
	if mode == Mode.MOVE:
		if not _can_fly_now():
			return
		_wants_to_fly = true
	var wanted: int = clampi(altitude, 0, battle.grid.size.y - 1)
	if picked != NOWHERE and mode == Mode.MOVE:
		# Stay in the chosen column, and skip altitudes that cannot be reached.
		var step: int = signi(wanted - picked.y)
		var y: int = wanted
		while step != 0 and y >= 0 and y < battle.grid.size.y:
			var cell := Vector3i(picked.x, y, picked.z)
			if _reach.can_stop(cell):
				picked = cell
				layer = y
				break
			y += step
	else:
		layer = wanted
		if mode == Mode.AIM and ability.aim == AbilityData.Aim.CELL and picked != NOWHERE:
			var cell := Vector3i(picked.x, layer, picked.z)
			picked = cell if battle.can_target(battle.active_unit(), ability, cell) else NOWHERE
	_refresh()


## Moves the choice one cell, for keyboard and gamepad.
func move_cursor(on_screen: Vector2) -> void:
	if mode not in [Mode.MOVE, Mode.AIM]:
		return
	var step: Vector3i = camera.grid_direction(on_screen)
	if mode == Mode.AIM and ability.aim == AbilityData.Aim.DIRECTION:
		choose_direction(step)
		return
	if mode == Mode.AIM and ability.aim == AbilityData.Aim.UNIT:
		var targets: Array[BattleUnit] = _valid_targets()
		if not targets.is_empty():
			var index: int = targets.find(battle.unit_at(picked)) if picked != NOWHERE else -1
			var change: int = 1 if on_screen.x + on_screen.y > 0.0 else -1
			picked = _target_cell(targets[posmod(index + change, targets.size())])
			_refresh()
		return
	var cell: Vector3i = (picked if picked != NOWHERE else battle.active_unit().cell) + step
	for i: int in battle.grid.size.x + battle.grid.size.z:
		if not battle.grid.contains(cell):
			return
		var is_allowed: bool = (
			_nearest_in_column(cell) != NOWHERE if mode == Mode.MOVE
			else battle.can_target(battle.active_unit(), ability, cell)
		)
		if is_allowed:
			pick_cell(cell)
			return
		cell += step


## Shows a unit's details, where it can attack, and what an enemy means to do.
func inspect(id: int) -> void:
	if mode not in [Mode.MOVE, Mode.AIM]:
		return
	var unit: BattleUnit = battle.units[id]
	badges.selected_id = id
	hud.show_info(_unit_details(unit))
	camera.look_at_unit(player.views[id].center())


# --- Working out what to show -----------------------------------------------


func _is_aimed() -> bool:
	if picked == NOWHERE or ability == null:
		return false
	return ability.aim != AbilityData.Aim.DIRECTION or direction != Vector3i.ZERO


func _ability_command() -> Dictionary:
	return {"type": "ability", "id": ability.id, "target": picked, "direction": direction}


func _valid_targets() -> Array[BattleUnit]:
	var unit: BattleUnit = battle.active_unit()
	return battle.units.filter(func(other: BattleUnit) -> bool:
		return not other.defeated and _target_cell(other) != NOWHERE and (
			battle.can_target(unit, ability, _target_cell(other))))


## The part of a unit to aim at: its weak spot, or the nearest cell that can be targeted.
func _target_cell(other: BattleUnit) -> Vector3i:
	var unit: BattleUnit = battle.active_unit()
	var preferred: Vector3i = battle.aim_cell(ability, unit.cell, other)
	if battle.can_target(unit, ability, preferred):
		return preferred
	var best: Vector3i = NOWHERE
	for cell: Vector3i in other.cells():
		if battle.can_target(unit, ability, cell):
			if best == NOWHERE or unit.distance_to_cell(cell) < unit.distance_to_cell(best):
				best = cell
	return best


func _can_fly_now() -> bool:
	var unit: BattleUnit = battle.active_unit()
	return _reach != null and unit.can_be_aloft()


## True while the choice on the screen is about flying and not walking.
func is_flying_shown() -> bool:
	if _reach == null:
		return false
	return battle.active_unit().aloft or _wants_to_fly or (picked != NOWHERE and _reach.needs_flight(picked))


## Someone who walks prefers a place she can walk to, and then one to land on.
func _nearest_in_column(cell: Vector3i) -> Vector3i:
	if _reach == null:
		return NOWHERE
	if not battle.active_unit().aloft and not _wants_to_fly:
		var on_foot: Vector3i = _nearest_where(cell, func(option: Vector3i) -> bool:
			return not _reach.needs_flight(option))
		if on_foot != NOWHERE:
			return on_foot
		return _nearest_where(cell, battle.grid.has_footing)
	return _nearest_where(cell, func(_option: Vector3i) -> bool: return true)


func _nearest_where(cell: Vector3i, is_wanted: Callable) -> Vector3i:
	var best: Vector3i = NOWHERE
	for y: int in battle.grid.size.y:
		var option := Vector3i(cell.x, y, cell.z)
		if option != battle.active_unit().cell and _reach.can_stop(option) and is_wanted.call(option):
			if best == NOWHERE or absi(y - cell.y) < absi(best.y - cell.y):
				best = option
	return best


func _aim_towards(cell: Vector3i) -> void:
	var delta: Vector3i = cell - battle.active_unit().cell
	var axis: int = delta.abs().max_axis_index()
	var toward := Vector3i.ZERO
	toward[axis] = signi(delta[axis])
	if toward != Vector3i.ZERO:
		choose_direction(toward)


## Turns an arrow on the pad into a grid direction, for the current camera angle.
func _from_pad(on_pad: Vector3i) -> Vector3i:
	if on_pad.y != 0:
		return on_pad
	return camera.grid_direction(Vector2(on_pad.x, on_pad.z))


func _to_pad(on_grid: Vector3i) -> Vector2i:
	if on_grid.y != 0:
		return Vector2i(0, on_grid.y * 2)
	for option: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if camera.grid_direction(option) == on_grid:
			return option
	return Vector2i.ZERO


func _rotate(steps: int) -> void:
	camera.rotate_view(steps)
	if mode == Mode.AIM:
		_refresh()


func _find_danger() -> void:
	_danger.clear()
	var threats: Array[Callable] = []
	for enemy: BattleUnit in battle.side_units(1 - battle.active_unit().side):
		threats.append(battle.threatens(enemy))
	for cell: Vector3i in battle.move_map(battle.active_unit()).cells:
		if threats.any(func(threat: Callable) -> bool: return threat.call(cell)):
			_danger[cell] = true
	for enemy: BattleUnit in battle.side_units(1 - battle.active_unit().side):
		if not enemy.charging.is_empty():
			for cell: Vector3i in enemy.charging["cells"]:
				_danger[cell] = true


func _unit_details(unit: BattleUnit) -> String:
	var lines: PackedStringArray = ["[b]%s[/b]" % tr(unit.data.name_key)]
	var element: String = tr("ELEMENT_%s" % UnitData.Element.find_key(unit.data.element))
	lines.append(tr("INFO_STATS").format({
		"hp": unit.hp, "max": unit.data.max_hp, "element": element, "speed": unit.speed(),
		"move": unit.move(), "attack": unit.attack(), "magic": unit.magic(),
		"defence": unit.defence(), "resistance": unit.resistance(),
	}))
	var footing: String = "INFO_CAN_FLY" if unit.can_fly() else "INFO_GROUNDED"
	lines.append(tr("INFO_FLYING" if unit.aloft else footing).format({"cost": unit.data.take_off_cost}))
	if not unit.data.weak_spot.is_empty():
		lines.append(tr("INFO_WEAK_SPOT"))
	for status: BattleUnit.Status in unit.statuses:
		lines.append("%s (%d): %s" % [
			tr(status.data.name_key), status.turns, AbilityText.status_details(status.data),
		])
	if not unit.controlled:
		lines.append(_intent(unit))
	return "\n".join(lines)


func _intent(unit: BattleUnit) -> String:
	if not unit.charging.is_empty():
		return tr("INFO_WINDING_UP").format({
			"ability": tr(Content.ability(unit.charging["ability"] as String).name_key),
		})
	for command: Dictionary in BattleAi.intent(battle, unit.id):
		if command["type"] == "ability":
			var used: AbilityData = Content.ability(command["id"] as String)
			var target: BattleUnit = battle.unit_at(command["target"] as Vector3i)
			if target and target != unit:
				return tr("INFO_INTENT_TARGET").format({
					"ability": tr(used.name_key), "target": tr(target.data.name_key),
				})
			return tr("INFO_INTENT").format({"ability": tr(used.name_key)})
	return tr("INFO_INTENT_MOVE")


# --- Marks on the battlefield -----------------------------------------------


func _clear_marks() -> void:
	for overlay: CellOverlay in [_tiles, _path, _area, _column]:
		overlay.clear()
	_layer_frame.visible = false
	if _ghost:
		_ghost.queue_free()
		_ghost = null
		badges.ghost = null
	badges.forecast.clear()
	badges.target_ids.clear()
	badges.selected_id = -1
	for view: UnitView in player.views.values():
		view.fade = 0.0


func _refresh() -> void:
	_clear_marks()
	hud.show_info("")
	var unit: BattleUnit = battle.active_unit()
	badges.selected_id = unit.id
	hud.show_unit(battle, unit, ability.id if ability else "")
	hud.show_altitude(layer, battle.grid.size.y)
	var is_cell_aimed: bool = mode == Mode.AIM and ability.aim == AbilityData.Aim.CELL
	var is_flying: bool = mode == Mode.MOVE and is_flying_shown()
	hud.show_flight(is_flying or is_cell_aimed, _can_fly_now(), mode == Mode.MOVE and _reach != null,
		unit.data.take_off_cost)
	if is_flying or is_cell_aimed:
		_draw_layer_frame()
	if mode == Mode.MOVE:
		_show_move(unit)
	else:
		_show_aim(unit)


func _show_move(unit: BattleUnit) -> void:
	hud.show_directions(false)
	hud.show_confirm(picked != NOWHERE, picked != NOWHERE or _wants_to_fly)
	if _reach == null:
		hud.show_hint(tr("HINT_MOVED") + _hover_hint(unit, unit.mana))
		return
	# Walking shows every place at once. Flying shows one altitude at a time.
	var is_flying: bool = is_flying_shown()
	var marks: Dictionary[Vector3i, Array] = {}
	for cell: Vector3i in _reach.cells:
		if cell.y == layer if is_flying else not _reach.needs_flight(cell):
			marks[cell] = _move_mark(cell)
	_tiles.show_marks(marks)
	for view: UnitView in player.views.values():
		var bottom: int = roundi(view.position.y)
		var is_here: bool = layer >= bottom and layer < bottom + view.data.body.y
		view.fade = 0.0 if not is_flying or is_here or view.unit_id == unit.id else 0.6
	if picked == NOWHERE:
		if battle.units.any(func(other: BattleUnit) -> bool: return not other.charging.is_empty()):
			hud.show_hint(tr("HINT_WARNING"))
		elif is_flying:
			hud.show_hint(tr("HINT_FLY"))
		else:
			hud.show_hint(tr("HINT_WALK" if _can_fly_now() else "HINT_WALK_ONLY"))
		return
	hud.show_hint(_move_hint(unit))
	if _reach.needs_flight(picked):
		hud.show_mana_cost(unit, battle.flight_cost(unit, picked))
	var column: Dictionary[Vector3i, Array] = {}
	for y: int in battle.grid.size.y if is_flying else 0:
		var cell := Vector3i(picked.x, y, picked.z)
		if y != layer and _reach.can_stop(cell):
			column[cell] = _move_mark(cell)
	_column.show_marks(column)
	var path: Dictionary[Vector3i, Array] = {}
	for cell: Vector3i in _reach.path_to(picked):
		path[cell] = [Color.WHITE, CellOverlay.Pattern.DOTS]
	_path.show_marks(path)
	_ghost = UnitView.new()
	_ghost.setup(unit)
	_ghost.is_ghost = true
	_ghost.position = UnitView.place(picked, unit.data.body)
	add_child(_ghost)
	badges.ghost = _ghost
	_ghost.update_ground(battle.grid)


## What going to the chosen cell costs and means.
func _move_hint(unit: BattleUnit) -> String:
	var lines: PackedStringArray = []
	if _reach.needs_flight(picked):
		var costs: PackedStringArray = []
		if not unit.aloft:
			costs.append(tr("HINT_TAKE_OFF").format({"cost": unit.data.take_off_cost}))
		if battle.grid.has_footing(picked):
			costs.append(tr("HINT_LAND"))
		else:
			costs.append(tr("HINT_HOVER").format({
				"altitude": picked.y, "cost": Battle.hover_cost(picked.y),
			}))
		lines.append(" ".join(costs))
		if unit.descended + unit.cell.y - picked.y >= Battle.DIVE_CELLS:
			lines.append(tr("HINT_DIVE"))
	if _danger.has(picked):
		lines.append(tr("HINT_DANGER"))
	lines.append(tr("HINT_MOVE_CONFIRM"))
	return "\n".join(lines)


## What ending the turn in the air will cost, if she has this much mana left.
func _hover_hint(unit: BattleUnit, mana: int) -> String:
	if not unit.aloft:
		return ""
	var cost: int = Battle.hover_cost(unit.cell.y)
	if mana < cost:
		return "\n" + tr("HINT_GLIDE")
	return "\n" + tr("HINT_HOVER").format({"altitude": unit.cell.y, "cost": cost})


func _move_mark(cell: Vector3i) -> Array:
	if _danger.has(cell):
		return [BattleColors.DANGER, CellOverlay.Pattern.STRIPES]
	if _reach.needs_flight(cell):
		return [BattleColors.FLIGHT, CellOverlay.Pattern.PLAIN]
	return [BattleColors.MOVE, CellOverlay.Pattern.PLAIN]


func _show_aim(unit: BattleUnit) -> void:
	var is_direction: bool = ability.aim == AbilityData.Aim.DIRECTION
	hud.show_directions(is_direction, _to_pad(direction) if direction != Vector3i.ZERO else Vector2i.ZERO)
	hud.show_confirm(_is_aimed(), true, GridShapes.can_turn(ability.shape))
	var hint: String = AbilityText.describe(ability)
	if unit.aloft and unit.mana - ability.mana_cost < Battle.hover_cost(unit.cell.y):
		hint += "\n" + tr("HINT_GLIDE")
	hud.show_mana_cost(unit, ability.mana_cost)
	match ability.aim:
		AbilityData.Aim.UNIT:
			var targets: Array[BattleUnit] = _valid_targets()
			for target: BattleUnit in targets:
				badges.target_ids.append(target.id)
			if targets.is_empty():
				hint += "\n" + tr("HINT_NO_TARGET")
			elif picked == NOWHERE:
				hint += "\n" + tr("HINT_PICK_TARGET")
		AbilityData.Aim.CELL:
			var marks: Dictionary[Vector3i, Array] = {}
			for z: int in battle.grid.size.z:
				for x: int in battle.grid.size.x:
					var cell := Vector3i(x, layer, z)
					if battle.can_target(unit, ability, cell):
						marks[cell] = [BattleColors.TARGET, CellOverlay.Pattern.PLAIN]
			_tiles.show_marks(marks)
			if picked == NOWHERE:
				hint += "\n" + tr("HINT_PICK_CELL")
		AbilityData.Aim.DIRECTION:
			if direction == Vector3i.ZERO:
				hint += "\n" + tr("HINT_PICK_DIRECTION")
	hud.show_hint(hint)
	if not _is_aimed():
		return
	# Keep both the caster and the place she aims at on the screen.
	camera.look((Vector3(unit.cell) + Vector3(picked)) * 0.5 + Vector3.ONE * 0.5)
	var area: Dictionary[Vector3i, Array] = {}
	var color: Color = BattleColors.AREA if ability.is_hostile() else BattleColors.HEAL
	for cell: Vector3i in battle.affected_cells(unit, ability, picked, direction):
		area[cell] = [color, CellOverlay.Pattern.PLAIN]
	_area.show_marks(area)
	for event: Dictionary in battle.forecast(unit.cell, _ability_command()):
		if event["type"] in ["damaged", "healed"]:
			var id: int = event["unit"]
			var amount: int = event["amount"]
			if event["type"] == "damaged":
				amount = int(event["absorbed"]) - amount
			badges.forecast[id] = badges.forecast.get(id, 0) + amount


## The outline and grid lines of the highlighted altitude.
func _draw_layer_frame() -> void:
	var size: Vector3i = battle.grid.size
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for x: int in size.x + 1:
		mesh.surface_add_vertex(Vector3(x, layer + 0.02, 0.0))
		mesh.surface_add_vertex(Vector3(x, layer + 0.02, size.z))
	for z: int in size.z + 1:
		mesh.surface_add_vertex(Vector3(0.0, layer + 0.02, z))
		mesh.surface_add_vertex(Vector3(size.x, layer + 0.02, z))
	mesh.surface_end()
	_layer_frame.mesh = mesh
	if _layer_frame.material_override == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(1.0, 1.0, 1.0, 0.22)
		_layer_frame.material_override = material
		_layer_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_layer_frame.visible = true


func _process(delta: float) -> void:
	for view: UnitView in player.views.values():
		view.update_view(camera, delta)
	if _ghost:
		_ghost.update_view(camera, delta)
	var shown: UnitView = _ghost
	if shown == null and battle.active_id != -1:
		shown = player.views.get(battle.active_id)
	if shown:
		var other: UnitView = player.views.get(badges.selected_id)
		if mode == Mode.AIM and picked != NOWHERE and battle.unit_at(picked):
			other = player.views[battle.unit_at(picked).id]
		_terrain.reveal(shown.center(), other.center() if other else shown.center())


# --- Input ------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_handle_mouse(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.device != InputEvent.DEVICE_ID_EMULATION:
			_slide(motion.position, motion.relative)
	else:
		_handle_actions(event)


## Fingers. One drags the view and two zoom it.
func _handle_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		_touches[touch.index] = touch.position
		if _touches.size() == 1:
			_press(touch.position)
		else:
			_is_dragging = true
	else:
		_touches.erase(touch.index)
		if _touches.is_empty():
			_release(touch.position)


func _handle_drag(drag: InputEventScreenDrag) -> void:
	if _touches.size() == 2 and _touches.has(drag.index):
		var fingers: Array[int] = _touches.keys()
		var other: Vector2 = _touches[fingers[0] if fingers[1] == drag.index else fingers[1]]
		var before: float = maxf(1.0, other.distance_to(_touches[drag.index]))
		camera.zoom(before / maxf(1.0, other.distance_to(drag.position)))
	_touches[drag.index] = drag.position
	if _touches.size() == 1:
		_slide(drag.position, drag.relative)


func _handle_mouse(button: InputEventMouseButton) -> void:
	# Godot also turns touches into mouse events, which were already handled.
	if button.device == InputEvent.DEVICE_ID_EMULATION:
		return
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if not button.pressed:
				return
			var is_up: bool = button.button_index == MOUSE_BUTTON_WHEEL_UP
			if button.shift_pressed or button.ctrl_pressed:
				change_altitude(1 if is_up else -1)
			else:
				camera.zoom(0.9 if is_up else 1.1)
		MOUSE_BUTTON_RIGHT:
			if button.pressed:
				cancel()
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_press(button.position)
			else:
				_release(button.position)


func _press(at: Vector2) -> void:
	_press_at = at
	_is_pressed = true
	_is_dragging = false


func _slide(at: Vector2, by: Vector2) -> void:
	if not _is_pressed:
		return
	if _is_dragging or at.distance_to(_press_at) > DRAG_START:
		_is_dragging = true
		camera.pan(by)


func _release(at: Vector2) -> void:
	if _is_pressed and not _is_dragging:
		tap(at)
	_is_pressed = false
	_is_dragging = false


## A press on the battlefield. Units come first when choosing a target, and cells
## come first when choosing where to fly.
func tap(at: Vector2) -> void:
	if mode not in [Mode.MOVE, Mode.AIM]:
		return
	var id: int = unit_under(at)
	var cell: Vector3i = cell_under(at)
	var wants_cell: bool = mode == Mode.MOVE and _reach != null and _reach.can_stop(cell)
	wants_cell = wants_cell and cell != battle.active_unit().cell
	if mode == Mode.AIM and ability.aim == AbilityData.Aim.CELL and id != -1:
		# A press on the highlighted altitude of a large enemy means that part of it.
		wants_cell = cell in battle.units[id].cells() and battle.can_target(
			battle.active_unit(), ability, cell
		)
	if id != -1 and not wants_cell:
		pick_unit(id)
	elif cell != NOWHERE:
		pick_cell(cell)


func unit_under(at: Vector2) -> int:
	var best: int = -1
	var best_distance: float = INF
	for view: UnitView in player.views.values():
		if view.is_gone or not badges.screen_rect(view).has_point(at):
			continue
		var distance: float = camera.camera.global_position.distance_to(view.position)
		if distance < best_distance:
			best = view.unit_id
			best_distance = distance
	return best


## The cell at this point on the screen. While flying or aiming, it is one of the
## highlighted altitude. While walking, it is the highest place there to stand.
func cell_under(at: Vector2) -> Vector3i:
	if mode == Mode.MOVE and _reach != null and not is_flying_shown():
		for y: int in range(battle.grid.size.y - 1, -1, -1):
			var place: Vector3i = _cell_at_altitude(at, y)
			if place != NOWHERE and _reach.can_stop(place) and battle.grid.has_footing(place):
				return place
	return _cell_at_altitude(at, layer)


func _cell_at_altitude(at: Vector2, altitude: int) -> Vector3i:
	var plane := Plane(Vector3.UP, altitude + 0.04)
	var hit: Variant = plane.intersects_ray(
		camera.camera.project_ray_origin(at), camera.camera.project_ray_normal(at)
	)
	if hit == null:
		return NOWHERE
	var point: Vector3 = hit
	var cell := Vector3i(floori(point.x), altitude, floori(point.z))
	return cell if battle.grid.contains(cell) else NOWHERE


func _handle_actions(event: InputEvent) -> void:
	var cursors: Dictionary[StringName, Vector2] = {
		InputActions.CURSOR_LEFT: Vector2.LEFT, InputActions.CURSOR_RIGHT: Vector2.RIGHT,
		InputActions.CURSOR_UP: Vector2.UP, InputActions.CURSOR_DOWN: Vector2.DOWN,
	}
	for action: StringName in cursors:
		if event.is_action_pressed(action, true):
			move_cursor(cursors[action])
			return
	if event.is_action_pressed(InputActions.ALTITUDE_UP, true):
		change_altitude(1)
	elif event.is_action_pressed(InputActions.ALTITUDE_DOWN, true):
		change_altitude(-1)
	elif event.is_action_pressed(InputActions.ROTATE_LEFT):
		_rotate(-1)
	elif event.is_action_pressed(InputActions.ROTATE_RIGHT):
		_rotate(1)
	elif event.is_action_pressed(InputActions.TILT):
		camera.next_tilt()
	elif event.is_action_pressed(InputActions.CONFIRM):
		confirm()
	elif event.is_action_pressed(InputActions.CANCEL):
		cancel()
	elif event.is_action_pressed(InputActions.UNDO):
		undo()
	elif event.is_action_pressed(InputActions.END_TURN):
		end_turn()
	elif event.is_action_pressed(InputActions.NEXT_ABILITY):
		_next_ability()


func _next_ability() -> void:
	if mode not in [Mode.MOVE, Mode.AIM] or not battle.can_act:
		return
	var unit: BattleUnit = battle.active_unit()
	var usable: Array[String] = []
	for id: String in unit.data.ability_ids:
		if battle.ability_problem(unit, Content.ability(id)) == "":
			usable.append(id)
	if not usable.is_empty():
		var index: int = usable.find(ability.id) if ability else -1
		choose_ability(usable[(index + 1) % usable.size()])
