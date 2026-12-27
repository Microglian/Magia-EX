class_name RunMember
extends RefCounted
## A magical girl or soldier recruited in a run, with everything gained in it.

const GEAR_SLOTS: int = 3
## Abilities that can be learned in a run, on top of her own.
const LEARNED_LIMIT: int = 2
## These are raised by a number. All other stats are raised by a percentage.
const PLAIN_STATS: PackedStringArray = ["start_ex", "start_shield", "move", "max_mana", "mana_regen", "take_off_cost"]
const MAIN_STATS: PackedStringArray = ["max_hp", "attack", "magic", "defence", "resistance"]

var unit_id: String
var hp: int
## Defeated, and out of the run unless she is revived.
var retired: bool = false
var constellation: int = 0
## Item IDs, with "" for an empty slot.
var gear: PackedStringArray = ["", "", ""]
var boost_percent: Dictionary = {}
var boost_add: Dictionary = {}
var learned: PackedStringArray = []

## The finished unit, worked out again whenever something changes.
var _data: UnitData


static func create(id: String) -> RunMember:
	var member := RunMember.new()
	member.unit_id = id
	member.hp = member.max_hp()
	return member


func base() -> UnitData:
	return Content.unit(unit_id)


## The unit as it fights, with equipment and everything else.
func data() -> UnitData:
	if _data == null:
		_data = base().with_loadout(loadout())
	return _data


func max_hp() -> int:
	return data().max_hp


func is_ready() -> bool:
	return not retired


func is_soldier() -> bool:
	return base().family == UnitData.Family.SOLDIER


func loadout() -> Dictionary:
	var rules: RunRules = Content.run_rules()
	var percent: Dictionary = boost_percent.duplicate()
	var add: Dictionary = boost_add.duplicate()
	var passives: Array = []
	var each: int = rules.soldier_rank_percent if is_soldier() else rules.constellation_percent
	if constellation > 0:
		for stat: String in MAIN_STATS:
			percent[stat] = percent.get(stat, 0) + each * constellation
	for item_id: String in gear:
		if item_id == "":
			continue
		var item: ItemData = Content.item(item_id)
		for stat: String in item.stat_percent:
			percent[stat] = percent.get(stat, 0) + item.stat_percent[stat]
		for stat: String in item.stat_add:
			add[stat] = add.get(stat, 0) + item.stat_add[stat]
		passives.append_array(Array(item.passive_ids))
	if percent.is_empty() and add.is_empty() and passives.is_empty() and learned.is_empty():
		return {}
	return {"percent": percent, "add": add, "passives": passives, "abilities": Array(learned)}


## Call after changing anything that affects her stats. She keeps the HP she has lost.
func refresh() -> void:
	var lost: int = data().max_hp - hp
	_data = null
	if not retired:
		hp = clampi(max_hp() - lost, 1, max_hp())


func boost(stat: String, amount: int) -> void:
	var table: Dictionary = boost_add if stat in PLAIN_STATS else boost_percent
	table[stat] = table.get(stat, 0) + amount
	refresh()


## Changes HP by a percentage of the maximum. This never defeats anyone.
func change_hp(percent: int) -> void:
	if not retired:
		hp = clampi(hp + roundi(max_hp() * percent / 100.0), 1, max_hp())


func revive(percent: int) -> void:
	retired = false
	hp = clampi(roundi(max_hp() * percent / 100.0), 1, max_hp())


func to_dict() -> Dictionary:
	return {
		"unit": unit_id, "hp": hp, "retired": retired, "constellation": constellation,
		"gear": gear.duplicate(), "percent": boost_percent.duplicate(), "add": boost_add.duplicate(),
		"learned": learned.duplicate(),
	}


static func from_dict(source: Dictionary) -> RunMember:
	var member := RunMember.new()
	member.unit_id = source["unit"]
	member.hp = source["hp"]
	member.retired = source["retired"]
	member.constellation = source["constellation"]
	member.gear = source["gear"]
	member.boost_percent = source["percent"]
	member.boost_add = source["add"]
	member.learned = source["learned"]
	return member
