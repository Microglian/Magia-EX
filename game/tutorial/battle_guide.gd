class_name BattleGuide
extends Node
## Explains the battles of the tutorial run. It works out from the step and from what
## has been chosen so far which button or cell to press next.

## Where the coach's window stands: beside the turn order, below the objective.
const PLACE := Vector2(172, 84)
## Things on the battlefield are moved into this part of the screen.
const CLEAR := Rect2(230, 280, 760, 210)

var scene: BattleScene
var coach := Coach.new()

var _shown: TutorialData.Step
var _looked_at: Vector3 = Vector3.INF


func _ready() -> void:
	add_child(coach)
	coach.place = PLACE
	coach.find_target = _find_target
	coach.next_pressed.connect(func() -> void:
		_run().finish_step(_run().section())
		RunSession.save())
	coach.end_pressed.connect(func() -> void:
		RunSession.finish()
		scene.leave())


func _run() -> TutorialRun:
	return RunSession.run as TutorialRun


## Whether the command may be used now. If not, points out what to do instead.
func accepts(command: Dictionary) -> bool:
	if not _run().allows(command):
		coach.insist()
		return false
	return true


func _process(_delta: float) -> void:
	var is_choosing: bool = scene.mode in [BattleScene.Mode.MOVE, BattleScene.Mode.AIM]
	var step: TutorialData.Step = _run().battle_step() if is_choosing and _run() else null
	if step and step.task == "inspect" and _is_inspected(step.wanted):
		_run().finish_step(_run().section())
		RunSession.save()
		step = _run().battle_step()
	if step == null:
		coach.visible = false
		if is_choosing:
			scene.camera.is_lowered = false
		_shown = null
	elif step != _shown:
		_shown = step
		scene.camera.is_lowered = true
		_looked_at = Vector3.INF
		coach.show_step(step)


func _is_inspected(unit_id: String) -> bool:
	var id: int = scene.badges.selected_id
	return id != -1 and scene.battle.units[id].data.id == unit_id


## The next thing to press for this step.
func _find_target() -> PackedVector2Array:
	var hud: BattleHud = scene.hud
	if _shown == null or scene.battle.active_id == -1:
		return []
	match _shown.task:
		"move":
			return _for_move(_shown.cell)
		"ability":
			return _for_ability()
		"wait":
			return Coach.around([hud.part("end_turn")])
		"inspect":
			var wanted: BattleUnit = _unit(_shown.wanted)
			return Coach.around([hud.turn_card(wanted.id)]) if wanted else PackedVector2Array()
	if _shown.point.begins_with("unit "):
		var unit: BattleUnit = _unit(_shown.point.get_slice(" ", 1))
		return _around_unit(unit) if unit else PackedVector2Array()
	return Coach.around([hud.part(_shown.point)]) if _shown.point != "" else PackedVector2Array()


func _for_move(cell: Vector3i) -> PackedVector2Array:
	var hud: BattleHud = scene.hud
	if scene.mode == BattleScene.Mode.AIM:
		return Coach.around([hud.part("move")])
	if scene.picked == cell:
		return Coach.around([hud.part("confirm")])
	# A place to land on can be pressed directly. A place in the air needs its altitude.
	if not scene.battle.grid.has_footing(cell):
		if not scene.is_flying_shown():
			return Coach.around([hud.part("fly")])
		if scene.layer != cell.y:
			return Coach.around([hud.part("up" if scene.layer < cell.y else "down")])
	return _around_cell(cell)


func _for_ability() -> PackedVector2Array:
	var hud: BattleHud = scene.hud
	if scene.ability == null or scene.ability.id != _shown.wanted:
		return Coach.around([hud.ability_button(_shown.wanted)])
	if scene.picked != BattleScene.NOWHERE:
		var aimed: BattleUnit = scene.battle.unit_at(scene.picked)
		if _shown.target == "" or (aimed and aimed.data.id == _shown.target):
			return Coach.around([hud.part("confirm")])
	var wanted: BattleUnit = _unit(_shown.target)
	return _around_unit(wanted) if wanted else PackedVector2Array()


## The nearest unit of this kind, and one that can be aimed at if possible.
func _unit(unit_id: String) -> BattleUnit:
	var best: BattleUnit = null
	var best_distance: int = 0
	for unit: BattleUnit in scene.battle.units:
		if unit.defeated or unit.data.id != unit_id:
			continue
		var distance: int = unit.distance_to(scene.battle.active_unit())
		if best == null or distance < best_distance:
			best = unit
			best_distance = distance
	return best


func _around_unit(unit: BattleUnit) -> PackedVector2Array:
	var view: UnitView = scene.player.views[unit.id]
	_look_at(view.center())
	return Coach.corners(scene.badges.screen_rect(view))


func _around_cell(cell: Vector3i) -> PackedVector2Array:
	var corner := Vector3(cell) + Vector3(0.0, 0.04, 0.0)
	_look_at(corner + Vector3(0.5, 0.0, 0.5))
	var points: PackedVector2Array = []
	for side: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3(1, 0, 1), Vector3.BACK]:
		points.append(scene.camera.camera.unproject_position(corner + side))
	return points


## Moves the view once for each new target, so that the player can still look around.
func _look_at(at: Vector3) -> void:
	if at.is_equal_approx(_looked_at):
		return
	_looked_at = at
	if not CLEAR.has_point(scene.camera.camera.unproject_position(at)):
		scene.camera.look(at)
