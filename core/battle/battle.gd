class_name Battle
extends RefCounted
## The rules of a battle, with no graphics.
##
## Send commands to execute(), which returns what happened as a list of events in
## order. The display animates those events. Nothing here is random, so the same
## commands always give the same battle.
##
## Commands are dictionaries:
##   {"type": "move", "to": Vector3i}
##   {"type": "ability", "id": String, "target": Vector3i, "direction": Vector3i}
##   {"type": "wait"}
##
## Every event has a "type". Events about a unit have its ID in "unit".

enum Result { ONGOING, WON, LOST }

const PLAYER: int = 0
const ENEMY: int = 1

## Mana to end a turn in the air, and more for each level of altitude.
const HOVER_COST: int = 4
const HOVER_COST_PER_ALTITUDE: int = 2

const EX_FOR_ACTING: int = 15
const EX_FOR_BEING_HIT: int = 10
const EX_FOR_DEFEATING: int = 15

const STRONG_PERCENT: int = 125
const WEAK_PERCENT: int = 80
const COVER_PERCENT: int = 70
const WEAK_SPOT_PERCENT: int = 200
## A flying unit that comes down at least this far before attacking hits harder.
const DIVE_CELLS: int = 2
const DIVE_PERCENT: int = 130
## Hitting something while being pushed: percent of the pusher's better attacking
## stat, for each cell of the push that was left.
const IMPACT_PERCENT: int = 35
## Percent of maximum HP lost for each cell fallen after the first.
const FALL_PERCENT: int = 8
const HAZARD_PERCENT: int = 12
## A unit that lands in water, or a flying one that drops out of the sky, gets back to
## solid ground but is hurt as if it had fallen this far.
const SWEPT_AWAY_CELLS: int = 4
## A cooldown longer than any battle.
const NEVER_AGAIN: int = 1000000

const STRONG_AGAINST: Dictionary[UnitData.Element, UnitData.Element] = {
	UnitData.Element.WATER: UnitData.Element.FLAME,
	UnitData.Element.FLAME: UnitData.Element.WIND,
	UnitData.Element.WIND: UnitData.Element.THUNDER,
	UnitData.Element.THUNDER: UnitData.Element.WATER,
	UnitData.Element.LIGHT: UnitData.Element.DARK,
	UnitData.Element.DARK: UnitData.Element.LIGHT,
}

var grid: BattleGrid
var timeline: Timeline
var units: Array[BattleUnit] = []
var objective_kind: BattleObjective.Kind = BattleObjective.Kind.DEFEAT_ALL
var objective_rounds: int = 0
var result: Result = Result.ONGOING
## The unit whose turn it is, or -1.
var active_id: int = -1
var can_move: bool = false
var can_act: bool = false
## Every command so far. Undone moves are left out.
var history: Array[Dictionary] = []
## Why the last command was refused, or "".
var last_error: String = ""

var _events: Array[Dictionary] = []
var _before_move: Battle = null
## Passive effects do not set off more passive effects.
var _in_passive: bool = false
## Each side as it was when the current and the previous turn started.
## These copies are never changed, so copies of the battle can share them.
var _turn_start: Array[BattleUnit] = []
var _previous_turn_start: Array[BattleUnit] = []


## Sets up a battle on a map. `team` fills the map's starting places in order, and
## `helpers` are soldiers, who act by themselves.
static func create(map: MapData, team: Array[UnitData], helpers: Array[UnitData] = []) -> Battle:
	var battle := Battle.new()
	battle.grid = BattleGrid.new(map.size)
	battle.grid.has_floor = map.has_floor
	for block: MapBlock in map.blocks:
		for y: int in range(block.from.y, block.to.y + 1):
			for z: int in range(block.from.z, block.to.z + 1):
				for x: int in range(block.from.x, block.to.x + 1):
					battle.grid.set_cell(Vector3i(x, y, z), block.kind, block.durability)
	battle.timeline = Timeline.new()
	battle.objective_kind = map.objective.kind
	battle.objective_rounds = map.objective.rounds
	for i: int in mini(team.size(), map.player_cells.size()):
		battle.add_unit(team[i], PLAYER, map.player_cells[i], true)
	for i: int in mini(helpers.size(), map.helper_cells.size()):
		battle.add_unit(helpers[i], PLAYER, map.helper_cells[i], false)
	for placed: MapUnit in map.bystanders:
		battle.add_unit(Content.unit(placed.unit_id).with_loadout(placed.loadout), PLAYER, placed.cell, false)
	for placed: MapUnit in map.enemies:
		var enemy: BattleUnit = battle.add_unit(
			Content.unit(placed.unit_id).with_loadout(placed.loadout), ENEMY, placed.cell, false
		)
		enemy.is_target = placed.is_target
	return battle


## Why this team cannot be deployed, or "".
static func team_problem(team: Array[UnitData]) -> String:
	var characters: Dictionary[String, bool] = {}
	for data: UnitData in team:
		if data.family != UnitData.Family.MAGICAL_GIRL:
			continue
		if characters.has(data.character_id):
			return "ERROR_SAME_CHARACTER"
		characters[data.character_id] = true
	return ""


func add_unit(data: UnitData, side: int, cell: Vector3i, controlled: bool) -> BattleUnit:
	var unit: BattleUnit = BattleUnit.create(data, side, controlled)
	unit.id = units.size()
	unit.cell = cell
	unit.slot = side_units(side).size()
	unit.facing = Vector3i(0, 0, -1) if side == PLAYER else Vector3i(0, 0, 1)
	units.append(unit)
	grid.place_unit(unit.id, cell, data.body)
	unit.aloft = unit.can_fly() and not grid.body_has_footing(cell, data.body)
	timeline.add(unit.id, unit.speed(), side * 100 + unit.slot)
	return unit


func copy() -> Battle:
	var other := Battle.new()
	other.grid = grid.copy()
	other.timeline = timeline.copy()
	for unit: BattleUnit in units:
		other.units.append(unit.copy())
	other.objective_kind = objective_kind
	other.objective_rounds = objective_rounds
	other.result = result
	other.active_id = active_id
	other.can_move = can_move
	other.can_act = can_act
	other.history = history.duplicate()
	other._turn_start = _turn_start
	other._previous_turn_start = _previous_turn_start
	return other


## Everything needed to continue the battle later. A move can no longer be undone.
func to_dict() -> Dictionary:
	return {
		"version": 1,
		"size": grid.size, "has_floor": grid.has_floor, "kinds": grid.kinds.duplicate(),
		"durability": grid.durability.duplicate(), "timeline": timeline.to_dict(),
		"units": units.map(func(unit: BattleUnit) -> Dictionary: return unit.to_dict()),
		"objective_kind": objective_kind, "objective_rounds": objective_rounds,
		"result": result, "active_id": active_id, "can_move": can_move, "can_act": can_act,
		"history": history.duplicate(true),
		"turn_start": _turn_start.map(func(unit: BattleUnit) -> Dictionary: return unit.to_dict()),
		"previous_turn_start": _previous_turn_start.map(
			func(unit: BattleUnit) -> Dictionary: return unit.to_dict()),
	}


static func from_dict(source: Dictionary) -> Battle:
	var battle := Battle.new()
	var size: Vector3i = source["size"]
	battle.grid = BattleGrid.new(size)
	battle.grid.has_floor = source["has_floor"]
	battle.grid.kinds = source["kinds"]
	battle.grid.durability = source["durability"]
	var saved_timeline: Dictionary = source["timeline"]
	battle.timeline = Timeline.from_dict(saved_timeline)
	for saved: Dictionary in source["units"]:
		var unit: BattleUnit = BattleUnit.from_dict(saved)
		battle.units.append(unit)
		if not unit.defeated:
			battle.grid.place_unit(unit.id, unit.cell, unit.data.body)
	battle.objective_kind = source["objective_kind"]
	battle.objective_rounds = source["objective_rounds"]
	battle.result = source["result"]
	battle.active_id = source["active_id"]
	battle.can_move = source["can_move"]
	battle.can_act = source["can_act"]
	battle.history.assign(source["history"])
	for saved: Dictionary in source["turn_start"]:
		battle._turn_start.append(BattleUnit.from_dict(saved))
	for saved: Dictionary in source["previous_turn_start"]:
		battle._previous_turn_start.append(BattleUnit.from_dict(saved))
	return battle


# --- Questions about the battle ---------------------------------------------


func active_unit() -> BattleUnit:
	return units[active_id] if active_id != -1 else null


func unit_at(cell: Vector3i) -> BattleUnit:
	var id: int = grid.unit_at(cell)
	return units[id] if id != BattleGrid.NO_UNIT else null


## Units of one side that are still fighting.
func side_units(side: int) -> Array[BattleUnit]:
	return units.filter(
		func(unit: BattleUnit) -> bool: return unit.side == side and not unit.defeated
	)


## Mana to be in this cell when her turn ends, if she gets there by flying.
func flight_cost(unit: BattleUnit, to: Vector3i) -> int:
	var cost: int = 0 if unit.aloft else unit.data.take_off_cost
	if not grid.body_has_footing(to, unit.data.body):
		cost += hover_cost(to.y)
	return cost


static func hover_cost(altitude: int) -> int:
	return HOVER_COST + HOVER_COST_PER_ALTITUDE * altitude


## Where the unit can go. `ignore_mana` is for planning a long way ahead.
func move_map(unit: BattleUnit, move: int = -1, ignore_mana: bool = false) -> MoveMap:
	var friends: Dictionary[int, bool] = {}
	for friend: BattleUnit in side_units(unit.side):
		friends[friend.id] = true
	var distance: int = unit.move() if move < 0 else move
	# Someone in the air can only fly, so her walking map holds just her own cell.
	var map: MoveMap = MoveMap.build(
		grid, unit.id, unit.cell, unit.data.body, MoveMap.Mode.GROUND,
		0 if unit.aloft else distance, friends
	)
	if unit.can_be_aloft() or (unit.can_fly() and ignore_mana):
		var flight: MoveMap = MoveMap.build(
			grid, unit.id, unit.cell, unit.data.body, MoveMap.Mode.FLY, distance, friends
		)
		map.add_flight(flight, func(cell: Vector3i) -> bool:
			return ignore_mana or flight_cost(unit, cell) <= unit.mana)
	return map


## True where the unit could hit somebody with her basic attack next turn. Walls are
## not considered, so some of these cells may turn out to be safe.
func threatens(unit: BattleUnit) -> Callable:
	var attack_range: int = 1
	if not unit.data.ability_ids.is_empty():
		var basic: AbilityData = Content.ability(unit.data.ability_ids[0])
		attack_range = basic.reach if basic.aim == AbilityData.Aim.DIRECTION else basic.attack_range
	if unit.can_be_aloft():
		var total: int = unit.move() + attack_range
		return func(cell: Vector3i) -> bool: return unit.distance_to_cell(cell) <= total
	# Walkers cannot simply go up, so look at where they can really stand.
	var stands: Array[Vector3i] = move_map(unit).cells
	var top: Vector3i = unit.data.body - Vector3i.ONE
	return func(cell: Vector3i) -> bool:
		for stand: Vector3i in stands:
			var nearest: Vector3i = cell.clamp(stand, stand + top)
			if GridShapes.distance_between(nearest, cell) <= attack_range:
				return true
		return false


## Why the unit cannot use the ability now, as a text key, or "".
func ability_problem(unit: BattleUnit, ability: AbilityData) -> String:
	if ability.id not in unit.data.ability_ids:
		return "ERROR_UNKNOWN_ABILITY"
	if ability.is_ex and unit.ex < BattleUnit.FULL_EX:
		return "ERROR_EX_NOT_FULL"
	if unit.cooldowns.get(ability.id, 0) > 0:
		return "ERROR_ONCE" if ability.once_per_battle else "ERROR_COOLDOWN"
	if unit.mana < ability.mana_cost:
		return "ERROR_NO_MANA"
	return ""


## True if the ability can be aimed at this cell from where the unit is.
func can_target(unit: BattleUnit, ability: AbilityData, target: Vector3i) -> bool:
	match ability.aim:
		AbilityData.Aim.SELF, AbilityData.Aim.DIRECTION:
			return true
		AbilityData.Aim.UNIT:
			var other: BattleUnit = unit_at(target)
			if other == null or not can_affect(unit, ability, other):
				return false
		AbilityData.Aim.CELL:
			if not grid.contains(target) or grid.is_solid(target):
				return false
			# These need somewhere to stand.
			if ability.effects.any(func(effect: EffectData) -> bool:
				return (
					effect.kind == EffectData.Kind.REVIVE
					or (effect.kind == EffectData.Kind.MOVE and effect.push == EffectData.Push.CASTER_TO_CELL)
				)
			) and unit_at(target) != null:
				return false
			var is_warp: bool = ability.effects.any(func(effect: EffectData) -> bool:
				return effect.kind == EffectData.Kind.MOVE and effect.push == EffectData.Push.CASTER_TO_CELL)
			if is_warp and not unit.aloft and not grid.body_has_footing(target, unit.data.body):
				if unit.mana < ability.mana_cost + unit.data.take_off_cost:
					return false
	return unit.distance_to_cell(target) <= ability.attack_range and (
		not ability.needs_sight or can_unit_see(unit, target)
	)


func can_unit_see(unit: BattleUnit, target: Vector3i) -> bool:
	for cell: Vector3i in unit.cells():
		if GridSight.can_see(grid, cell, target):
			return true
	return false


static func can_affect(unit: BattleUnit, ability: AbilityData, other: BattleUnit) -> bool:
	match ability.affects:
		AbilityData.Affects.ENEMIES:
			return other.side != unit.side
		AbilityData.Affects.ALLIES:
			return other.side == unit.side
	return true


## Every cell the ability would touch.
func affected_cells(
	unit: BattleUnit, ability: AbilityData, target: Vector3i, direction: Vector3i
) -> Array[Vector3i]:
	if ability.shape == GridShapes.Shape.CHAIN:
		var candidates: Array[Vector3i] = []
		for other: BattleUnit in units:
			if not other.defeated and can_affect(unit, ability, other) and target not in other.cells():
				candidates.append(other.cell)
		return GridShapes.chain(grid, target, candidates, ability.reach, ability.chain_count)
	var origin: Vector3i = target
	if ability.aim == AbilityData.Aim.SELF or GridShapes.starts_at_caster(ability.shape):
		origin = unit.cell
	return GridShapes.cells(grid, ability.shape, origin, direction, ability.reach, ability.width)


## Units the ability would touch.
func affected_units(
	unit: BattleUnit, ability: AbilityData, cells: Array[Vector3i]
) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	for cell: Vector3i in cells:
		var other: BattleUnit = unit_at(cell)
		if other and other not in found and can_affect(unit, ability, other):
			found.append(other)
	return found


## The cell to aim at when attacking `target` from `from`: its weak spot if that can be
## hit from there, or else its nearest cell.
func aim_cell(ability: AbilityData, from: Vector3i, target: BattleUnit) -> Vector3i:
	var best: Vector3i = from.clamp(target.cell, target.cell + target.data.body - Vector3i.ONE)
	var best_distance: int = ability.attack_range + 1
	for part: Vector3i in target.data.weak_spot:
		var cell: Vector3i = target.cell + part
		var distance: int = GridShapes.distance_between(from, cell)
		if distance < best_distance and from.y >= cell.y and (
			not ability.needs_sight or GridSight.can_see(grid, from, cell)
		):
			best = cell
			best_distance = distance
	return best


## An attack on one cell reaches a weak spot only from the same altitude or above. An
## area reaches it by covering it.
static func hits_weak_spot(
	source: BattleUnit, ability: AbilityData, target: BattleUnit, cells: Array[Vector3i]
) -> bool:
	for part: Vector3i in target.data.weak_spot:
		var cell: Vector3i = target.cell + part
		if cell in cells and (ability.shape != GridShapes.Shape.SINGLE or source.cell.y >= cell.y):
			return true
	return false


## What would happen if the active unit went to `stand` and used an ability now.
## Uses the real rules on a copy, so it always matches the real result. `skip_wind_up`
## shows what an ability that winds up would do if everyone stayed where they are.
func forecast(
	stand: Vector3i, command: Dictionary, flies: bool = false, skip_wind_up: bool = false
) -> Array[Dictionary]:
	var trial: Battle = copy()
	trial._go(trial.active_unit(), stand, flies)
	trial._events = []
	trial.last_error = trial._use_ability(command, skip_wind_up)
	return trial._events


## Damage before shields, for one damage effect.
func damage_for(
	source: BattleUnit, target: BattleUnit, effect: EffectData, is_spell: bool,
	is_weak_spot: bool = false
) -> int:
	var guard: int = target.resistance() if is_spell else target.defence()
	var height: int = maxi(0, source.cell.y - target.cell.y)
	var power: int = effect.power + effect.power_per_height * height
	var amount: float = _stat(source, effect.stat) * power / 100.0
	amount *= 100.0 / (100.0 + guard)
	if STRONG_AGAINST.get(source.data.element, -1) == target.data.element:
		amount *= STRONG_PERCENT / 100.0
	elif STRONG_AGAINST.get(target.data.element, -1) == source.data.element:
		amount *= WEAK_PERCENT / 100.0
	if in_cover(source, target):
		amount *= COVER_PERCENT / 100.0
	if is_diving(source):
		amount *= DIVE_PERCENT / 100.0
	if is_weak_spot:
		amount *= WEAK_SPOT_PERCENT / 100.0
	return maxi(1, roundi(amount))


static func is_diving(unit: BattleUnit) -> bool:
	return unit.descended >= DIVE_CELLS


## Large units are too big to hide.
func in_cover(source: BattleUnit, target: BattleUnit) -> bool:
	if target.has_status_cover():
		return true
	return target.data.body == Vector3i.ONE and GridSight.has_cover(grid, source.cell, target.cell)


# --- Playing the battle -----------------------------------------------------


## Starts the first turn. Call once, after create().
func begin() -> Array[Dictionary]:
	_events = []
	_start_next_turn()
	return _events


## Carries out a command for the active unit. A refused command changes nothing,
## returns no events and sets `last_error`.
func execute(command: Dictionary) -> Array[Dictionary]:
	_events = []
	if result != Result.ONGOING or active_id == -1:
		last_error = "ERROR_BATTLE_OVER"
		return _events
	match command["type"]:
		"move":
			last_error = _move(command)
		"ability":
			last_error = _use_ability(command)
			if last_error == "":
				_before_move = null
		"wait":
			last_error = ""
			can_move = false
			can_act = false
		_:
			last_error = "ERROR_UNKNOWN_COMMAND"
	if last_error != "":
		return _events
	history.append(command.duplicate())
	_check_result()
	if result == Result.ONGOING:
		var is_done: bool = not can_act and not can_move
		if active_unit().defeated:
			_start_next_turn()
		elif is_done:
			_end_turn()
	return _events


func can_undo() -> bool:
	return _before_move != null


## Takes back the last move. Not possible once the unit has acted.
func undo_move() -> bool:
	if _before_move == null:
		return false
	var earlier: Battle = _before_move
	grid = earlier.grid
	timeline = earlier.timeline
	units = earlier.units
	active_id = earlier.active_id
	can_move = earlier.can_move
	can_act = earlier.can_act
	history = earlier.history
	_before_move = null
	return true


func _emit(type: String, details: Dictionary = {}) -> void:
	details["type"] = type
	_events.append(details)


func _move(command: Dictionary) -> String:
	if not can_move:
		return "ERROR_ALREADY_MOVED"
	var unit: BattleUnit = active_unit()
	var to: Vector3i = command["to"]
	var map: MoveMap = move_map(unit)
	if to == unit.cell or not map.can_stop(to):
		return "ERROR_CANNOT_REACH"
	_before_move = copy() if can_act else null
	var path: Array[Vector3i] = map.path_to(to)
	_go(unit, to, map.needs_flight(to))
	_face(unit, path[-2], to)
	can_move = false
	_emit("moved", {"unit": unit.id, "path": path, "facing": unit.facing})
	_trigger(PassiveData.Trigger.ALLY_MOVED, unit)
	return ""


## Goes to a cell on foot or by flying. She lands when there is something to stand on.
func _go(unit: BattleUnit, to: Vector3i, flies: bool) -> void:
	if flies:
		if not unit.aloft:
			_take_off(unit)
		unit.descended += maxi(0, unit.cell.y - to.y)
	_place(unit, to)
	if grid.body_has_footing(to, unit.data.body):
		unit.aloft = false


func _take_off(unit: BattleUnit) -> void:
	unit.mana -= unit.data.take_off_cost
	unit.aloft = true
	_emit("took_off", {"unit": unit.id, "mana": unit.mana, "cost": unit.data.take_off_cost})


func _use_ability(command: Dictionary, skip_wind_up: bool = false) -> String:
	if not can_act:
		return "ERROR_ALREADY_ACTED"
	var unit: BattleUnit = active_unit()
	var ability_id: String = command["id"]
	if not Content.has_ability(ability_id):
		return "ERROR_UNKNOWN_ABILITY"
	var ability: AbilityData = Content.ability(ability_id)
	var problem: String = ability_problem(unit, ability)
	if problem != "":
		return problem
	var target: Vector3i = command.get("target", unit.cell)
	var direction: Vector3i = command.get("direction", Vector3i.UP)
	if not can_target(unit, ability, target):
		return "ERROR_BAD_TARGET"

	can_act = ability.is_quick
	unit.mana -= ability.mana_cost
	if ability.is_ex:
		unit.ex = 0
	else:
		_gain_ex(unit, EX_FOR_ACTING)
	if ability.once_per_battle:
		unit.cooldowns[ability.id] = NEVER_AGAIN
	elif ability.cooldown > 0:
		# The rest of this turn does not count towards the wait.
		unit.cooldowns[ability.id] = ability.cooldown + 1
	var cells: Array[Vector3i] = affected_cells(unit, ability, target, direction)
	if ability.aim == AbilityData.Aim.DIRECTION:
		_face(unit, unit.cell, unit.cell + direction)
	elif ability.aim != AbilityData.Aim.SELF:
		_face(unit, unit.cell, target)
	if ability.winds_up and not skip_wind_up:
		unit.charging = {
			"ability": ability.id, "target": target, "direction": direction, "cells": cells,
		}
		_emit("winding_up", {
			"unit": unit.id, "ability": ability.id, "cells": cells, "facing": unit.facing,
		})
		return ""
	_carry_out(unit, ability, target, cells)
	return ""


func _carry_out(
	unit: BattleUnit, ability: AbilityData, target: Vector3i, cells: Array[Vector3i]
) -> void:
	_emit("ability_used", {
		"unit": unit.id, "ability": ability.id, "target": target, "cells": cells,
		"facing": unit.facing, "mana": unit.mana, "ex": unit.ex,
	})
	var targets: Array[BattleUnit] = affected_units(unit, ability, cells)
	if ability.is_spell:
		targets = _without_nullified(unit, targets)
	for effect: EffectData in ability.effects:
		_apply_effect(unit, targets, cells, effect, ability.is_spell, target, ability)
	_emit("ability_finished", {"unit": unit.id})
	if ability.is_spell:
		_trigger(PassiveData.Trigger.SPELL_CAST, unit)


func _start_next_turn() -> void:
	while result == Result.ONGOING:
		var round_before: int = timeline.round_number()
		active_id = timeline.start_next_turn()
		if active_id == -1:
			return
		var round_now: int = timeline.round_number()
		if round_now != round_before:
			_emit("round_started", {"round": round_now})
			_check_result()
			if result != Result.ONGOING:
				return
		_before_move = null
		can_move = true
		can_act = true
		var unit: BattleUnit = active_unit()
		_previous_turn_start = _turn_start
		_turn_start = []
		for each: BattleUnit in units:
			_turn_start.append(each.copy())
		_emit("turn_started", {"unit": unit.id})
		_begin_unit_turn(unit)
		_check_result()
		if result != Result.ONGOING:
			return
		if unit.defeated:
			continue
		if not unit.loses_turn():
			return
		_emit("turn_lost", {"unit": unit.id})
		_finish_unit_turn(unit)
		_check_result()


func _begin_unit_turn(unit: BattleUnit) -> void:
	if unit.airborne:
		unit.airborne = false
		_drop(unit)
	for status: BattleUnit.Status in unit.statuses.duplicate():
		if status.data.damage_percent > 0 and not unit.defeated:
			@warning_ignore("integer_division")
			var amount: int = unit.data.max_hp * status.data.damage_percent * status.stacks / 100
			_hurt(null, unit, maxi(1, amount), {"cause": "status", "status": status.data.id})
	if unit.defeated:
		return
	for ability_id: String in unit.cooldowns.keys():
		unit.cooldowns[ability_id] -= 1
		if unit.cooldowns[ability_id] <= 0:
			unit.cooldowns.erase(ability_id)
	unit.mana = mini(unit.data.max_mana, unit.mana + unit.data.mana_regen)
	_trigger(PassiveData.Trigger.TURN_STARTED, unit)
	if not unit.charging.is_empty():
		_strike_after_wind_up(unit)


## Strikes the cells that were marked, wherever everyone is now. A unit that loses its
## turn loses the attack as well.
func _strike_after_wind_up(unit: BattleUnit) -> void:
	var charged: Dictionary = unit.charging
	unit.charging = {}
	if unit.loses_turn():
		return
	var ability_id: String = charged["ability"]
	var target: Vector3i = charged["target"]
	var cells: Array[Vector3i] = []
	cells.assign(charged["cells"] as Array)
	_carry_out(unit, Content.ability(ability_id), target, cells)


func _end_turn() -> void:
	_finish_unit_turn(active_unit())
	_check_result()
	_start_next_turn()


func _finish_unit_turn(unit: BattleUnit) -> void:
	_before_move = null
	if unit.aloft and not unit.defeated:
		_pay_to_hover(unit)
	for cell: Vector3i in unit.cells():
		if grid.kind(cell) == BattleGrid.Cell.HAZARD:
			@warning_ignore("integer_division")
			_hurt(null, unit, unit.data.max_hp * HAZARD_PERCENT / 100, {"cause": "hazard"})
			break
	for status: BattleUnit.Status in unit.statuses.duplicate():
		if status.fresh:
			status.fresh = false
			continue
		status.turns -= 1
		if status.turns <= 0:
			_remove_status(unit, status)
	unit.descended = 0
	_emit("turn_ended", {"unit": unit.id})
	timeline.finish_turn()
	active_id = -1


func _pay_to_hover(unit: BattleUnit) -> void:
	var cost: int = hover_cost(unit.cell.y)
	if unit.mana >= cost:
		unit.mana -= cost
		_emit("hovered", {"unit": unit.id, "mana": unit.mana, "cost": cost})
		return
	# Out of mana, she glides down unhurt.
	var from: Vector3i = unit.cell
	var to: Vector3i = grid.landing_cell(unit.id, from, unit.data.body)
	if to.y < 0 or not grid.body_has_footing(to, unit.data.body):
		to = _nearest_standing_cell(unit)
	if to == from:
		return
	unit.mana = 0
	unit.aloft = false
	_place(unit, to)
	_emit("glided_down", {"unit": unit.id, "path": [from, to], "mana": 0})


func _check_result() -> void:
	if result != Result.ONGOING:
		return
	var girls: Array[BattleUnit] = units.filter(func(unit: BattleUnit) -> bool:
		return unit.controlled and not unit.defeated)
	var has_controlled: bool = units.any(func(unit: BattleUnit) -> bool: return unit.controlled)
	# Battles between two computer teams have no controlled units.
	if side_units(PLAYER).is_empty() or (has_controlled and girls.is_empty()):
		result = Result.LOST
	else:
		var enemies: Array[BattleUnit] = side_units(ENEMY)
		var is_won: bool = enemies.is_empty()
		match objective_kind:
			BattleObjective.Kind.DEFEAT_TARGET:
				is_won = is_won or not enemies.any(
					func(unit: BattleUnit) -> bool: return unit.is_target
				)
			BattleObjective.Kind.SURVIVE:
				is_won = is_won or timeline.round_number() > objective_rounds
		if is_won:
			result = Result.WON
	if result != Result.ONGOING:
		_emit("battle_ended", {"result": result})


# --- Effects ----------------------------------------------------------------


func _apply_effect(
	source: BattleUnit, targets: Array[BattleUnit], cells: Array[Vector3i],
	effect: EffectData, is_spell: bool, aimed_at: Vector3i = Vector3i.ZERO,
	ability: AbilityData = null
) -> void:
	match effect.kind:
		EffectData.Kind.TERRAIN:
			_change_terrain(cells, effect)
			return
		EffectData.Kind.SUMMON:
			_summon(source, cells, effect.summon_id)
			return
		EffectData.Kind.REVIVE:
			_revive(source, aimed_at, effect.power)
			return
		EffectData.Kind.REWIND:
			_rewind(source)
			return
		EffectData.Kind.MOVE:
			if effect.push == EffectData.Push.CASTER_TO_CELL:
				_warp(source, aimed_at)
				return
	var receivers: Array[BattleUnit] = targets
	match effect.to:
		EffectData.To.SELF:
			receivers = [source]
		EffectData.To.ENEMIES:
			receivers = targets.filter(func(unit: BattleUnit) -> bool: return unit.side != source.side)
		EffectData.To.ALLIES:
			receivers = targets.filter(func(unit: BattleUnit) -> bool: return unit.side == source.side)
	for target: BattleUnit in receivers:
		if target.defeated or not _condition_holds(source, target, effect):
			continue
		match effect.kind:
			EffectData.Kind.DAMAGE:
				var is_weak_spot: bool = ability != null and hits_weak_spot(source, ability, target, cells)
				_hurt(source, target, damage_for(source, target, effect, is_spell, is_weak_spot), {
					"cause": "ability", "cover": in_cover(source, target),
					"dive": is_diving(source), "weak_spot": is_weak_spot,
				})
			EffectData.Kind.HEAL:
				_heal(target, roundi(_stat(source, effect.stat) * effect.power / 100.0))
			EffectData.Kind.SHIELD:
				# Shields do not add up. The larger one stays.
				var shield: int = roundi(_stat(source, effect.stat) * effect.power / 100.0)
				target.shield = maxi(target.shield, shield)
				_emit("shielded", {"unit": target.id, "shield": target.shield})
			EffectData.Kind.STATUS:
				_add_status(source, target, Content.status(effect.status_id), effect.turns)
			EffectData.Kind.CLEANSE:
				for status: BattleUnit.Status in target.statuses.duplicate():
					if not status.data.helpful:
						_remove_status(target, status)
			EffectData.Kind.MOVE:
				_push(source, target, effect)
			EffectData.Kind.TIMELINE:
				_shift_turn(target, effect)
			EffectData.Kind.RESOURCE:
				if effect.gauge == EffectData.Gauge.EX:
					_gain_ex(target, effect.power)
				else:
					target.mana = clampi(target.mana + effect.power, 0, target.data.max_mana)
				_emit("gauges_changed", {"unit": target.id, "mana": target.mana, "ex": target.ex})


func _condition_holds(source: BattleUnit, target: BattleUnit, effect: EffectData) -> bool:
	match effect.when:
		EffectData.When.CASTER_IS_ABOVE:
			return source.cell.y > target.cell.y + target.data.body.y - 1
		EffectData.When.CASTER_IS_BELOW:
			return source.cell.y + source.data.body.y - 1 < target.cell.y
		EffectData.When.TARGET_IS_AIRBORNE:
			return target.airborne
		EffectData.When.TARGET_BELOW_HALF_HP:
			return target.hp * 2 < target.data.max_hp
		EffectData.When.TARGET_HAS_STATUS:
			return target.find_status(effect.when_status) != null
		EffectData.When.TARGET_IS_GROUNDED:
			return not target.aloft
		EffectData.When.TARGET_IS_IN_THE_AIR:
			return target.aloft or target.airborne
	return true


func _without_nullified(source: BattleUnit, targets: Array[BattleUnit]) -> Array[BattleUnit]:
	var remaining: Array[BattleUnit] = []
	for target: BattleUnit in targets:
		var is_nullified: bool = false
		if target.side != source.side:
			for status: BattleUnit.Status in target.statuses:
				if status.data.nullifies_spell:
					_emit("nullified", {"unit": target.id})
					_remove_status(target, status)
					is_nullified = true
					break
		if not is_nullified:
			remaining.append(target)
	return remaining


static func _stat(unit: BattleUnit, stat: EffectData.Stat) -> int:
	match stat:
		EffectData.Stat.MAGIC:
			return unit.magic()
		EffectData.Stat.DEFENCE:
			return unit.defence()
		EffectData.Stat.MAX_HP:
			return unit.data.max_hp
	return unit.attack()


func _hurt(source: BattleUnit, target: BattleUnit, amount: int, details: Dictionary) -> void:
	if target.defeated:
		return
	var absorbed: int = mini(target.shield, amount)
	target.shield -= absorbed
	target.hp = maxi(0, target.hp - (amount - absorbed))
	var next_phase: bool = false
	if target.data.next_phase_id != "":
		# One attack cannot skip a phase.
		var line: int = maxi(1, roundi(target.data.max_hp * target.data.next_phase_at / 100.0))
		next_phase = target.hp <= line
		target.hp = maxi(target.hp, line)
	_gain_ex(target, EX_FOR_BEING_HIT)
	details.merge({
		"unit": target.id, "amount": amount, "absorbed": absorbed, "hp": target.hp,
		"shield": target.shield, "ex": target.ex, "source": source.id if source else -1,
	})
	_emit("damaged", details)
	if next_phase:
		_enter_next_phase(target)
	for status: BattleUnit.Status in target.statuses.duplicate():
		if status.data.ends_when_hurt:
			_remove_status(target, status)
	if target.hp == 0:
		_defeat(target)
		if source and source.side != target.side:
			_gain_ex(source, EX_FOR_DEFEATING)
			_trigger(PassiveData.Trigger.DEFEATED_OPPONENT, source, target)
		return
	_trigger(PassiveData.Trigger.WAS_HIT, target, source)
	if source and details["cause"] == "ability":
		_follow_up(source, target)


## The unit changes its abilities and behaviour, and shakes off whatever hinders it.
func _enter_next_phase(unit: BattleUnit) -> void:
	unit.data = Content.unit(unit.data.next_phase_id).with_loadout(unit.data.loadout)
	unit.hp = mini(unit.hp, unit.data.max_hp)
	unit.charging = {}
	unit.cooldowns.clear()
	for status: BattleUnit.Status in unit.statuses.duplicate():
		if not status.data.helpful:
			_remove_status(unit, status)
	timeline.set_speed(unit.id, unit.speed())
	_emit("phase_changed", {"unit": unit.id, "name": unit.data.name_key})


## Lets units that prepared a strike on the target join in.
func _follow_up(source: BattleUnit, target: BattleUnit) -> void:
	for status: BattleUnit.Status in target.statuses.duplicate():
		if status.data.follow_up_power == 0 or status.source in [-1, source.id] or target.defeated:
			continue
		var striker: BattleUnit = units[status.source]
		if striker.defeated or striker.side != source.side:
			continue
		_remove_status(target, status)
		var strike := EffectData.new()
		strike.power = status.data.follow_up_power
		_emit("follow_up", {"unit": striker.id, "target": target.id, "status": status.data.id})
		_hurt(striker, target, damage_for(striker, target, strike, false), {
			"cause": "follow_up", "cover": in_cover(striker, target),
		})


func _heal(target: BattleUnit, amount: int) -> void:
	var healed: int = mini(amount, target.data.max_hp - target.hp)
	target.hp += healed
	_emit("healed", {"unit": target.id, "amount": healed, "hp": target.hp})


## A magical girl's transformation breaks and she is evacuated, out of the battle.
func _defeat(unit: BattleUnit, fell: bool = false) -> void:
	unit.defeated = true
	unit.defeat_order = units.filter(func(each: BattleUnit) -> bool: return each.defeated).size()
	unit.hp = 0
	unit.shield = 0
	unit.statuses.clear()
	unit.aloft = false
	unit.charging = {}
	grid.remove_unit(unit.id, unit.cell, unit.data.body)
	timeline.remove(unit.id)
	_emit("defeated", {"unit": unit.id, "fell": fell})


func _gain_ex(unit: BattleUnit, amount: int) -> void:
	unit.ex = clampi(unit.ex + amount, 0, BattleUnit.FULL_EX)


func _revive(source: BattleUnit, cell: Vector3i, hp_percent: int) -> void:
	var fallen: BattleUnit = null
	for unit: BattleUnit in units:
		var is_ally: bool = unit.defeated and unit.side == source.side and unit.controlled
		if is_ally and (fallen == null or unit.defeat_order > fallen.defeat_order):
			fallen = unit
	if fallen == null or not grid.fits(fallen.id, cell, fallen.data.body):
		return
	fallen.cell = cell
	@warning_ignore("integer_division")
	_bring_back(fallen, maxi(1, fallen.data.max_hp * hp_percent / 100))
	_settle(fallen)


func _bring_back(unit: BattleUnit, hp: int) -> void:
	unit.defeated = false
	unit.airborne = false
	unit.hp = hp
	grid.place_unit(unit.id, unit.cell, unit.data.body)
	timeline.add(unit.id, unit.speed(), unit.side * 100 + unit.slot)
	_emit("revived", {"unit": unit.id, "cell": unit.cell, "hp": unit.hp})


## Restores HP, shields, statuses and places to what they were before the previous
## turn, and brings back allies defeated in it. Enemies and turn order do not change.
func _rewind(source: BattleUnit) -> void:
	for earlier: BattleUnit in _previous_turn_start:
		var unit: BattleUnit = units[earlier.id]
		if unit.side != source.side or earlier.defeated:
			continue
		var place: Vector3i = unit.cell
		if grid.fits(unit.id, earlier.cell, unit.data.body):
			place = earlier.cell
		elif unit.defeated:
			# Someone stands there now, so she returns to the nearest free cell.
			place = _nearest_free_cell(unit, earlier.cell)
		if unit.defeated:
			unit.cell = place
			_bring_back(unit, earlier.hp)
		else:
			_place(unit, place)
		unit.hp = earlier.hp
		unit.shield = earlier.shield
		unit.statuses.clear()
		for status: BattleUnit.Status in earlier.statuses:
			unit.statuses.append(status.copy())
		timeline.set_speed(unit.id, unit.speed())
		_emit("rewound", {
			"unit": unit.id, "cell": unit.cell, "hp": unit.hp, "shield": unit.shield,
		})
		unit.aloft = earlier.aloft
		_settle(unit)


func _nearest_free_cell(unit: BattleUnit, around: Vector3i) -> Vector3i:
	var best: Vector3i = around
	var best_distance: int = 1000
	for i: int in grid.kinds.size():
		var cell: Vector3i = grid.cell_at(i)
		var apart: int = GridShapes.distance_between(cell, around)
		if apart < best_distance and grid.fits(unit.id, cell, unit.data.body):
			best = cell
			best_distance = apart
	return best


func _add_status(source: BattleUnit, target: BattleUnit, data: StatusData, turns: int) -> void:
	var status: BattleUnit.Status = target.find_status(data.id)
	if status:
		status.stacks = mini(status.stacks + 1, data.max_stacks)
		status.turns = maxi(status.turns, turns)
	else:
		status = BattleUnit.Status.new()
		status.data = data
		status.turns = turns
		target.statuses.append(status)
	status.fresh = target.id == active_id
	status.source = source.id
	timeline.set_speed(target.id, target.speed())
	_emit("status_added", {
		"unit": target.id, "status": data.id, "turns": status.turns, "stacks": status.stacks,
	})


func _remove_status(unit: BattleUnit, status: BattleUnit.Status) -> void:
	unit.statuses.erase(status)
	timeline.set_speed(unit.id, unit.speed())
	_emit("status_removed", {"unit": unit.id, "status": status.data.id})


func _shift_turn(target: BattleUnit, effect: EffectData) -> void:
	match effect.shift:
		EffectData.Shift.ADVANCE:
			timeline.advance(target.id, effect.power / 100.0)
		EffectData.Shift.DELAY:
			timeline.delay(target.id, effect.power / 100.0)
		EffectData.Shift.IMMEDIATE:
			timeline.act_immediately(target.id)
		EffectData.Shift.EXTRA_TURN:
			timeline.add_extra_turn(target.id)
	_emit("turn_shifted", {"unit": target.id, "shift": effect.shift, "power": effect.power})


func _summon(source: BattleUnit, cells: Array[Vector3i], unit_id: String) -> void:
	var data: UnitData = Content.unit(unit_id)
	for cell: Vector3i in cells:
		if grid.fits(BattleGrid.NO_UNIT, cell, data.body):
			var unit: BattleUnit = add_unit(data, source.side, cell, false)
			_emit("summoned", {"unit": unit.id, "cell": cell})
			_settle(unit)


func _trigger(
	trigger: PassiveData.Trigger, subject: BattleUnit, other: BattleUnit = null
) -> void:
	if _in_passive:
		return
	_in_passive = true
	var is_about_others: bool = trigger in [
		PassiveData.Trigger.ALLY_MOVED, PassiveData.Trigger.SPELL_CAST,
	]
	for bearer: BattleUnit in units:
		if bearer.defeated:
			continue
		if is_about_others:
			if bearer == subject:
				continue
			if trigger == PassiveData.Trigger.ALLY_MOVED and bearer.side != subject.side:
				continue
		elif bearer != subject:
			continue
		for passive_id: String in bearer.data.passive_ids:
			var passive: PassiveData = Content.passive(passive_id)
			if passive.trigger != trigger:
				continue
			var cause: BattleUnit = subject if is_about_others else other
			if passive.within > 0 and cause and bearer.distance_to(cause) > passive.within:
				continue
			_emit("passive_used", {"unit": bearer.id, "passive": passive.id})
			var targets: Array[BattleUnit] = []
			if cause:
				targets.append(cause)
			for effect: EffectData in passive.effects:
				_apply_effect(bearer, targets, [], effect, false)
	_in_passive = false


# --- Moving units and terrain -----------------------------------------------


func _place(unit: BattleUnit, to: Vector3i) -> void:
	grid.remove_unit(unit.id, unit.cell, unit.data.body)
	unit.cell = to
	grid.place_unit(unit.id, to, unit.data.body)


func _face(unit: BattleUnit, from: Vector3i, to: Vector3i) -> void:
	var delta: Vector3i = to - from
	if delta.x == 0 and delta.z == 0:
		return
	if absi(delta.x) >= absi(delta.z):
		unit.facing = Vector3i(signi(delta.x), 0, 0)
	else:
		unit.facing = Vector3i(0, 0, signi(delta.z))


func _push(source: BattleUnit, target: BattleUnit, effect: EffectData) -> void:
	if effect.push == EffectData.Push.CASTER_TO_TARGET:
		_leap(source, target)
		return
	if target.data.body != Vector3i.ONE:
		_emit("push_resisted", {"unit": target.id})
		return
	var direction: Vector3i = _push_direction(source, target, effect.push)
	if direction == Vector3i.ZERO:
		return
	var path: Array[Vector3i] = [target.cell]
	var left: int = effect.distance
	while left > 0 and grid.fits(target.id, target.cell + direction, target.data.body):
		_place(target, target.cell + direction)
		path.append(target.cell)
		left -= 1
	if direction == Vector3i.UP:
		var catches_herself: bool = target.can_be_aloft()
		target.airborne = path.size() > 1 and not catches_herself or target.airborne
	elif direction == Vector3i.DOWN and grid.body_has_footing(target.cell, target.data.body):
		target.airborne = false
	if path.size() > 1:
		_emit("pushed", {"unit": target.id, "path": path})
	if left > 0:
		_impact(source, target, target.cell + direction, left)
	_settle(target)


static func _push_direction(
	source: BattleUnit, target: BattleUnit, push: EffectData.Push
) -> Vector3i:
	match push:
		EffectData.Push.UP:
			return Vector3i.UP
		EffectData.Push.DOWN:
			return Vector3i.DOWN
	var delta: Vector3i = target.cell - source.cell
	var away: Vector3i = source.facing
	if delta.x != 0 or delta.z != 0:
		if absi(delta.x) >= absi(delta.z):
			away = Vector3i(signi(delta.x), 0, 0)
		else:
			away = Vector3i(0, 0, signi(delta.z))
	return away if push == EffectData.Push.AWAY else -away


## A pushed unit hits terrain, the ground or another unit. The edge of the map is
## open air, so nothing is hit there.
func _impact(source: BattleUnit, target: BattleUnit, obstacle: Vector3i, left: int) -> void:
	var strength: int = maxi(source.attack(), source.magic())
	@warning_ignore("integer_division")
	var amount: int = maxi(1, strength * IMPACT_PERCENT * left / 100)
	var details: Dictionary = {"cause": "impact"}
	if not grid.contains(obstacle):
		if obstacle.y < 0 and grid.has_floor:
			_hurt(source, target, amount, details)
		return
	var other: BattleUnit = unit_at(obstacle)
	if other:
		# The one that is hit takes half.
		@warning_ignore("integer_division")
		_hurt(source, other, maxi(1, amount / 2), details.duplicate())
	_hurt(source, target, amount, details)
	if grid.is_solid(obstacle):
		_damage_terrain(obstacle, amount)
		_settle_everyone()


func _leap(source: BattleUnit, target: BattleUnit) -> void:
	var best: Vector3i = source.cell
	var best_distance: int = source.distance_to(target)
	var best_is_firm: bool = false
	for cell: Vector3i in target.cells():
		for direction: Vector3i in BattleGrid.DIRECTIONS:
			var beside: Vector3i = cell + direction
			var apart: int = GridShapes.distance_between(source.cell, beside)
			if apart >= source.distance_to(target) or not grid.fits(source.id, beside, source.data.body):
				continue
			# Someone on the ground prefers to land where she can stand.
			var is_firm: bool = not source.aloft and grid.body_has_footing(beside, source.data.body)
			if best == source.cell or (is_firm and not best_is_firm) or (
				is_firm == best_is_firm and apart < best_distance
			):
				best = beside
				best_distance = apart
				best_is_firm = is_firm
	if best == source.cell:
		return
	var path: Array[Vector3i] = [source.cell, best]
	_place(source, best)
	_emit("leaped", {"unit": source.id, "path": path})
	_settle(source)


func _warp(source: BattleUnit, to: Vector3i) -> void:
	if not grid.fits(source.id, to, source.data.body):
		return
	var path: Array[Vector3i] = [source.cell, to]
	_place(source, to)
	_emit("warped", {"unit": source.id, "path": path})
	_settle(source)


## Call after a unit or the terrain was moved by something else than its own movement.
## A unit with nothing under it drops, unless it can fly and has the mana to take off.
func _settle(unit: BattleUnit) -> void:
	if unit.defeated or unit.airborne:
		return
	if grid.body_has_footing(unit.cell, unit.data.body):
		unit.aloft = false
	elif not unit.aloft and unit.can_be_aloft():
		_take_off(unit)
	elif not unit.aloft:
		_drop(unit)


func _settle_everyone() -> void:
	for unit: BattleUnit in units:
		_settle(unit)


func _drop(unit: BattleUnit) -> void:
	var from: Vector3i = unit.cell
	var to: Vector3i = grid.landing_cell(unit.id, from, unit.data.body)
	if to == from:
		return
	if to.y < 0:
		# Water washes everyone ashore. Only those who can fly get back from the open sky.
		var ashore: Vector3i = from
		if grid.has_floor or unit.can_fly():
			ashore = _nearest_standing_cell(unit)
		if ashore == from:
			_emit("fell", {"unit": unit.id, "path": [from, to]})
			_defeat(unit, true)
			return
		_place(unit, ashore)
		_emit("fell", {"unit": unit.id, "path": [from, Vector3i(from.x, 0, from.z), ashore]})
		_hurt_by_fall(unit, SWEPT_AWAY_CELLS)
		return
	_place(unit, to)
	_emit("fell", {"unit": unit.id, "path": [from, to]})
	var height: int = from.y - to.y
	if height > 1:
		_hurt_by_fall(unit, height - 1)


func _hurt_by_fall(unit: BattleUnit, cells: int) -> void:
	@warning_ignore("integer_division")
	var amount: int = unit.data.max_hp * FALL_PERCENT * cells / 100
	_hurt(null, unit, maxi(1, amount), {"cause": "fall"})


## The nearest free place to stand, or the unit's own cell if there is none.
func _nearest_standing_cell(unit: BattleUnit) -> Vector3i:
	var best: Vector3i = unit.cell
	var best_distance: int = 1000
	for i: int in grid.kinds.size():
		var cell: Vector3i = grid.cell_at(i)
		var distance: int = GridShapes.distance_between(cell, unit.cell)
		if distance < best_distance and distance > 0:
			if grid.fits(unit.id, cell, unit.data.body) and grid.body_has_footing(cell, unit.data.body):
				best = cell
				best_distance = distance
	return best


func _change_terrain(cells: Array[Vector3i], effect: EffectData) -> void:
	for cell: Vector3i in cells:
		match effect.terrain:
			EffectData.Terrain.DAMAGE:
				_damage_terrain(cell, effect.power)
			EffectData.Terrain.MAKE_PLATFORM:
				if grid.kind(cell) in [BattleGrid.Cell.OPEN, BattleGrid.Cell.WATER]:
					_set_terrain(cell, BattleGrid.Cell.PLATFORM, effect.power)
			EffectData.Terrain.MAKE_WALL:
				if grid.kind(cell) == BattleGrid.Cell.OPEN and unit_at(cell) == null:
					_set_terrain(cell, BattleGrid.Cell.SOLID, effect.power)
	_settle_everyone()


func _damage_terrain(cell: Vector3i, amount: int) -> void:
	if grid.damage_cell(cell, amount):
		_emit("terrain_changed", {"cell": cell, "kind": BattleGrid.Cell.OPEN})


func _set_terrain(cell: Vector3i, kind: BattleGrid.Cell, durability: int) -> void:
	grid.set_cell(cell, kind, durability)
	_emit("terrain_changed", {"cell": cell, "kind": kind})
