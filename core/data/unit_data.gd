class_name UnitData
extends Resource
## The playable version of one magical girl form, or an enemy or soldier.

enum Element { NONE, FLAME, WATER, WIND, THUNDER, LIGHT, DARK }
enum Family { MAGICAL_GIRL, SOLDIER, GHOUL, DEMON, WITCH, CIVILIAN }

## Stats that a loadout can change.
const STATS: PackedStringArray = [
	"max_hp", "attack", "magic", "defence", "resistance", "speed", "move", "max_mana",
	"mana_regen", "take_off_cost", "start_ex", "start_shield",
]

@export var id: String
@export var name_key: String
@export var family: Family = Family.MAGICAL_GIRL
## Units with the same character ID are forms of the same girl.
@export var character_id: String
## The girl's school, such as "s3". Empty for others.
@export var school: String = ""
@export var form_id: String = "form_1"
@export var rarity: int = 4
@export var element: Element = Element.NONE
## FLY means that the unit can fly by spending mana. It walks otherwise.
@export var movement: MoveMap.Mode = MoveMap.Mode.FLY
## Mana to leave the ground. Usually 12 to 18, and lower for girls at home in the air.
@export var take_off_cost: int = 15
## Cells filled: width, height, depth.
@export var body: Vector3i = Vector3i.ONE
## Cells of the body, counted from its lowest corner, where attacks hurt far more.
@export var weak_spot: Array[Vector3i] = []

@export var max_hp: int = 100
@export var attack: int = 20
@export var magic: int = 20
@export var defence: int = 20
@export var resistance: int = 20
@export var speed: int = 100
@export var move: int = 5
@export var max_mana: int = 60
@export var mana_regen: int = 15
## EX gauge and shield at the start of a battle.
@export var start_ex: int = 0
@export var start_shield: int = 0

## In the order shown to the player. The first is the basic attack.
@export var ability_ids: PackedStringArray = []
@export var passive_ids: PackedStringArray = []
@export var ai_id: String = "ranged"

## Bosses only: at this percent of maximum HP, the unit becomes the unit with this ID.
## Both must have the same body.
@export var next_phase_id: String = ""
@export var next_phase_at: int = 0

## What was added to the content file's values, such as equipment. See with_loadout().
var loadout: Dictionary = {}


## A copy of this unit with changes:
##   "percent" and "add": stat name to a number, with the percentage worked out first
##   "abilities" and "passives": IDs that she has as well
func with_loadout(changes: Dictionary) -> UnitData:
	if changes.is_empty():
		return self
	var unit: UnitData = duplicate()
	unit.loadout = changes
	var percent: Dictionary = changes.get("percent", {})
	var add: Dictionary = changes.get("add", {})
	for stat: String in STATS:
		var value: int = get(stat)
		var share: int = percent.get(stat, 0)
		var extra: int = add.get(stat, 0)
		unit.set(stat, maxi(0, roundi(value * (100 + share) / 100.0) + extra))
	unit.max_hp = maxi(1, unit.max_hp)
	unit.speed = maxi(1, unit.speed)
	unit.ability_ids = _with_more(ability_ids, changes.get("abilities", []))
	unit.passive_ids = _with_more(passive_ids, changes.get("passives", []))
	return unit


static func _with_more(ids: PackedStringArray, more: Array) -> PackedStringArray:
	var all: PackedStringArray = ids.duplicate()
	for id: String in more:
		if id not in all:
			all.append(id)
	return all
