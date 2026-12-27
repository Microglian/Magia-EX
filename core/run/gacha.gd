class_name Gacha
extends RefCounted
## Draws from a gacha table.
##
## A result is a dictionary: "rarity", "kind" ("girl" or "item") and "id".


## `since_girl` is the number of pulls since the last magical girl.
static func pull(
	table: GachaTable, random: RandomNumberGenerator, since_girl: int, lead: ProtagonistData
) -> Dictionary:
	var rarity: int = roll_rarity(table, random, since_girl)
	if rarity >= 4:
		return {"rarity": rarity, "kind": "girl", "id": pick_girl(random, rarity, lead)}
	return {"rarity": rarity, "kind": "item", "id": pick_item(random, rarity)}


static func roll_rarity(table: GachaTable, random: RandomNumberGenerator, since_girl: int) -> int:
	var is_guaranteed: bool = since_girl + 1 >= table.girl_within
	var rarities: Array[int] = table.rates.keys()
	rarities = rarities.filter(func(rarity: int) -> bool: return not is_guaranteed or rarity >= 4)
	rarities.sort()
	rarities.reverse()
	var total: int = 0
	for rarity: int in rarities:
		total += table.rates[rarity]
	var roll: int = random.randi_range(1, total)
	for rarity: int in rarities:
		roll -= table.rates[rarity]
		if roll <= 0:
			return rarity
	return rarities[-1]


## Every magical girl of this rarity with her weight. Schoolmates of the lead are likelier.
static func girls(rarity: int, lead: ProtagonistData) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for unit: UnitData in Content.units():
		if unit.family == UnitData.Family.MAGICAL_GIRL and unit.rarity == rarity and unit.school != "":
			found[unit.id] = lead.schoolmate_weight if unit.school == lead.school else 1
	return found


static func pick_girl(random: RandomNumberGenerator, rarity: int, lead: ProtagonistData) -> String:
	return _pick(random, girls(rarity, lead))


static func pick_item(random: RandomNumberGenerator, rarity: int) -> String:
	var found: Dictionary[String, int] = {}
	for item: ItemData in Content.items():
		if item.rarity == rarity and item.weight > 0:
			found[item.id] = item.weight
	return _pick(random, found)


static func _pick(random: RandomNumberGenerator, weights: Dictionary[String, int]) -> String:
	var total: int = 0
	for id: String in weights:
		total += weights[id]
	var roll: int = random.randi_range(1, total)
	for id: String in weights:
		roll -= weights[id]
		if roll <= 0:
			return id
	return ""
