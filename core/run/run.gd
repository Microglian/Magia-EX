class_name Run
extends RefCounted
## One run of the roguelite mode, with no graphics. The screens call its functions and
## show its state. It can be saved after every one of them.

enum Phase {
	## Choosing the next place on the map.
	MAP,
	## Choosing the team for a battle.
	DEPLOY, BATTLE,
	## Choosing one item after a won battle.
	REWARD,
	EVENT, CAMP, SHOP,
	WON, LOST,
}

const VERSION: int = 1
const TABLE: String = "in_run"
## Places where there is time for the gacha and for changing equipment.
const CALM: Array[Phase] = [Phase.MAP, Phase.DEPLOY, Phase.CAMP, Phase.SHOP]

var streams: RandomStreams
var protagonist_id: String
var phase: Phase = Phase.MAP
var members: Array[RunMember] = []
var soldiers: Array[RunMember] = []
## Item ID to how many are in the bag. Worn equipment is not in the bag.
var items: Dictionary[String, int] = {}
var tickets: int = 0
var money: int = 0

## Counted from 0.
var area: int = 0
var map: RunMap
## The place the team is at, or -1 before the first.
var at: int = -1
## Every place visited in this area.
var visited: PackedInt32Array = []

## The next battle. See BattleMaker.
var plan: Dictionary = {}
var battle: Battle = null
## Position in the team to position in `members`.
var deployed: PackedInt32Array = []
var deployed_soldiers: PackedInt32Array = []
## What a won battle gave: "tickets", "money", "saved", "civilians", "retired", "choices".
var reward: Dictionary = {}

var event_id: String = ""
## The choice taken in the event, or -1, and what it did. See RunResult.
var chosen: int = -1
var happened: Array[Dictionary] = []
## A battle that the event leads to, as an EncounterData.Kind, or -1.
var next_fight: int = -1
var seen_events: PackedStringArray = []
## For sale: "kind" ("item", "ticket", "heal", "revive"), "id", "price", "left".
var stock: Array[Dictionary] = []

var pulls_since_girl: int = 0
## For the result screen: "battles", "enemies", "pulls", "girls", "saved".
var record: Dictionary[String, int] = {}


# --- Starting ---------------------------------------------------------------


static func start(lead: ProtagonistData, seed_value: int) -> Run:
	var rules: RunRules = Content.run_rules()
	var run := Run.new()
	run.streams = RandomStreams.new(seed_value)
	run.protagonist_id = lead.id
	run.tickets = rules.start_tickets
	run.money = rules.start_money
	for unit_id: String in starting_team(lead, run.streams.stream("events")):
		run.members.append(RunMember.create(unit_id))
	for item_id: String in lead.start_items:
		run.add_item(item_id)
	run._enter_area(0)
	return run


## The protagonist and two girls of her school. All three are different characters.
static func starting_team(lead: ProtagonistData, random: RandomNumberGenerator) -> PackedStringArray:
	var by_character: Dictionary[String, PackedStringArray] = {}
	var own: String = Content.unit(lead.unit_id).character_id
	for unit: UnitData in Content.units():
		if unit.school == lead.school and unit.character_id != own:
			var forms: PackedStringArray = by_character.get(unit.character_id, PackedStringArray())
			forms.append(unit.id)
			by_character[unit.character_id] = forms
	var team: PackedStringArray = [lead.unit_id]
	var characters: Array[String] = by_character.keys()
	for i: int in 2:
		var character: String = characters.pop_at(random.randi_range(0, characters.size() - 1))
		var forms: PackedStringArray = by_character[character]
		team.append(forms[random.randi_range(0, forms.size() - 1)])
	return team


func lead_data() -> ProtagonistData:
	return Content.protagonist(protagonist_id)


func lead_character() -> String:
	return Content.unit(lead_data().unit_id).character_id


func is_over() -> bool:
	return phase in [Phase.WON, Phase.LOST]


func is_calm() -> bool:
	return phase in CALM


func ready_members() -> Array[RunMember]:
	return members.filter(func(member: RunMember) -> bool: return member.is_ready())


## True if the character is in the run and able to fight.
func has_character(character_id: String) -> bool:
	return ready_members().any(func(member: RunMember) -> bool:
		return member.base().character_id == character_id)


func count(what: String, amount: int = 1) -> void:
	record[what] = record.get(what, 0) + amount


# --- The route --------------------------------------------------------------


func _enter_area(number: int) -> void:
	area = number
	at = -1
	visited.clear()
	map = RunMap.generate(streams.stream("map"), Content.run_rules().steps)
	phase = Phase.MAP


## The step the team stands on, or -1 before the first.
func step() -> int:
	return map.nodes[at].step if at != -1 else -1


func open_nodes() -> PackedInt32Array:
	if phase != Phase.MAP:
		return []
	return map.nodes[at].next if at != -1 else map.first_nodes()


## Whether the player knows what kind of place it is.
func can_see(node: int) -> bool:
	var place: RunMap.Stop = map.nodes[node]
	return place.place == RunMap.Place.BOSS or place.step <= step() + lead_data().map_sight


func go_to(node: int) -> bool:
	if node not in open_nodes():
		return false
	at = node
	visited.append(node)
	match map.nodes[node].place:
		RunMap.Place.BATTLE:
			_plan_battle(EncounterData.Kind.BATTLE)
		RunMap.Place.ELITE:
			_plan_battle(EncounterData.Kind.ELITE)
		RunMap.Place.RESCUE:
			_plan_battle(EncounterData.Kind.RESCUE)
		RunMap.Place.BOSS:
			_plan_battle(EncounterData.Kind.BOSS)
		RunMap.Place.EVENT:
			_start_event("event")
		RunMap.Place.JOIN:
			_start_event("join")
		RunMap.Place.CAMP:
			phase = Phase.CAMP
		RunMap.Place.SHOP:
			_fill_shop()
			phase = Phase.SHOP
	return true


## Leaves a camp, a shop or a finished event.
func leave() -> bool:
	if phase == Phase.EVENT and chosen == -1 or phase not in [Phase.EVENT, Phase.CAMP, Phase.SHOP]:
		return false
	event_id = ""
	chosen = -1
	happened.clear()
	stock.clear()
	phase = Phase.MAP
	if next_fight != -1:
		_plan_battle(next_fight as EncounterData.Kind)
		next_fight = -1
	return true


# --- Battles ----------------------------------------------------------------


func _plan_battle(kind: EncounterData.Kind) -> void:
	var random: RandomNumberGenerator = streams.stream("battle")
	var before: String = plan.get("encounter", "")
	var encounter: EncounterData = BattleMaker.pick_encounter(random, kind, area, step(), before)
	plan = {
		"encounter": encounter.id, "seed": random.randi(), "area": area, "step": step(),
	}
	phase = Phase.DEPLOY


func encounter() -> EncounterData:
	return Content.encounter(plan["encounter"] as String)


## A sensible team: the healthiest girls first, and always the protagonist if she can fight.
func suggested_team() -> PackedInt32Array:
	var order: Array[int] = []
	for i: int in members.size():
		if members[i].is_ready():
			order.append(i)
	var lead: String = lead_character()
	order.sort_custom(func(a: int, b: int) -> bool:
		var first: RunMember = members[a]
		var second: RunMember = members[b]
		if (first.base().character_id == lead) != (second.base().character_id == lead):
			return first.base().character_id == lead
		return first.hp * 100 / first.max_hp() + first.base().rarity * 10 > (
			second.hp * 100 / second.max_hp() + second.base().rarity * 10))
	var team: PackedInt32Array = []
	for i: int in order:
		var with_her: PackedInt32Array = team.duplicate()
		with_her.append(i)
		if team_problem(with_her) == "":
			team = with_her
	return team


## Why these members cannot be sent into battle together, as a text key, or "".
func team_problem(team: PackedInt32Array) -> String:
	if team.is_empty():
		return "ERROR_NOBODY"
	if team.size() > Content.run_rules().team_size:
		return "ERROR_TOO_MANY"
	var units: Array[UnitData] = []
	for i: int in team:
		if not members[i].is_ready():
			return "ERROR_RETIRED"
		units.append(members[i].data())
	return Battle.team_problem(units)


func start_battle(team: PackedInt32Array) -> bool:
	if phase != Phase.DEPLOY or team_problem(team) != "":
		return false
	deployed = team.duplicate()
	deployed_soldiers.clear()
	var units: Array[UnitData] = []
	for i: int in deployed:
		units.append(members[i].data())
	var helpers: Array[UnitData] = []
	for i: int in mini(soldiers.size(), Content.run_rules().soldiers_in_battle):
		deployed_soldiers.append(i)
		helpers.append(soldiers[i].data())
	battle = Battle.create(BattleMaker.build(plan), units, helpers)
	for i: int in deployed.size():
		battle.units[i].hp = members[deployed[i]].hp
		battle.units[i].ex = maxi(battle.units[i].ex, encounter().start_ex)
	for i: int in deployed_soldiers.size():
		battle.units[deployed.size() + i].hp = soldiers[deployed_soldiers[i]].hp
	phase = Phase.BATTLE
	return true


## Brings everyone home once the battle is decided.
func finish_battle() -> bool:
	if phase != Phase.BATTLE or battle.result == Battle.Result.ONGOING:
		return false
	var rules: RunRules = Content.run_rules()
	var kind: EncounterData.Kind = encounter().kind
	var is_won: bool = battle.result == Battle.Result.WON
	var retired: Array[String] = []
	for i: int in deployed.size():
		var member: RunMember = members[deployed[i]]
		var unit: BattleUnit = battle.units[i]
		member.hp = mini(unit.hp, member.max_hp())
		if unit.defeated:
			member.retired = true
			member.hp = 0
			retired.append(member.unit_id)
	var alive: Array[RunMember] = []
	for i: int in soldiers.size():
		var place: int = deployed_soldiers.find(i)
		if place != -1:
			var unit: BattleUnit = battle.units[deployed.size() + place]
			if unit.defeated:
				continue
			soldiers[i].hp = mini(unit.hp, soldiers[i].max_hp())
		alive.append(soldiers[i])
	soldiers = alive
	count("enemies", battle.units.filter(func(unit: BattleUnit) -> bool:
		return unit.side == Battle.ENEMY and unit.defeated).size())
	var saved: int = battle.units.filter(func(unit: BattleUnit) -> bool:
		return unit.data.family == UnitData.Family.CIVILIAN and not unit.defeated).size()
	battle = null
	deployed.clear()
	deployed_soldiers.clear()
	if not is_won:
		phase = Phase.LOST
		return true
	count("battles")
	count("saved", saved)
	var recovery: int = lead_data().recovery_percent
	if kind == EncounterData.Kind.BOSS:
		recovery = maxi(recovery, rules.boss_recovery_percent)
	for member: RunMember in members + soldiers:
		member.change_hp(recovery)
	if kind == EncounterData.Kind.BOSS and is_last_area():
		phase = Phase.WON
		return true
	var random: RandomNumberGenerator = streams.stream("events")
	var won_tickets: int = _ticket_prize(random, kind)
	won_tickets += saved * rules.ticket_per_civilian
	reward = {
		"tickets": won_tickets, "money": rules.money[kind], "saved": saved,
		"civilians": encounter().civilians, "retired": retired, "choices": _reward_choices(random, kind),
	}
	tickets += won_tickets
	money += rules.money[kind]
	phase = Phase.REWARD
	return true


func is_last_area() -> bool:
	return area == Content.run_rules().areas - 1


func _ticket_prize(random: RandomNumberGenerator, kind: EncounterData.Kind) -> int:
	var luck: int = lead_data().ticket_luck
	return maxi(1, Content.run_rules().tickets[kind] + random.randi_range(-luck, luck))


func _reward_choices(random: RandomNumberGenerator, kind: EncounterData.Kind) -> Array[String]:
	var chances: Vector3i = Content.run_rules().reward_rarity[kind]
	var choices: Array[String] = []
	for attempt: int in 100:
		if choices.size() == lead_data().reward_choices:
			break
		var roll: int = random.randi_range(1, 100)
		var rarity: int = 1 if roll <= chances.x else (2 if roll <= chances.x + chances.y else 3)
		var id: String = Gacha.pick_item(random, rarity)
		if id not in choices:
			choices.append(id)
	return choices


## Takes one of the offered items, or none with -1, and goes on.
func take_reward(choice: int) -> bool:
	if phase != Phase.REWARD:
		return false
	var choices: Array = reward["choices"]
	if choice >= 0 and choice < choices.size():
		add_item(choices[choice] as String)
	reward = {}
	if map.nodes[at].place == RunMap.Place.BOSS:
		_enter_area(area + 1)
	else:
		phase = Phase.MAP
	return true


func give_up() -> void:
	battle = null
	phase = Phase.LOST


# --- The gacha --------------------------------------------------------------


## Whether there is time for the gacha now.
func can_pull() -> bool:
	return is_calm()


func _draw_one() -> Dictionary:
	return Gacha.pull(
		Content.gacha_table(TABLE), streams.stream("gacha"), pulls_since_girl, lead_data())


## Spends one ticket for each pull. Returns the results of Gacha.pull(), each with
## "is_new" for a girl who was not here yet. Empty if there are too few tickets.
func pull(times: int) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if tickets < times or not can_pull():
		return results
	tickets -= times
	count("pulls", times)
	for i: int in times:
		var result: Dictionary = _draw_one()
		var id: String = result["id"]
		if result["kind"] == "girl":
			pulls_since_girl = 0
			result["is_new"] = recruit(id)
		else:
			pulls_since_girl += 1
			add_item(id)
		results.append(result)
	return results


## Adds a girl to the run. If she is already here she gains a constellation instead, and
## comes back if she was defeated. Returns true if she is new.
func recruit(unit_id: String) -> bool:
	for member: RunMember in members:
		if member.unit_id == unit_id:
			add_constellation(member)
			if member.retired:
				member.revive(100)
			return false
	members.append(RunMember.create(unit_id))
	count("girls")
	return true


func add_constellation(member: RunMember) -> void:
	member.constellation = mini(member.constellation + 1, Content.run_rules().most_constellations)
	member.refresh()


# --- Items ------------------------------------------------------------------


func add_item(id: String, amount: int = 1) -> void:
	items[id] = items.get(id, 0) + amount
	if items[id] <= 0:
		items.erase(id)


## Puts an item from the bag into a slot. What was there goes back into the bag. An
## empty ID only takes off what is there.
func equip(member: RunMember, slot: int, item_id: String) -> bool:
	if not is_calm() or (item_id != "" and not items.has(item_id)):
		return false
	if item_id != "" and not Content.item(item_id).is_equipment:
		return false
	var before: String = member.gear[slot]
	if before != "":
		add_item(before)
	if item_id != "":
		add_item(item_id, -1)
	member.gear[slot] = item_id
	member.refresh()
	return true


## Whether the item would do anything now, for this girl if it is for one girl.
func can_use(item_id: String, target: RunMember = null) -> bool:
	var item: ItemData = Content.item(item_id)
	if not is_calm() or not items.has(item_id) or item.is_equipment:
		return false
	return not item.needs_target() or (target != null and target.retired == item.is_for_retired())


func use_item(item_id: String, target: RunMember = null) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if not can_use(item_id, target):
		return results
	add_item(item_id, -1)
	for line: String in Content.item(item_id).use:
		results.append(RunResult.apply(self, line, target))
	return results


# --- Events -----------------------------------------------------------------


func _start_event(kind: String) -> void:
	event_id = pick_event(kind)
	chosen = -1
	happened.clear()
	phase = Phase.EVENT
	seen_events.append(event_id)


## An event that suits the team and has not been seen in this run.
func pick_event(kind: String) -> String:
	var options: Array[EventData] = _fitting_events(kind)
	if options.is_empty():
		if kind == "camp":
			return ""
		# Only after everything has been seen. A repeat is better than an empty place.
		seen_events.clear()
		options = _fitting_events(kind)
	var total: int = 0
	for event: EventData in options:
		total += event.weight
	var roll: int = streams.stream("events").randi_range(1, total)
	for event: EventData in options:
		roll -= event.weight
		if roll <= 0:
			return event.id
	return ""


func _fitting_events(kind: String) -> Array[EventData]:
	return Content.events().filter(func(event: EventData) -> bool:
		return event.kind == kind and event.id not in seen_events and _suits(event))


func _suits(event: EventData) -> bool:
	if not event.areas.is_empty() and area not in event.areas:
		return false
	if not event.leads.is_empty() and lead_character() not in event.leads:
		return false
	for character: String in event.needs:
		if not has_character(character):
			return false
	return true


func event() -> EventData:
	return Content.event(event_id)


## Whether a line is said: her speaker must be here, or lead the run for some lines.
func is_heard(line: EventData.Line) -> bool:
	if line.for_lead and line.speaker != lead_character():
		return false
	return not EventData.is_character(line.speaker) or has_character(line.speaker)


func can_choose(choice: EventData.Choice) -> bool:
	return money >= choice.cost and (choice.needs == "" or has_character(choice.needs))


## `target` is the girl chosen by the player, if the choice asks for one.
func choose(index: int, target: RunMember = null) -> bool:
	if phase != Phase.EVENT or chosen != -1 or not can_choose(event().choices[index]):
		return false
	var choice: EventData.Choice = event().choices[index]
	if needs_target(choice) and target == null:
		return false
	chosen = index
	money -= choice.cost
	for line: String in choice.results:
		happened.append(RunResult.apply(self, line, target))
	return true


static func needs_target(choice: EventData.Choice) -> bool:
	for line: String in choice.results:
		if "target" in line.split(" "):
			return true
	return false


# --- Camps and shops --------------------------------------------------------


func rest() -> bool:
	if phase != Phase.CAMP:
		return false
	for member: RunMember in members + soldiers:
		member.change_hp(Content.run_rules().camp_rest_percent)
	return leave()


## One girl practises: her attack and magic rise for the rest of the run.
func train(member: RunMember) -> bool:
	if phase != Phase.CAMP or not member.is_ready():
		return false
	member.boost("attack", Content.run_rules().camp_training)
	member.boost("magic", Content.run_rules().camp_training)
	return leave()


## The team talks through the evening, as a scene.
func talk() -> bool:
	if phase != Phase.CAMP or not can_talk():
		return false
	_start_event("camp")
	return true


func can_talk() -> bool:
	return not _fitting_events("camp").is_empty()


func _fill_shop() -> void:
	var rules: RunRules = Content.run_rules()
	var random: RandomNumberGenerator = streams.stream("events")
	stock.clear()
	for id: String in _items_for_sale(random):
		var price: int = rules.item_prices[Content.item(id).rarity - 1]
		stock.append({"kind": "item", "id": id, "price": price, "left": 1})
	stock.append({"kind": "ticket", "id": "", "price": rules.ticket_price, "left": rules.tickets_in_shop})
	stock.append({"kind": "heal", "id": "", "price": rules.heal_price, "left": 1})
	stock.append({"kind": "revive", "id": "", "price": rules.revive_price, "left": 1})


func _items_for_sale(random: RandomNumberGenerator) -> PackedStringArray:
	var ids: PackedStringArray = []
	for i: int in Content.run_rules().items_in_shop:
		ids.append(Gacha.pick_item(random, [1, 1, 2, 2, 3][mini(i, 4)] as int))
	return ids


func can_buy(index: int) -> bool:
	var offer: Dictionary = stock[index]
	if phase != Phase.SHOP or offer["left"] <= 0 or money < offer["price"]:
		return false
	return offer["kind"] != "revive" or members.any(func(member: RunMember) -> bool:
		return member.retired)


func buy(index: int, target: RunMember = null) -> bool:
	if not can_buy(index):
		return false
	var offer: Dictionary = stock[index]
	var rules: RunRules = Content.run_rules()
	match offer["kind"]:
		"item":
			add_item(offer["id"] as String)
		"ticket":
			tickets += 1
		"heal":
			for member: RunMember in members + soldiers:
				member.change_hp(rules.heal_percent)
		"revive":
			if target == null or not target.retired:
				return false
			target.revive(rules.revive_percent)
	money -= offer["price"]
	offer["left"] -= 1
	return true


# --- Saving -----------------------------------------------------------------


func to_dict() -> Dictionary:
	var to_saved: Callable = func(member: RunMember) -> Dictionary: return member.to_dict()
	return {
		"version": VERSION, "streams": streams.to_dict(), "protagonist": protagonist_id,
		"phase": phase, "members": members.map(to_saved), "soldiers": soldiers.map(to_saved),
		"items": items.duplicate(), "tickets": tickets, "money": money, "area": area,
		"map": map.to_dict(), "at": at, "visited": visited.duplicate(), "plan": plan.duplicate(),
		"battle": battle.to_dict() if battle else {}, "deployed": deployed.duplicate(),
		"deployed_soldiers": deployed_soldiers.duplicate(), "reward": reward.duplicate(true),
		"event": event_id, "chosen": chosen, "happened": happened.duplicate(true),
		"next_fight": next_fight, "seen_events": seen_events.duplicate(),
		"stock": stock.duplicate(true), "pulls_since_girl": pulls_since_girl,
		"record": record.duplicate(),
	}


static func from_dict(source: Dictionary) -> Run:
	return _restore(Run.new(), source)


static func _restore(run: Run, source: Dictionary) -> Run:
	var streams_saved: Dictionary = source["streams"]
	var map_saved: Dictionary = source["map"]
	var battle_saved: Dictionary = source["battle"]
	run.streams = RandomStreams.from_dict(streams_saved)
	run.protagonist_id = source["protagonist"]
	run.phase = source["phase"]
	for saved: Dictionary in source["members"]:
		run.members.append(RunMember.from_dict(saved))
	for saved: Dictionary in source["soldiers"]:
		run.soldiers.append(RunMember.from_dict(saved))
	run.items.assign(source["items"] as Dictionary)
	run.map = RunMap.from_dict(map_saved)
	if not battle_saved.is_empty():
		run.battle = Battle.from_dict(battle_saved)
	for field: String in [
		"tickets", "money", "area", "at", "visited", "plan", "deployed", "deployed_soldiers",
		"reward", "chosen", "next_fight", "seen_events", "pulls_since_girl",
	]:
		run.set(field, source[field])
	run.event_id = source["event"]
	run.happened.assign(source["happened"] as Array)
	run.stock.assign(source["stock"] as Array)
	run.record.assign(source["record"] as Dictionary)
	return run
