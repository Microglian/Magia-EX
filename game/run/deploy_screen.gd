class_name DeployScreen
extends RunScreen
## Choosing who fights in the next battle.

var team: PackedInt32Array = []

var _girls := GridContainer.new()
var _foes: Control
var _start: Button
var _problem: Label


func find_parts(id: String) -> Array[Control]:
	match id:
		"start":
			return [_start]
		"enemies":
			return [_foes]
	return []



func build() -> void:
	var encounter: EncounterData = run.encounter()
	var map: MapData = BattleMaker.build(run.plan)
	heading(tr("ENCOUNTER_%s" % EncounterData.Kind.find_key(encounter.kind)), tr(map.name_key))
	team = run.suggested_team()

	var sides: HBoxContainer = RunWidgets.row(16)
	sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(sides)
	var ours: VBoxContainer = RunWidgets.column()
	ours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ours.add_child(GameTheme.label(tr("DEPLOY_CHOOSE").format({"most": Content.run_rules().team_size}), 18, true))
	_girls.columns = 3
	_girls.add_theme_constant_override("h_separation", 8)
	_girls.add_theme_constant_override("v_separation", 8)
	ours.add_child(RunWidgets.scroll(_girls))
	if not run.soldiers.is_empty():
		ours.add_child(_soldiers())
	var ours_panel: PanelContainer = RunWidgets.panel(ours)
	ours_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sides.add_child(ours_panel)
	_foes = _enemies(map, encounter)
	sides.add_child(_foes)

	_problem = GameTheme.label("", 16, true, BattleColors.DANGER)
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_problem)
	_start = RunWidgets.main_button(tr("DEPLOY_START"), start)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_start)
	_show_team()


func _show_team() -> void:
	RunWidgets.clear(_girls)
	for i: int in run.members.size():
		var card: Button = RunWidgets.member_card(run.members[i], toggle.bind(i), 258)
		card.toggle_mode = true
		card.set_pressed_no_signal(i in team)
		card.disabled = not run.members[i].is_ready()
		if i in team:
			card.modulate = Color.WHITE
			var mark: Label = GameTheme.label("✓", 24, true, Color("ffe27a"))
			mark.position = Vector2(228, 0)
			card.add_child(mark)
		elif run.members[i].is_ready():
			card.modulate = Color(0.72, 0.72, 0.8)
		_girls.add_child(card)
	var problem: String = run.team_problem(team)
	_problem.text = tr(problem) if problem != "" else ""
	_start.disabled = problem != ""


func toggle(index: int) -> void:
	var place: int = team.find(index)
	if place != -1:
		team.remove_at(place)
	else:
		team.append(index)
	_show_team()


func _soldiers() -> Control:
	var line: HBoxContainer = RunWidgets.row(6)
	line.add_child(GameTheme.label(tr("DEPLOY_SOLDIERS"), 15, true))
	for i: int in run.soldiers.size():
		var face: TextureRect = RunWidgets.face(run.soldiers[i].data(), 44)
		face.modulate.a = 1.0 if i < Content.run_rules().soldiers_in_battle else 0.35
		line.add_child(face)
	return line


func _enemies(map: MapData, encounter: EncounterData) -> Control:
	var list: VBoxContainer = RunWidgets.column(6)
	list.add_child(GameTheme.label(tr("DEPLOY_ENEMIES"), 18, true))
	var amounts: Dictionary[String, int] = {}
	for placed: MapUnit in map.enemies:
		amounts[placed.unit_id] = amounts.get(placed.unit_id, 0) + 1
	for id: String in amounts:
		var unit: UnitData = Content.unit(id)
		var line: HBoxContainer = RunWidgets.row(10)
		line.add_child(RunWidgets.face(unit, 58))
		line.add_child(RunWidgets.wrapped("%s ×%d\n%s" % [
			tr(unit.name_key), amounts[id], tr("ELEMENT_%s" % UnitData.Element.find_key(unit.element)),
		], 16, 190))
		list.add_child(line)
	if encounter.civilians > 0:
		list.add_child(RunWidgets.wrapped(
			tr("DEPLOY_CIVILIANS").format({"count": encounter.civilians}), 16, 250, Color("ffd9a8")))
	return RunWidgets.panel(RunWidgets.scroll(list), BattleColors.FOE)


func start() -> void:
	if run.start_battle(team):
		changed.emit()
