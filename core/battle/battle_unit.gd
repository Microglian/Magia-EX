class_name BattleUnit
extends RefCounted
## One unit during a battle.

const FULL_EX: int = 100

var id: int
var data: UnitData
## Battle.PLAYER or Battle.ENEMY.
var side: int
## Position in the team, used to break ties in turn order.
var slot: int
## False for enemies and soldiers, who act by themselves.
var controlled: bool
var is_target: bool = false

var cell: Vector3i
## A horizontal direction.
var facing: Vector3i = Vector3i(0, 0, 1)
## In the air by its own power, which costs mana. See UnitData.take_off_cost.
var aloft: bool = false
## A unit that was knocked upwards and falls when its turn starts.
var airborne: bool = false
## An ability that will strike when this unit's next turn starts: "ability", "target",
## "direction" and "cells". Empty if there is none. Replaced, never changed.
var charging: Dictionary = {}
## Cells she has come down by flying this turn. See Battle.is_diving().
var descended: int = 0
var defeated: bool = false
## Larger for units defeated later.
var defeat_order: int = 0

var hp: int
var shield: int = 0
var mana: int
var ex: int = 0
## Ability ID to the unit's turns left before it can be used again.
var cooldowns: Dictionary[String, int] = {}
var statuses: Array[Status] = []


class Status:
	extends RefCounted
	var data: StatusData
	var turns: int
	var stacks: int = 1
	## Gained during the bearer's own turn, so that turn does not count.
	var fresh: bool = false
	## The unit that applied it, or -1.
	var source: int = -1

	func copy() -> Status:
		var result := Status.new()
		result.data = data
		result.turns = turns
		result.stacks = stacks
		result.fresh = fresh
		result.source = source
		return result


static func create(unit_data: UnitData, unit_side: int, is_controlled: bool) -> BattleUnit:
	var unit := BattleUnit.new()
	unit.data = unit_data
	unit.side = unit_side
	unit.controlled = is_controlled
	unit.hp = unit_data.max_hp
	unit.mana = unit_data.max_mana
	unit.ex = mini(FULL_EX, unit_data.start_ex)
	unit.shield = unit_data.start_shield
	return unit


func copy() -> BattleUnit:
	var result := BattleUnit.new()
	result.id = id
	result.data = data
	result.side = side
	result.slot = slot
	result.controlled = controlled
	result.is_target = is_target
	result.cell = cell
	result.facing = facing
	result.aloft = aloft
	result.charging = charging
	result.airborne = airborne
	result.descended = descended
	result.defeated = defeated
	result.defeat_order = defeat_order
	result.hp = hp
	result.shield = shield
	result.mana = mana
	result.ex = ex
	result.cooldowns = cooldowns.duplicate()
	for status: Status in statuses:
		result.statuses.append(status.copy())
	return result


func attack() -> int:
	return _with_statuses("attack", data.attack)


func magic() -> int:
	return _with_statuses("magic", data.magic)


func defence() -> int:
	return _with_statuses("defence", data.defence)


func resistance() -> int:
	return _with_statuses("resistance", data.resistance)


func speed() -> int:
	return _with_statuses("speed", data.speed)


func move() -> int:
	for status: Status in statuses:
		if status.data.blocks_move:
			return 0
	return _with_statuses("move", data.move)


func can_fly() -> bool:
	return data.movement == MoveMap.Mode.FLY


## True if she is flying or has the mana to start.
func can_be_aloft() -> bool:
	return can_fly() and (aloft or mana >= data.take_off_cost)


func cells() -> Array[Vector3i]:
	return BattleGrid.body_cells(cell, data.body)


## Steps from the nearest part of this unit to the cell.
func distance_to_cell(other: Vector3i) -> int:
	var nearest: Vector3i = other.clamp(cell, cell + data.body - Vector3i.ONE)
	return GridShapes.distance_between(nearest, other)


## Steps between the nearest parts of the two units.
func distance_to(other: BattleUnit) -> int:
	var distance: int = 0
	for axis: int in 3:
		var after: int = other.cell[axis] - (cell[axis] + data.body[axis] - 1)
		var before: int = cell[axis] - (other.cell[axis] + other.data.body[axis] - 1)
		distance += maxi(0, maxi(after, before))
	return distance


func find_status(status_id: String) -> Status:
	for status: Status in statuses:
		if status.data.id == status_id:
			return status
	return null


func loses_turn() -> bool:
	return statuses.any(func(status: Status) -> bool: return status.data.blocks_turn)


func has_status_cover() -> bool:
	return statuses.any(func(status: Status) -> bool: return status.data.gives_cover)


func draws_attacks() -> bool:
	return statuses.any(func(status: Status) -> bool: return status.data.draws_attacks)


func to_dict() -> Dictionary:
	var saved_statuses: Array[Dictionary] = []
	for status: Status in statuses:
		saved_statuses.append({
			"id": status.data.id, "turns": status.turns,
			"stacks": status.stacks, "fresh": status.fresh, "source": status.source,
		})
	return {
		"id": id, "unit": data.id, "loadout": data.loadout.duplicate(true), "side": side, "slot": slot, "controlled": controlled,
		"is_target": is_target, "cell": cell, "facing": facing, "airborne": airborne, "descended": descended,
		"defeated": defeated, "defeat_order": defeat_order, "hp": hp, "shield": shield, "mana": mana, "ex": ex,
		"aloft": aloft, "charging": charging.duplicate(true),
		"cooldowns": cooldowns.duplicate(), "statuses": saved_statuses,
	}


static func from_dict(source: Dictionary) -> BattleUnit:
	var unit_id: String = source["unit"]
	var result := BattleUnit.new()
	var loadout: Dictionary = source.get("loadout", {})
	result.data = Content.unit(unit_id).with_loadout(loadout)
	for field: String in [
		"id", "side", "slot", "controlled", "is_target", "cell", "facing",
		"airborne", "descended", "defeated", "defeat_order", "hp", "shield", "mana", "ex",
		"aloft", "charging",
	]:
		result.set(field, source[field])
	result.cooldowns.assign(source["cooldowns"])
	for saved: Dictionary in source["statuses"]:
		var status_id: String = saved["id"]
		var status := Status.new()
		status.data = Content.status(status_id)
		status.turns = saved["turns"]
		status.stacks = saved["stacks"]
		status.fresh = saved["fresh"]
		status.source = saved["source"]
		result.statuses.append(status)
	return result


func _with_statuses(stat: String, base: int) -> int:
	var percent: int = 100
	for status: Status in statuses:
		percent += status.data.stat_percent.get(stat, 0) * status.stacks
	@warning_ignore("integer_division")
	return maxi(0, base * percent / 100)
