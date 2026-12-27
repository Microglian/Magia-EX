class_name TutorialRun
extends Run
## A short run where everything is decided beforehand, and each part is explained.
##
## It also remembers which steps have been done, so it can be left and continued like
## any other run. The screens ask for step() and report what the player does.

const TUTORIAL: String = "first_run"

## Section to the number of its steps that are done.
var progress: Dictionary[String, int] = {}
var pulls_done: int = 0

## Where the battle's steps stood before the last move, in case it is taken back.
var _done_before_move: int = 0


static func begin() -> TutorialRun:
	var run := TutorialRun.new()
	var data: TutorialData = Content.tutorial(TUTORIAL)
	# Nothing may depend on luck here, so the seed never changes.
	run.streams = RandomStreams.new(1)
	run.protagonist_id = data.lead
	run.tickets = data.tickets
	run.money = data.money
	for unit_id: String in data.team:
		run.members.append(RunMember.create(unit_id))
	run.map = data.build_map()
	return run


func data() -> TutorialData:
	return Content.tutorial(TUTORIAL)


# --- Steps ------------------------------------------------------------------


## The step to show now in this section, or null.
func step_of(section: String) -> TutorialData.Step:
	var steps: Array[TutorialData.Step] = data().steps(section)
	var done: int = progress.get(section, 0)
	return steps[done] if done < steps.size() else null


func finish_step(section: String) -> void:
	progress[section] = progress.get(section, 0) + 1


## Which section belongs to what is on the screen. `overlay` is "team", "gacha" or "".
func section(overlay: String = "") -> String:
	if overlay != "":
		return overlay
	match phase:
		Phase.MAP:
			return "route %d" % (step() + 2)
		Phase.DEPLOY:
			return "retry" if step_of("retry") and progress.has("retry") else "deploy %s" % plan["encounter"]
		Phase.BATTLE:
			return "battle %s" % plan["encounter"]
		Phase.REWARD:
			if not (reward["retired"] as Array).is_empty() and step_of("fallen"):
				return "fallen"
			return "reward %s" % plan["encounter"]
		Phase.EVENT:
			return "event %s" % event_id
	return (Phase.find_key(phase) as String).to_lower()


## True once the player has done what the step asks for outside a battle.
func is_met(wanted: TutorialData.Step, overlay: String) -> bool:
	match wanted.task:
		"open":
			return overlay == wanted.wanted
		"equip":
			# Someone who took nothing has nothing to put on.
			return members.any(func(member: RunMember) -> bool: return "".join(member.gear) != "") or (
				not items.keys().any(func(id: String) -> bool: return Content.item(id).is_equipment))
		"recruit":
			return members.any(func(member: RunMember) -> bool: return member.unit_id == wanted.wanted)
		"buy":
			return stock.any(func(offer: Dictionary) -> bool: return offer.get("sold", false)) or (
				not range(stock.size()).any(can_buy))
	return false


# --- Steps in a battle ------------------------------------------------------


## The step to show during this turn, or null while the player is free.
func battle_step() -> TutorialData.Step:
	var name: String = section()
	var now: TutorialData.Step = step_of(name)
	# A girl who has fallen can't show anything any more.
	while now and now.turn != "" and not _is_fighting(now.turn):
		finish_step(name)
		now = step_of(name)
	if now == null or battle.active_id == -1:
		return null
	if now.turn != "" and battle.active_unit().data.character_id != now.turn:
		return null
	if now.on_warning and battle.units.all(func(unit: BattleUnit) -> bool:
		return unit.charging.is_empty()):
		return null
	return now


func _is_fighting(character: String) -> bool:
	return battle.units.any(func(unit: BattleUnit) -> bool:
		return unit.data.character_id == character and not unit.defeated)


## Whether the command fits the step on the screen. While something is being shown,
## only that can be done, so that the lesson always works out.
func allows(command: Dictionary) -> bool:
	var now: TutorialData.Step = battle_step()
	if now == null or now.is_free:
		return true
	match now.task:
		"move":
			return command["type"] == "move" and command["to"] == now.cell
		"ability":
			if command["type"] != "ability" or command["id"] != now.wanted:
				return false
			var unit: BattleUnit = battle.unit_at(command["target"] as Vector3i)
			return now.target == "" or (unit != null and unit.data.id == now.target)
		"wait":
			return command["type"] == "wait"
	return false


## Call after a command was carried out, with the step that was shown before it.
func note_command(command: Dictionary, shown: TutorialData.Step) -> void:
	var name: String = section()
	if command["type"] == "move":
		_done_before_move = progress.get(name, 0)
	if shown and shown.task == command["type"]:
		finish_step(name)


## Call after a move was taken back.
func note_undo() -> void:
	progress[section()] = _done_before_move


# --- What differs from other runs -------------------------------------------


func is_last_area() -> bool:
	return true


func can_pull() -> bool:
	return is_calm() and record.get("battles", 0) >= data().gacha_after


func _draw_one() -> Dictionary:
	var fixed: PackedStringArray = data().pulls
	pulls_done += 1
	if pulls_done > fixed.size():
		var rarity: int = streams.stream("gacha").randi_range(1, 3)
		return {"rarity": rarity, "kind": "item", "id": Gacha.pick_item(streams.stream("gacha"), rarity)}
	var id: String = fixed[pulls_done - 1]
	if Content.has_unit(id):
		return {"rarity": Content.unit(id).rarity, "kind": "girl", "id": id}
	return {"rarity": Content.item(id).rarity, "kind": "item", "id": id}


func _plan_battle(_kind: EncounterData.Kind) -> void:
	plan = {"encounter": data().stop_content(at), "seed": 1, "area": area, "step": step()}
	phase = Phase.DEPLOY


func pick_event(kind: String) -> String:
	return super(kind) if kind == "camp" else data().stop_content(at)


## Everybody who can fight does, in the order of the team, so that each girl starts
## where the lesson expects her.
func team_problem(team: PackedInt32Array) -> String:
	var problem: String = super(team)
	if problem == "" and team.size() < mini(ready_members().size(), Content.run_rules().team_size):
		return "ERROR_TUTORIAL_TEAM"
	return problem


func suggested_team() -> PackedInt32Array:
	var team: PackedInt32Array = []
	for i: int in members.size():
		if members[i].is_ready() and team.size() < Content.run_rules().team_size:
			team.append(i)
	return team


func start_battle(team: PackedInt32Array) -> bool:
	var ordered: PackedInt32Array = team.duplicate()
	ordered.sort()
	return super(ordered)


## A lost battle can be tried again, and nobody stays defeated.
func finish_battle() -> bool:
	if phase != Phase.BATTLE or battle.result == Battle.Result.ONGOING:
		return false
	if battle.result == Battle.Result.LOST:
		progress.erase(section())
		progress["retry"] = 0
		battle = null
		deployed.clear()
		deployed_soldiers.clear()
		for member: RunMember in members + soldiers:
			member.revive(100)
		phase = Phase.DEPLOY
		return true
	super()
	for member: RunMember in members:
		if member.retired:
			member.revive(Content.run_rules().revive_percent)
	return true


func _ticket_prize(_random: RandomNumberGenerator, kind: EncounterData.Kind) -> int:
	return Content.run_rules().tickets[kind]


func _reward_choices(_random: RandomNumberGenerator, _kind: EncounterData.Kind) -> Array[String]:
	var choices: Array[String] = []
	choices.assign(Array(data().rewards[plan["encounter"]]))
	return choices


func _items_for_sale(_random: RandomNumberGenerator) -> PackedStringArray:
	return data().shop


func buy(index: int, target: RunMember = null) -> bool:
	if not super(index, target):
		return false
	stock[index]["sold"] = true
	return true


# --- Saving -----------------------------------------------------------------


func to_dict() -> Dictionary:
	var saved: Dictionary = super()
	saved["progress"] = progress.duplicate()
	saved["pulls_done"] = pulls_done
	return saved


static func from_dict(source: Dictionary) -> Run:
	var run := TutorialRun.new()
	run.progress.assign(source["progress"] as Dictionary)
	run.pulls_done = source["pulls_done"]
	return _restore(run, source)
