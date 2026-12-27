extends GutTest
## The battles that runs put together.


func test_a_thousand_battles_are_fair_to_start() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var wrong: PackedStringArray = []
	var seen: Dictionary[String, bool] = {}
	for i: int in 1000:
		var area: int = i % 3
		var step: int = random.randi_range(0, 6)
		var kind := random.randi_range(0, 3) as EncounterData.Kind
		var encounter: EncounterData = BattleMaker.pick_encounter(random, kind, area, step)
		seen[encounter.id] = true
		var map: MapData = BattleMaker.build(
			{"encounter": encounter.id, "seed": random.randi(), "area": area, "step": step})
		var problem: String = _problem(map)
		if problem != "":
			wrong.append("%s in area %d: %s" % [encounter.id, area, problem])
	assert_eq("\n".join(wrong.slice(0, 5)), "")
	for encounter: EncounterData in Content.encounters():
		assert_eq(seen.has(encounter.id), not encounter.is_tutorial,
			"%s appears, unless it is part of the tutorial" % encounter.id)


func _problem(map: MapData) -> String:
	if map.player_cells.size() < Content.run_rules().team_size:
		return "too few places for girls"
	if map.helper_cells.size() < Content.run_rules().soldiers_in_battle:
		return "too few places for soldiers"
	if map.enemies.is_empty():
		return "no enemies"
	var team: Array[UnitData] = []
	for id: String in [
		"s3_hero_form_1", "s3_lancer_form_1", "s3_brains_form_1", "s3_brawn_form_1", "s3_heart_form_1",
	]:
		team.append(Content.unit(id))
	var helpers: Array[UnitData] = [Content.unit("soldier_rifle"), Content.unit("soldier_medic")]
	var battle: Battle = Battle.create(map, team, helpers)
	var taken: Dictionary[Vector3i, bool] = {}
	for unit: BattleUnit in battle.units:
		for cell: Vector3i in unit.cells():
			if not battle.grid.contains(cell) or battle.grid.is_solid(cell):
				return "%s stands inside something" % unit.data.id
			if taken.has(cell):
				return "%s stands on someone" % unit.data.id
			taken[cell] = true
	return ""


func test_the_same_plan_gives_the_same_battle() -> void:
	var plan: Dictionary = {"encounter": Content.encounters()[0].id, "seed": 77, "area": 0, "step": 2}
	var team: Array[UnitData] = [Content.unit("s3_hero_form_1")]
	var first: Dictionary = Battle.create(BattleMaker.build(plan), team).to_dict()
	var second: Dictionary = Battle.create(BattleMaker.build(plan), team).to_dict()
	assert_eq(var_to_str(first), var_to_str(second))


func test_the_witch_changes_form_twice() -> void:
	var team: Array[UnitData] = [Content.unit("s3_hero_form_1")]
	var battle: Battle = Battle.create(Content.map("boss_witch"), team)
	battle.begin()
	var witch: BattleUnit = null
	for unit: BattleUnit in battle.units:
		if unit.is_target:
			witch = unit
	var forms: PackedStringArray = [witch.data.id]
	var random := RandomNumberGenerator.new()
	random.seed = 1
	for turn: int in 200:
		if battle.result != Battle.Result.ONGOING or witch.defeated:
			break
		# Keep the girl alive, and wear the witch down a little every turn.
		battle.units[0].hp = battle.units[0].data.max_hp
		battle.units[0].defeated = false
		witch.hp = maxi(1, witch.hp - 40)
		BattleAi.take_turn(battle, random)
		if witch.data.id != forms[-1]:
			forms.append(witch.data.id)
	assert_eq(Array(forms), ["witch_thread", "witch_thread_2", "witch_thread_3"])


## A soldier shoots the marked enemy, but only if he is able to.
func test_soldiers_follow_a_mark_when_they_can() -> void:
	var map := MapData.new()
	map.size = Vector3i(12, 7, 3)
	map.helper_cells = [Vector3i(0, 0, 1)]
	map.objective = BattleObjective.new()
	for cell: Vector3i in [Vector3i(3, 0, 0), Vector3i(5, 0, 2)]:
		var placed := MapUnit.new()
		placed.unit_id = "ghoul_crawler"
		placed.cell = cell
		map.enemies.append(placed)
	var helpers: Array[UnitData] = [Content.unit("soldier_rifle")]
	for marked: int in [-1, 0, 1]:
		for can_reach: bool in [true, false]:
			var battle: Battle = Battle.create(map, [], helpers)
			var foes: Array[BattleUnit] = battle.side_units(Battle.ENEMY)
			# The first one is weaker, so he prefers it when nobody is marked.
			foes[0].hp = 12
			if not can_reach and marked != -1:
				foes[marked].cell = Vector3i(11, 0, 1)
				for i: int in 21:
					@warning_ignore("integer_division")
					battle.grid.set_cell(Vector3i(8, i / 3, i % 3), BattleGrid.Cell.SOLID)
			if marked != -1:
				var mark := BattleUnit.Status.new()
				mark.data = Content.status("marked")
				mark.turns = 3
				foes[marked].statuses.append(mark)
			battle.active_id = battle.side_units(Battle.PLAYER)[0].id
			var target: int = -1
			for command: Dictionary in BattleAi.intent(battle, battle.active_id):
				if command["type"] == "ability":
					target = battle.unit_at(command["target"] as Vector3i).id
			var expected: int = foes[maxi(marked, 0)].id
			if marked != -1 and not can_reach:
				expected = foes[1 - marked].id
			assert_eq(target, expected, "marked %d, in reach %s" % [marked, can_reach])
