class_name EventPlayer
extends Node
## Animates battle events one after another.

signal banner_requested(text: String)
signal cut_in_requested(unit: UnitData, ability: AbilityData)

const FLY_SPEED: float = 9.0

## 1 is normal. Larger is faster.
var speed: float = 1.0
var battle: Battle
var views: Dictionary[int, UnitView] = {}
var terrain: TerrainView
var camera: CameraRig
var area: CellOverlay
## Cells that a winding-up attack will strike.
var warning: CellOverlay
var words: Control


func play(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		await _play_one(event)


## Adds a view for a unit that has none yet, such as a summoned one.
func add_view(unit: BattleUnit) -> UnitView:
	var view := UnitView.new()
	view.setup(unit)
	view.position = UnitView.place(unit.cell, unit.data.body)
	add_child(view)
	views[unit.id] = view
	view.update_ground(battle.grid)
	return view


## Makes every view match the rules exactly.
func sync() -> void:
	for unit: BattleUnit in battle.units:
		var view: UnitView = views[unit.id] if views.has(unit.id) else add_view(unit)
		view.position = UnitView.place(unit.cell, unit.data.body)
		view.facing = unit.facing
		view.hp = unit.hp
		view.shield = unit.shield
		view.is_gone = unit.defeated
		view.visible = not unit.defeated
		view.set_pose("")
		view.update_ground(battle.grid)
	terrain.refresh(battle.grid)
	var cells: Array[Vector3i] = []
	for unit: BattleUnit in battle.units:
		if not unit.charging.is_empty():
			cells.append_array(unit.charging["cells"] as Array)
	_show_warning(cells)


func _show_warning(cells: Array) -> void:
	var marks: Dictionary[Vector3i, Array] = {}
	for cell: Vector3i in cells:
		if not battle.grid.is_solid(cell):
			marks[cell] = [BattleColors.WARNING, CellOverlay.Pattern.CROSS]
	warning.show_marks(marks)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / speed).timeout


func _play_one(event: Dictionary) -> void:
	var view: UnitView = views.get(event.get("unit", -1))
	match event["type"]:
		"turn_started":
			camera.look_at_unit(view.center())
			await _wait(0.25)
		"round_started":
			banner_requested.emit(tr("UI_ROUND").format({"round": event["round"]}))
		"moved":
			view.facing = event["facing"]
			await _travel(view, event["path"], FLY_SPEED)
		"leaped":
			await _travel(view, event["path"], FLY_SPEED * 2.5)
		"warped":
			view.flash(Color(1.6, 1.6, 2.2), 0.3)
			await _wait(0.12)
			await _travel(view, event["path"], 80.0)
		"pushed":
			await _travel(view, event["path"], FLY_SPEED * 2.0)
		"fell":
			await _travel(view, event["path"], FLY_SPEED * 2.2)
		"glided_down":
			_float_text(view, tr("UI_GLIDE"), BattleColors.MANA, 20)
			await _travel(view, event["path"], FLY_SPEED)
		"winding_up":
			view.facing = event["facing"]
			view.flash(Color(2.2, 1.1, 1.1), 0.8)
			var charged_id: String = event["ability"]
			banner_requested.emit(tr(Content.ability(charged_id).name_key))
			_show_warning(event["cells"] as Array)
			await _wait(0.9)
		"ability_used":
			warning.clear()
			await _show_ability(view, event)
		"ability_finished":
			view.set_pose("")
			area.clear()
		"passive_used":
			var passive_id: String = event["passive"]
			_float_text(view, tr(Content.passive(passive_id).name_key), BattleColors.EX, 17)
		"follow_up":
			var status_id: String = event["status"]
			_float_text(view, tr(Content.status(status_id).name_key), BattleColors.EX, 24)
			view.set_pose("attack")
			await _wait(0.35)
			view.set_pose("")
		"damaged":
			await _show_damage(view, event)
		"healed":
			view.hp = event["hp"]
			if event["amount"] > 0:
				view.flash(Color(1.2, 1.7, 1.3), 0.4)
				_float_text(view, "+%d" % event["amount"], BattleColors.HEAL, 30)
				await _wait(0.25)
		"shielded":
			view.shield = event["shield"]
			_float_text(view, tr("UI_SHIELD"), BattleColors.SHIELD, 20)
			await _wait(0.15)
		"status_added":
			var status: StatusData = Content.status(event["status"] as String)
			_float_text(
				view, tr(status.name_key), BattleColors.HEAL if status.helpful else BattleColors.DANGER, 20
			)
			await _wait(0.2)
		"nullified":
			_float_text(view, tr("UI_NULLIFIED"), BattleColors.SHIELD, 26)
			await _wait(0.3)
		"push_resisted":
			_float_text(view, tr("UI_TOO_HEAVY"), Color.WHITE, 18)
		"turn_shifted":
			var is_delay: bool = event["shift"] == EffectData.Shift.DELAY
			_float_text(
				view, tr("UI_TURN_LATER" if is_delay else "UI_TURN_SOONER"),
				BattleColors.DANGER if is_delay else BattleColors.EX, 20
			)
			await _wait(0.2)
		"turn_lost":
			_float_text(view, tr("UI_TURN_LOST"), BattleColors.DANGER, 22)
			await _wait(0.4)
		"defeated":
			await _show_defeat(view)
		"revived", "rewound":
			view.hp = event["hp"]
			view.shield = event.get("shield", 0)
			var cell: Vector3i = event["cell"]
			view.is_gone = false
			view.visible = true
			view.scale = Vector3.ONE
			view.flash(Color(2.0, 1.9, 1.5), 0.7)
			await _travel(view, [Vector3i(view.position.floor()), cell], 30.0)
			if event["type"] == "revived":
				_float_text(view, tr("UI_REVIVED"), BattleColors.HEAL, 24)
				await _wait(0.4)
		"phase_changed":
			view.data = battle.units[view.unit_id].data
			view.flash(Color(3.0, 1.4, 2.4), 1.0)
			banner_requested.emit(tr("UI_PHASE").format({"name": tr(event["name"] as String)}))
			warning.clear()
			await _wait(1.2)
		"summoned":
			var unit_id: int = event["unit"]
			var summoned: UnitView = add_view(battle.units[unit_id])
			summoned.position = UnitView.place(event["cell"] as Vector3i, summoned.data.body)
			await _wait(0.3)
		"terrain_changed":
			terrain.refresh(battle.grid)


func _travel(view: UnitView, path: Array, cells_per_second: float) -> void:
	for step: Vector3i in path:
		var goal: Vector3 = UnitView.place(step, view.data.body)
		var time: float = view.position.distance_to(goal) / cells_per_second / speed
		if time < 0.001:
			continue
		var tween: Tween = create_tween()
		tween.tween_property(view, "position", goal, time)
		tween.parallel().tween_callback(view.update_ground.bind(battle.grid))
		camera.look_at_unit(goal)
		await tween.finished
		view.update_ground(battle.grid)


func _show_ability(view: UnitView, event: Dictionary) -> void:
	var ability: AbilityData = Content.ability(event["ability"] as String)
	view.facing = event["facing"]
	if ability.is_ex:
		cut_in_requested.emit(view.data, ability)
		await _wait(1.5)
	else:
		banner_requested.emit(tr(ability.name_key))
	var marks: Dictionary[Vector3i, Array] = {}
	for cell: Vector3i in event["cells"]:
		marks[cell] = [BattleColors.side(view.side), CellOverlay.Pattern.PLAIN]
	area.show_marks(marks)
	view.set_pose("attack")
	var home: Vector3 = view.position
	if ability.is_hostile():
		var lunge: Tween = create_tween()
		lunge.tween_property(view, "position", home + Vector3(view.facing) * 0.35, 0.12 / speed)
		lunge.tween_property(view, "position", home, 0.18 / speed)
	await _wait(0.45)


func _show_damage(view: UnitView, event: Dictionary) -> void:
	view.hp = event["hp"]
	view.shield = event["shield"]
	view.set_pose("hit")
	view.flash(Color(3.0, 1.6, 1.6), 0.35)
	var shown: String = "%d" % event["amount"]
	if event.get("cover", false):
		shown += " " + tr("UI_COVER")
	if event.get("weak_spot", false):
		shown += " " + tr("UI_WEAK_SPOT")
	if event.get("dive", false):
		shown += " " + tr("UI_DIVE")
	if event["cause"] in ["impact", "fall"]:
		shown += " " + tr("UI_IMPACT")
	_float_text(view, shown, Color("fff2c4"), 32)
	var shake: Tween = create_tween()
	var home: Vector3 = view.position
	for i: int in 4:
		shake.tween_property(view, "position", home + Vector3(0.07 * (1 - i % 2 * 2), 0.0, 0.0), 0.035 / speed)
	shake.tween_property(view, "position", home, 0.03 / speed)
	await _wait(0.38)
	view.set_pose("")


func _show_defeat(view: UnitView) -> void:
	var is_girl: bool = view.data.family == UnitData.Family.MAGICAL_GIRL
	_float_text(view, tr("UI_TRANSFORMATION_BROKEN" if is_girl else "UI_DEFEATED"), Color.WHITE, 26)
	view.hp = 0
	view.flash(Color(4.0, 4.0, 4.0), 0.6)
	var tween: Tween = create_tween()
	tween.tween_interval(0.25 / speed)
	tween.tween_property(view, "scale", Vector3(0.01, 1.4, 0.01), 0.3 / speed)
	await tween.finished
	view.scale = Vector3.ONE
	view.visible = false
	view.is_gone = true


## Text that rises from a unit and fades.
func _float_text(view: UnitView, text: String, color: Color, size: int) -> void:
	var label: Label = GameTheme.label(text, size, true, color)
	label.add_theme_color_override("font_outline_color", Color("2b1a45"))
	label.add_theme_constant_override("outline_size", 9)
	words.add_child(label)
	# Several texts on one unit stack upwards.
	var above: int = 0
	for other: Node in words.get_children():
		if other != label and other.get_meta("unit", -1) == view.unit_id:
			above += 1
	label.set_meta("unit", view.unit_id)
	var at: Vector2 = camera.camera.unproject_position(view.head())
	label.position = at - Vector2(label.get_minimum_size().x / 2.0, 62.0 + above * 30.0)
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 34.0, 0.9 / speed)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.35 / speed).set_delay(0.6 / speed)
	tween.tween_callback(label.queue_free)
