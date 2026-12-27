class_name ItemData
extends Resource
## Something found during a run: equipment for a girl, or something used once.

@export var id: String
@export var name_key: String
## 1 to 3 stars.
@export var rarity: int = 1
## How often it appears compared to others of its rarity. 0 means only through events.
@export var weight: int = 10

## Equipment: what it changes while a girl wears it. See UnitData.with_loadout().
@export var is_equipment: bool = true
@export var stat_percent: Dictionary[String, int] = {}
@export var stat_add: Dictionary[String, int] = {}
@export var passive_ids: PackedStringArray = []

## Items used once: what happens, written as in events. See RunResult.
@export var use: PackedStringArray = []


func loadout() -> Dictionary:
	return {
		"percent": stat_percent.duplicate(), "add": stat_add.duplicate(),
		"passives": Array(passive_ids),
	}


## True if using it needs a girl to be chosen.
func needs_target() -> bool:
	for line: String in use:
		if "target" in line.split(" "):
			return true
	return false


## True if it is for a girl who has been defeated.
func is_for_retired() -> bool:
	for line: String in use:
		if line.begins_with("revive"):
			return true
	return false
