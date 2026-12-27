extends GutTest
## Plays the tutorial without graphics, doing exactly what each step asks for.

const TURN_LIMIT: int = 200

var run: TutorialRun
var _shown: Dictionary[String, int] = {}


func before_each() -> void:
	run = TutorialRun.begin()
	_shown.clear()


func _finish_current(overlay: String = "") -> void:
	var name: String = run.section(overlay)
	run.finish_step(name)
	_shown[name] = _shown.get(name, 0) + 1


## Does the steps of the battle, and lets the computer choose when the player is free.
func _fight() -> void:
	var battle: Battle = run.battle
	battle.begin()
	for i: int in TURN_LIMIT:
		if battle.result != Battle.Result.ONGOING:
			break
		if not battle.active_unit().controlled:
			BattleAi.take_turn(battle)
			continue
		var step: TutorialData.Step = run.battle_step()
		if step == null or step.is_free:
			for command: Dictionary in BattleAi.plan(battle) + [{"type": "wait"}] as Array[Dictionary]:
				var id: int = battle.active_id
				battle.execute(command)
				run.note_command(command, step)
				if battle.active_id != id or battle.result != Battle.Result.ONGOING or run.battle_step():
					break
			continue
		if step.task in ["next", "inspect"]:
			assert_false(run.allows({"type": "wait"}), "nothing else can be done during \"%s\"" % step.text)
			_finish_current()
			continue
		var command: Dictionary = _command_for(step)
		assert_true(run.allows(command))
		_shown[run.section()] = _shown.get(run.section(), 0) + 1
		battle.execute(command)
		run.note_command(command, step)
		assert_eq(battle.last_error, "", "\"%s\" can be done" % step.instruction)
		if battle.last_error != "":
			return


func _command_for(step: TutorialData.Step) -> Dictionary:
	match step.task:
		"move":
			return {"type": "move", "to": step.cell}
		"ability":
			var target: Vector3i = run.battle.active_unit().cell
			for unit: BattleUnit in run.battle.units:
				if unit.data.id == step.target and not unit.defeated:
					if run.battle.can_target(run.battle.active_unit(), Content.ability(step.wanted), unit.cell):
						target = unit.cell
			return {"type": "ability", "id": step.wanted, "target": target, "direction": Vector3i.UP}
	return {"type": "wait"}


func _names() -> Array:
	return run.members.map(func(member: RunMember) -> String: return member.unit_id)


func test_every_step_can_be_done_and_the_run_is_won() -> void:
	assert_eq(_names(), ["s2_lead_form_1", "s2_tsundere_form_1", "s2_airhead_form_1"])
	for i: int in 60:
		if run.is_over():
			break
		var saved: String = var_to_str(run.to_dict())
		assert_eq(var_to_str(TutorialRun.from_dict(str_to_var(saved) as Dictionary).to_dict()), saved)
		match run.phase:
			Run.Phase.MAP:
				if run.step() < 3:
					assert_false(run.can_pull(), "the gacha is not explained yet")
				elif run.step() == 3:
					assert_gte(run.tickets, 10)
					run.pull(10)
					assert_eq(_names().back(), "s2_kuudere_form_1", "Mio joins")
				run.go_to(run.open_nodes()[-1])
			Run.Phase.DEPLOY:
				assert_eq(run.team_problem([0]), "ERROR_TUTORIAL_TEAM")
				run.start_battle(run.suggested_team())
				var name: String = run.section()
				_fight()
				gut.p("%s: %d rounds, HP %s" % [name, run.battle.timeline.round_number(),
					run.battle.units.slice(0, run.members.size()).map(func(unit: BattleUnit) -> int: return unit.hp)])
				assert_eq(run.battle.result, Battle.Result.WON, name)
				assert_eq(_shown.get(name, 0) + run.data().steps(name).filter(
					func(step: TutorialData.Step) -> bool: return step.is_free).size(),
					run.data().steps(name).size(), "every step of %s is shown" % name)
				run.finish_battle()
			Run.Phase.REWARD:
				run.take_reward(0)
			Run.Phase.EVENT:
				run.choose(0)
				run.leave()
			Run.Phase.CAMP:
				run.rest()
			Run.Phase.SHOP:
				assert_true(run.can_buy(0))
				run.leave()
	assert_eq(run.phase, Run.Phase.WON)
	assert_eq(run.members.size(), 4)


func test_a_lost_battle_can_be_tried_again() -> void:
	run.go_to(0)
	run.start_battle([2, 0, 1])
	assert_eq(run.battle.units[0].data.id, "s2_lead_form_1", "everyone has her own starting place")
	run.battle.begin()
	run.finish_step(run.section())
	run.battle.result = Battle.Result.LOST
	run.finish_battle()
	assert_eq(run.phase, Run.Phase.DEPLOY)
	assert_eq(run.section(), "retry")
	assert_eq(run.progress.get("battle tutorial_walk", 0), 0, "the lesson starts again")
	_finish_current()
	assert_eq(run.section(), "deploy tutorial_walk")


func test_taking_back_a_move_takes_back_its_step() -> void:
	run.go_to(0)
	run.start_battle([0, 1, 2])
	run.battle.begin()
	for i: int in 2:
		_finish_current()
	var move: Dictionary = {"type": "move", "to": run.battle_step().cell}
	assert_false(run.allows({"type": "move", "to": Vector3i.ZERO}))
	run.battle.execute(move)
	run.note_command(move, run.battle_step())
	assert_eq(run.battle_step().task, "ability")
	run.battle.undo_move()
	run.note_undo()
	assert_eq(run.battle_step().task, "move")


func test_other_runs_never_meet_the_tutorial() -> void:
	for encounter: EncounterData in Content.encounters():
		assert_eq(encounter.is_tutorial, encounter.id.begins_with("tutorial_"))
		if encounter.is_tutorial:
			assert_true(encounter.areas.is_empty())


func test_mistakes_in_the_file_are_noticed() -> void:
	var data: TutorialData = TutorialData.parse("t", "lead: nobody\nfood: 3\n---\n[a]\ns2_lead | Hm.\ndo dance\ndo move 1\n")
	assert_eq(data.problems.size(), 3)
	assert_string_contains("\n".join(ContentValidator.tutorial_problems(data)), "nobody")
