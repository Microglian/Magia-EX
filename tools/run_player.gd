class_name RunPlayer
extends RefCounted
## Plays whole runs by itself, for tests and for measuring balance. It makes simple,
## sensible choices, and the battles are played by BattleAi.

const TURN_LIMIT: int = 500

var run: Run
var random := RandomNumberGenerator.new()
## Called after every step, for checks. It gets the run.
var after_step: Callable = Callable()
## One line for each battle, for reports.
var battles: Array[Dictionary] = []


func _init(new_run: Run, seed_value: int) -> void:
	run = new_run
	random.seed = seed_value


func play() -> void:
	for i: int in 1000:
		if run.is_over():
			return
		step()
		if after_step.is_valid():
			after_step.call(run)


func step() -> void:
	match run.phase:
		Run.Phase.MAP:
			_prepare()
			var options: PackedInt32Array = run.open_nodes()
			run.go_to(options[random.randi() % options.size()])
		Run.Phase.DEPLOY:
			_prepare()
			run.start_battle(run.suggested_team())
		Run.Phase.BATTLE:
			_fight()
		Run.Phase.REWARD:
			var choices: Array = run.reward["choices"]
			run.take_reward(random.randi() % choices.size())
		Run.Phase.EVENT:
			_choose()
		Run.Phase.CAMP:
			var hurt: float = 0.0
			for member: RunMember in run.ready_members():
				hurt += 1.0 - float(member.hp) / member.max_hp()
			if hurt / run.ready_members().size() > 0.2:
				run.rest()
			else:
				run.train(run.ready_members()[0])
		Run.Phase.SHOP:
			_prepare()
			_shop()


## Pulls, puts on equipment and uses what is in the bag.
func _prepare() -> void:
	while run.tickets > 0 and run.can_pull():
		run.pull(1)
	for item_id: String in run.items.keys():
		var item: ItemData = Content.item(item_id)
		while run.items.has(item_id):
			if item.is_equipment:
				if not _wear(item):
					break
			elif not _use(item):
				break


func _wear(item: ItemData) -> bool:
	for rarity_worn: int in [0, 1, 2]:
		for member: RunMember in run.ready_members():
			for slot: int in RunMember.GEAR_SLOTS:
				var worn: String = member.gear[slot]
				var worn_rarity: int = Content.item(worn).rarity if worn != "" else 0
				if worn_rarity == rarity_worn and worn_rarity < item.rarity:
					return run.equip(member, slot, item.id)
	return false


func _use(item: ItemData) -> bool:
	if not item.needs_target():
		if item.use[0].begins_with("heal") and _is_healthy():
			return false
		return not run.use_item(item.id).is_empty()
	for member: RunMember in run.members:
		if run.can_use(item.id, member):
			if item.use[0].begins_with("heal") and member.hp * 2 > member.max_hp():
				continue
			return not run.use_item(item.id, member).is_empty()
	return false


func _is_healthy() -> bool:
	return run.ready_members().all(func(member: RunMember) -> bool:
		return member.hp * 10 > member.max_hp() * 7)


func _choose() -> void:
	var options: Array[int] = []
	for i: int in run.event().choices.size():
		if run.can_choose(run.event().choices[i]):
			options.append(i)
	run.choose(options[random.randi() % options.size()], run.ready_members()[0])
	run.leave()


func _shop() -> void:
	for i: int in range(run.stock.size() - 1, -1, -1):
		var retired: Array[RunMember] = run.members.filter(func(member: RunMember) -> bool:
			return member.retired)
		if run.stock[i]["kind"] == "heal" and _is_healthy():
			continue
		while run.can_buy(i):
			if not run.buy(i, retired[0] if not retired.is_empty() else null):
				break
	_prepare()
	run.leave()


func _fight() -> void:
	var battle: Battle = run.battle
	if battle.active_id == -1:
		battle.begin()
	var turns: int = 0
	while battle.result == Battle.Result.ONGOING and turns < TURN_LIMIT:
		BattleAi.take_turn(battle, random)
		turns += 1
	battles.append({
		"encounter": run.plan["encounter"], "area": run.area, "won": battle.result == Battle.Result.WON,
		"rounds": battle.timeline.round_number(), "turns": turns, "team": run.deployed.size(),
		"lost": battle.units.slice(0, run.deployed.size()).filter(func(unit: BattleUnit) -> bool:
			return unit.defeated).size(),
	})
	if battle.result == Battle.Result.ONGOING:
		push_error("Endless battle: %s" % run.plan)
		run.give_up()
		return
	run.finish_battle()
