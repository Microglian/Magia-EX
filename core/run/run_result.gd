class_name RunResult
extends RefCounted
## What events and items do to a run, written as short lines such as "heal all 20".
##
##   tickets 2             money -30
##   heal WHO 25           hurt WHO 15          revive WHO 50      (percent of maximum HP)
##   boost WHO attack 8    learn WHO <ability>  constellation WHO
##   item <item>           random_item 2        girl 4             (the number is the rarity)
##   soldier <unit>        train_soldiers 1     fight elite
##
## WHO is "all", "lead", "weakest", "target" (the player chooses) or a character ID.

const WORDS: Dictionary[String, int] = {
	"tickets": 2, "money": 2, "heal": 3, "hurt": 3, "revive": 3, "boost": 4, "learn": 3,
	"constellation": 2, "item": 2, "random_item": 2, "girl": 2, "soldier": 2,
	"train_soldiers": 2, "fight": 2,
}
const WITH_WHO: PackedStringArray = ["heal", "hurt", "revive", "boost", "learn", "constellation"]
const FIGHTS: Dictionary[String, EncounterData.Kind] = {
	"battle": EncounterData.Kind.BATTLE, "elite": EncounterData.Kind.ELITE,
	"rescue": EncounterData.Kind.RESCUE,
}


## Carries out one line. Returns what happened, for the screen: "what" is the first word,
## and there can be "who" (unit IDs), "id" and "amount".
static func apply(run: Run, line: String, target: RunMember = null) -> Dictionary:
	var words: PackedStringArray = line.split(" ", false)
	var what: String = words[0]
	var happened: Dictionary = {"what": what}
	var last: int = words[-1].to_int()
	var members: Array[RunMember] = []
	if what in WITH_WHO:
		members = _who(run, words[1], target, what == "revive")
		happened["who"] = members.map(func(member: RunMember) -> String: return member.unit_id)
	match what:
		"tickets":
			run.tickets = maxi(0, run.tickets + last)
			happened["amount"] = last
		"money":
			run.money = maxi(0, run.money + last)
			happened["amount"] = last
		"heal", "hurt", "revive":
			happened["amount"] = last
			for member: RunMember in members:
				if what == "revive":
					member.revive(last)
				else:
					member.change_hp(last if what == "heal" else -last)
		"boost":
			happened["amount"] = last
			happened["id"] = words[2]
			for member: RunMember in members:
				member.boost(words[2], last)
		"learn":
			happened["id"] = words[2]
			for member: RunMember in members:
				if words[2] not in member.learned:
					member.learned.append(words[2])
				if member.learned.size() > RunMember.LEARNED_LIMIT:
					member.learned.remove_at(0)
				member.refresh()
		"constellation":
			for member: RunMember in members:
				run.add_constellation(member)
		"item", "random_item":
			var id: String = words[1]
			if what == "random_item":
				id = Gacha.pick_item(run.streams.stream("events"), last)
			run.add_item(id)
			happened["what"] = "item"
			happened["id"] = id
		"girl":
			var girl: String = Gacha.pick_girl(run.streams.stream("events"), last, run.lead_data())
			happened["id"] = girl
			happened["is_new"] = run.recruit(girl)
		"soldier":
			run.soldiers.append(RunMember.create(words[1]))
			happened["id"] = words[1]
		"train_soldiers":
			for soldier: RunMember in run.soldiers:
				soldier.constellation += last
				soldier.refresh()
		"fight":
			run.next_fight = FIGHTS[words[1]]
	return happened


static func _who(
	run: Run, who: String, target: RunMember, wants_retired: bool
) -> Array[RunMember]:
	var able: Array[RunMember] = run.members.filter(func(member: RunMember) -> bool:
		return member.retired == wants_retired)
	var found: Array[RunMember] = []
	match who:
		"all":
			return able
		"target":
			if target and target in able:
				found.append(target)
		"weakest":
			able.sort_custom(func(a: RunMember, b: RunMember) -> bool:
				return float(a.hp) / a.max_hp() < float(b.hp) / b.max_hp())
			found.assign(able.slice(0, 1))
		"lead":
			found.assign(able.filter(func(member: RunMember) -> bool:
				return member.base().character_id == run.lead_character()))
		_:
			found.assign(able.filter(func(member: RunMember) -> bool:
				return member.base().character_id == who))
	return found


## What is wrong with a line, or "".
static func problem(line: String) -> String:
	var words: PackedStringArray = line.split(" ", false)
	if words.is_empty() or not WORDS.has(words[0]):
		return "\"%s\" is not known" % line
	if words.size() != WORDS[words[0]]:
		return "\"%s\" needs %d words" % [line, WORDS[words[0]]]
	var is_fine: bool = true
	match words[0]:
		"learn":
			is_fine = Content.has_ability(words[2])
		"item":
			is_fine = Content.has_item(words[1])
		"soldier":
			is_fine = Content.has_unit(words[1])
		"fight":
			is_fine = FIGHTS.has(words[1])
		"boost":
			is_fine = words[2] in UnitData.STATS and words[3].is_valid_int()
		"constellation":
			is_fine = true
		_:
			is_fine = words[-1].is_valid_int()
	return "" if is_fine else "\"%s\" refers to something that does not exist" % line
