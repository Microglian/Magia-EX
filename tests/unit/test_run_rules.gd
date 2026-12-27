extends GutTest
## The rules of a run, apart from its battles.


func _run(lead: String = "s3_hero", seed_value: int = 5) -> Run:
	return Run.start(Content.protagonist(lead), seed_value)


func test_the_starting_team_is_always_the_lead_and_two_schoolmates() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	for lead: ProtagonistData in Content.protagonists():
		var seen: Dictionary[String, bool] = {}
		var wrong: int = 0
		for i: int in 10000:
			var team: PackedStringArray = Run.starting_team(lead, random)
			var characters: Dictionary[String, bool] = {}
			for id: String in team:
				characters[Content.unit(id).character_id] = true
				seen[id] = true
				if Content.unit(id).school != lead.school:
					wrong += 1
			if team.size() != 3 or team[0] != lead.unit_id or characters.size() != 3:
				wrong += 1
		assert_eq(wrong, 0, lead.id)
		assert_eq(seen.size(), 5, "every schoolmate of %s can come" % lead.id)


func test_ten_thousand_maps_follow_the_rules() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2
	var steps: int = Content.run_rules().steps
	var wrong: PackedStringArray = []
	for i: int in 10000:
		wrong.append_array(RunMap.generate(random, steps).problems(steps))
	assert_eq("\n".join(wrong.slice(0, 5)), "")


func test_gacha_rates_match_the_table() -> void:
	var table: GachaTable = Content.gacha_table(Run.TABLE)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var counts: Dictionary[int, int] = {}
	for i: int in 1_000_000:
		var rarity: int = Gacha.roll_rarity(table, random, 0)
		counts[rarity] = counts.get(rarity, 0) + 1
	for rarity: int in table.rates:
		assert_almost_eq(counts[rarity] / 1000.0, float(table.rates[rarity]), 2.0, "%d stars" % rarity)


func test_a_girl_always_comes_in_time() -> void:
	var run: Run = _run()
	var within: int = Content.gacha_table(Run.TABLE).girl_within
	run.tickets = 5000
	var without: int = 0
	var longest: int = 0
	for result: Dictionary in run.pull(5000):
		without = 0 if result["kind"] == "girl" else without + 1
		longest = maxi(longest, without)
	assert_lt(longest, within)
	assert_eq(run.tickets, 0)
	assert_eq(run.pull(1).size(), 0, "no tickets, no pull")


func test_schoolmates_are_likelier() -> void:
	for lead: ProtagonistData in Content.protagonists():
		var weights: Dictionary[String, int] = Gacha.girls(4, lead)
		for id: String in weights:
			var is_own: bool = Content.unit(id).school == lead.school
			assert_eq(weights[id], lead.schoolmate_weight if is_own else 1)


func test_a_duplicate_gives_a_constellation_and_brings_her_back() -> void:
	var run: Run = _run()
	var girl: RunMember = run.members[1]
	var attack: int = girl.data().attack
	girl.retired = true
	girl.hp = 0
	assert_false(run.recruit(girl.unit_id))
	assert_eq(run.members.size(), 3)
	assert_eq(girl.constellation, 1)
	assert_gt(girl.data().attack, attack)
	assert_true(girl.is_ready())
	assert_eq(girl.hp, girl.max_hp())


func test_equipment_can_be_worn_swapped_and_taken_off() -> void:
	var run: Run = _run()
	var girl: RunMember = run.members[0]
	run.items.clear()
	run.add_item("meteor_blade")
	run.add_item("omamori_health")
	var attack: int = girl.data().attack
	assert_true(run.equip(girl, 0, "meteor_blade"))
	assert_gt(girl.data().attack, attack)
	assert_false(run.items.has("meteor_blade"))
	assert_true(run.equip(girl, 0, "omamori_health"))
	assert_eq(girl.data().attack, attack)
	assert_true(run.items.has("meteor_blade"))
	assert_eq(girl.hp, girl.max_hp(), "she is not hurt by getting a higher maximum")
	assert_true(run.equip(girl, 0, ""))
	assert_eq(girl.max_hp(), girl.base().max_hp)
	assert_false(run.equip(girl, 0, "yakuzen"), "an item she does not have")


func test_every_item_works() -> void:
	for item: ItemData in Content.items():
		var run: Run = _run()
		run.items.clear()
		run.add_item(item.id)
		var girl: RunMember = run.members[1]
		if item.is_equipment:
			var before: String = var_to_str(girl.loadout())
			assert_true(run.equip(girl, 0, item.id), item.id)
			assert_ne(var_to_str(girl.loadout()), before, "%s changes something" % item.id)
			girl.data()
		else:
			girl.retired = item.is_for_retired()
			assert_false(run.use_item(item.id, girl).is_empty(), item.id)
			assert_false(run.items.has(item.id), "%s is used up" % item.id)
			assert_true(girl.is_ready(), item.id)
		assert_ne(RunText.item(item), "", "%s has a description" % item.id)
		assert_false("RESULT_" in RunText.item(item) or "{" in RunText.item(item), RunText.item(item))


func test_every_choice_of_every_event_works() -> void:
	for event: EventData in Content.events():
		for i: int in event.choices.size():
			var run: Run = _run(event.leads[0] if not event.leads.is_empty() else "s3_hero")
			for unit: UnitData in Content.units():
				if unit.school != "" and unit.character_id not in run.members.map(
						func(member: RunMember) -> String: return member.base().character_id):
					run.members.append(RunMember.create(unit.id))
			run.money = 1000
			run.phase = Run.Phase.EVENT
			run.event_id = event.id
			var place: String = "%s, choice %d" % [event.id, i + 1]
			assert_true(run.choose(i, run.members[1]), place)
			for line: String in event.choices[i].results:
				var words: String = RunText.preview(line)
				assert_false(words.is_empty() or "{" in words or "RESULT_" in words, "%s: %s" % [place, words])
			for happened: Dictionary in run.happened:
				var words: String = RunText.happened(happened)
				assert_false("{" in words or "RESULT_" in words, "%s: %s" % [place, words])
			assert_true(run.leave(), place)
			assert_true(run.phase in [Run.Phase.MAP, Run.Phase.DEPLOY], place)


func test_every_event_has_a_choice_that_is_always_open() -> void:
	for event: EventData in Content.events():
		assert_true(event.choices.any(func(choice: EventData.Choice) -> bool:
			return choice.cost == 0 and (choice.needs == "" or choice.needs in event.needs)), event.id)


func test_camp_gives_one_thing() -> void:
	var run: Run = _run()
	run.phase = Run.Phase.CAMP
	run.members[0].hp = 10
	assert_true(run.rest())
	assert_gt(run.members[0].hp, 10)
	assert_false(run.rest(), "only once")
	run.phase = Run.Phase.CAMP
	var attack: int = run.members[0].data().attack
	assert_true(run.train(run.members[0]))
	assert_gt(run.members[0].data().attack, attack)


func test_the_shop_takes_money_and_can_bring_a_girl_back() -> void:
	var run: Run = _run()
	run._fill_shop()
	run.phase = Run.Phase.SHOP
	run.money = 0
	for i: int in run.stock.size():
		assert_false(run.can_buy(i))
	run.money = 1000
	var revive: int = run.stock.size() - 1
	assert_false(run.can_buy(revive), "nobody is defeated")
	run.members[2].retired = true
	assert_true(run.buy(revive, run.members[2]))
	assert_true(run.members[2].is_ready())
	assert_eq(run.money, 1000 - Content.run_rules().revive_price)
	assert_true(run.buy(0))
	assert_false(run.can_buy(0), "sold out")


func test_who_can_be_sent_into_battle() -> void:
	var run: Run = _run()
	assert_eq(run.team_problem([]), "ERROR_NOBODY")
	run.members[1].retired = true
	assert_eq(run.team_problem([0, 1]), "ERROR_RETIRED")
	assert_false(1 in run.suggested_team())
	# The same character twice, as if in two transformations.
	run.members.append(RunMember.create(run.members[0].unit_id))
	assert_eq(run.team_problem([0, 3]), "ERROR_SAME_CHARACTER")
	for i: int in 6:
		run.members.append(run.members[2])
	assert_eq(run.team_problem([0, 2, 4, 5, 6, 7]), "ERROR_TOO_MANY")


func test_defeated_girls_are_out_and_defeated_soldiers_are_gone() -> void:
	var run: Run = _run()
	run.soldiers.append(RunMember.create("soldier_rifle"))
	run.go_to(run.open_nodes()[0])
	assert_eq(run.phase, Run.Phase.DEPLOY)
	assert_true(run.start_battle(run.suggested_team()))
	run.battle.units[1].hp = 0
	run.battle.units[1].defeated = true
	run.battle.units[3].defeated = true
	run.battle.result = Battle.Result.WON
	var retired: RunMember = run.members[run.deployed[1]]
	assert_true(run.finish_battle())
	assert_true(retired.retired)
	assert_eq(run.soldiers.size(), 0)
	assert_eq(run.phase, Run.Phase.REWARD)
	assert_gt(run.reward["tickets"] as int, 0)
	var choice: String = run.reward["choices"][0]
	var had: int = run.items.get(choice, 0)
	assert_true(run.take_reward(0))
	assert_eq(run.items[choice], had + 1)
	assert_eq(run.phase, Run.Phase.MAP)


func test_a_lost_battle_ends_the_run() -> void:
	var run: Run = _run()
	run.go_to(run.open_nodes()[0])
	run.start_battle(run.suggested_team())
	run.battle.result = Battle.Result.LOST
	run.finish_battle()
	assert_eq(run.phase, Run.Phase.LOST)
	assert_true(run.is_over())
