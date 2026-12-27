class_name BattleAi
extends RefCounted
## Chooses turns for enemies, soldiers and simulated players.
##
## It lists sensible places and targets, plays the promising ones with the real rules
## on a copy, and keeps the best. AiData says what each kind of unit cares about.

const STATUS_VALUE: float = 9.0
const PUSH_VALUE: float = 3.0
## Value of moving a turn by a full gauge.
const SHIFT_VALUE: float = 40.0
const FOCUS_VALUE: float = 500.0
const MANA_VALUE: float = 0.12
## Cost of each point of mana spent on flying.
const FLIGHT_VALUE: float = 0.5
## An attack that everyone sees coming is worth less.
const WIND_UP_VALUE: float = 0.6
const EX_VALUE: float = 10.0
## Cost of standing where a foe can attack, for each point of its better attacking stat.
const DANGER_VALUE: float = 0.25
## Far enough to walk around anything on the largest map.
const LONG_MOVE: int = 60


## One way to spend a turn.
class Option:
	extends RefCounted
	var stand: Vector3i
	## Whether the unit gets there by flying, and the mana that this takes.
	var flies: bool = false
	var flight_mana: int = 0
	var command: Dictionary = {}
	var score: float = 0.0


## The commands for the active unit's turn. `noise` adds variety to simulations.
## `on_foot` stops the unit from flying, to measure how much flight matters.
static func plan(
	battle: Battle, noise: RandomNumberGenerator = null, on_foot: bool = false
) -> Array[Dictionary]:
	var unit: BattleUnit = battle.active_unit()
	var profile: AiData = Content.ai(unit.data.ai_id)
	var foes: Array[BattleUnit] = battle.side_units(1 - unit.side)
	var friends: Array[BattleUnit] = battle.side_units(unit.side)
	var places: Array[Option] = _places(battle, unit, profile, foes, friends, noise, on_foot)
	var best: Option = places[0]
	var found_action: bool = false
	if battle.can_act:
		for ability_id: String in unit.data.ability_ids:
			var ability: AbilityData = Content.ability(ability_id)
			if battle.ability_problem(unit, ability) != "":
				continue
			for option: Option in _options(battle, unit, ability, places, foes, friends):
				var events: Array[Dictionary] = battle.forecast(
					option.stand, option.command, option.flies, true
				)
				var gain: float = _value(battle, unit, profile, events)
				if ability.winds_up:
					gain *= WIND_UP_VALUE
				gain -= ability.mana_cost * MANA_VALUE + (EX_VALUE if ability.is_ex else 0.0)
				option.score += gain
				if gain > 0.0 and (option.score > best.score or not found_action):
					best = option
					found_action = true
	var commands: Array[Dictionary] = []
	# Those who cannot fight get away instead.
	var is_fighter: bool = not unit.data.ability_ids.is_empty()
	if is_fighter and not found_action and battle.can_move and not foes.is_empty():
		var approach: Vector3i = _approach(battle, unit, foes, places, best.stand)
		if approach != unit.cell:
			commands.append({"type": "move", "to": approach})
		return commands
	if best.stand != unit.cell:
		commands.append({"type": "move", "to": best.stand})
	if not best.command.is_empty():
		commands.append(best.command)
	return commands


## What a unit would do if its turn came now.
static func intent(battle: Battle, id: int) -> Array[Dictionary]:
	var trial: Battle = battle.copy()
	trial.active_id = id
	trial.can_move = true
	trial.can_act = true
	return plan(trial)


## Plays the active unit's whole turn and returns the events.
static func take_turn(
	battle: Battle, noise: RandomNumberGenerator = null, on_foot: bool = false
) -> Array[Dictionary]:
	var id: int = battle.active_id
	var events: Array[Dictionary] = []
	for command: Dictionary in plan(battle, noise, on_foot):
		events.append_array(battle.execute(command))
		if _turn_is_over(battle, id, events):
			return events
	events.append_array(battle.execute({"type": "wait"}))
	return events


static func _turn_is_over(battle: Battle, id: int, events: Array[Dictionary]) -> bool:
	return (
		battle.result != Battle.Result.ONGOING
		or battle.units[id].defeated
		or events.any(func(event: Dictionary) -> bool: return event["type"] == "turn_ended")
	)


## Everywhere the unit can stand, best first.
static func _places(
	battle: Battle, unit: BattleUnit, profile: AiData, foes: Array[BattleUnit],
	friends: Array[BattleUnit], noise: RandomNumberGenerator, on_foot: bool
) -> Array[Option]:
	var cells: Array[Vector3i] = [unit.cell]
	var map: MoveMap = null
	if battle.can_move:
		map = battle.move_map(unit)
		cells = map.cells
	var threats: Array[Callable] = []
	var dangers: PackedFloat32Array = []
	if profile.caution > 0.0:
		for foe: BattleUnit in foes:
			threats.append(battle.threatens(foe))
			dangers.append(maxi(foe.attack(), foe.magic()) * DANGER_VALUE * profile.caution)
	var marked: Dictionary[Vector3i, float] = _marked_cells(foes, profile)
	var places: Array[Option] = []
	for cell: Vector3i in cells:
		var flies: bool = map != null and map.needs_flight(cell)
		if on_foot and flies and not unit.aloft:
			continue
		var option := Option.new()
		option.stand = cell
		option.flies = flies
		if flies or unit.aloft:
			option.flight_mana = battle.flight_cost(unit, cell)
			if option.flight_mana > unit.mana:
				# She stays where she is, and will glide down.
				option.flight_mana = 0
			option.score -= option.flight_mana * FLIGHT_VALUE
		option.score -= marked.get(cell, 0.0)
		var nearest: int = 1000
		for foe: BattleUnit in foes:
			nearest = mini(nearest, foe.distance_to_cell(cell))
		if not foes.is_empty():
			option.score -= absi(nearest - profile.liked_distance) * profile.keep_distance
		if profile.stay_together > 0.0 and friends.size() > 1:
			var total: int = 0
			for friend: BattleUnit in friends:
				total += friend.distance_to_cell(cell)
			option.score -= profile.stay_together * total / (friends.size() - 1)
		if battle.grid.kind(cell) == BattleGrid.Cell.HAZARD:
			option.score -= 20.0 * profile.caution
		for i: int in threats.size():
			if threats[i].call(cell):
				option.score -= dangers[i]
		if noise:
			option.score += noise.randf() * 4.0
		places.append(option)
	places.sort_custom(func(a: Option, b: Option) -> bool: return a.score > b.score)
	return places


## Cells that an opponent has marked for its next turn, with the harm to expect there.
static func _marked_cells(foes: Array[BattleUnit], profile: AiData) -> Dictionary[Vector3i, float]:
	var marked: Dictionary[Vector3i, float] = {}
	for foe: BattleUnit in foes:
		if foe.charging.is_empty():
			continue
		var harm: float = 0.0
		for effect: EffectData in Content.ability(foe.charging["ability"] as String).effects:
			if effect.kind == EffectData.Kind.DAMAGE:
				harm += maxi(foe.attack(), foe.magic()) * effect.power / 100.0 * profile.caution
		for cell: Vector3i in foe.charging["cells"]:
			marked[cell] = marked.get(cell, 0.0) + harm
	return marked


## For each target, the best place from which the ability reaches it.
static func _options(
	battle: Battle, unit: BattleUnit, ability: AbilityData, places: Array[Option],
	foes: Array[BattleUnit], friends: Array[BattleUnit]
) -> Array[Option]:
	var options: Array[Option] = []
	var targets: Array[BattleUnit] = foes if ability.is_hostile() else friends
	places = places.filter(func(place: Option) -> bool:
		return place.flight_mana + ability.mana_cost <= unit.mana)
	if places.is_empty():
		return options
	if ability.aim == AbilityData.Aim.DIRECTION:
		for direction: Vector3i in BattleGrid.DIRECTIONS:
			var offsets: Dictionary[Vector3i, bool] = {}
			for offset: Vector3i in GridShapes.offsets(ability.shape, direction, ability.reach):
				offsets[offset] = true
			for target: BattleUnit in targets:
				for part: Array[Vector3i] in _parts(target):
					var place: Option = _first_place(places, func(cell: Vector3i) -> bool:
						return _touches(battle, cell, offsets, part))
					if place:
						options.append(_option(place, ability, place.stand + direction, direction))
		return options
	if ability.aim == AbilityData.Aim.SELF:
		if ability.shape == GridShapes.Shape.SINGLE:
			return [_option(places[0], ability, places[0].stand, Vector3i.UP)]
		var around: Dictionary[Vector3i, bool] = {}
		for offset: Vector3i in GridShapes.offsets(ability.shape, Vector3i.UP, ability.reach):
			around[offset] = true
		for target: BattleUnit in targets:
			for part: Array[Vector3i] in _parts(target):
				var place: Option = _first_place(places, func(cell: Vector3i) -> bool:
					return _touches(battle, cell, around, part))
				if place:
					options.append(_option(place, ability, place.stand, Vector3i.UP))
		return options
	for target: BattleUnit in targets:
		if target == unit:
			options.append(_option(places[0], ability, places[0].stand, Vector3i.UP))
			continue
		var place: Option = _first_place(places, func(cell: Vector3i) -> bool:
			return _can_reach(battle, unit, ability, cell, target))
		if place:
			options.append(_option(
				place, ability, battle.aim_cell(ability, place.stand, target), Vector3i.UP
			))
		if target.data.weak_spot.is_empty() or not ability.is_hostile():
			continue
		var better: Option = _first_place(places, func(cell: Vector3i) -> bool:
			var aim: Vector3i = battle.aim_cell(ability, cell, target)
			return (
				aim - target.cell in target.data.weak_spot and cell.y >= aim.y
				and GridShapes.distance_between(cell, aim) <= ability.attack_range
				and (not ability.needs_sight or GridSight.can_see(battle.grid, cell, aim))
			))
		if better and better != place:
			options.append(_option(
				better, ability, battle.aim_cell(ability, better.stand, target), Vector3i.UP
			))
	return options


## The whole body, and separately its weak spot if it has one.
static func _parts(target: BattleUnit) -> Array[Array]:
	var parts: Array[Array] = [target.cells()]
	if not target.data.weak_spot.is_empty():
		var weak: Array[Vector3i] = []
		for part: Vector3i in target.data.weak_spot:
			weak.append(target.cell + part)
		parts.append(weak)
	return parts


static func _first_place(places: Array[Option], works: Callable) -> Option:
	for place: Option in places:
		if works.call(place.stand):
			return place
	return null


static func _option(
	place: Option, ability: AbilityData, target: Vector3i, direction: Vector3i
) -> Option:
	var option := Option.new()
	option.stand = place.stand
	option.flies = place.flies
	option.flight_mana = place.flight_mana
	option.score = place.score
	option.command = {
		"type": "ability", "id": ability.id, "target": target, "direction": direction,
	}
	return option


static func _touches(
	battle: Battle, from: Vector3i, offsets: Dictionary[Vector3i, bool], part: Array[Vector3i]
) -> bool:
	for cell: Vector3i in part:
		if offsets.has(cell - from) and GridSight.can_see(battle.grid, from, cell):
			return true
	return false


static func _can_reach(
	battle: Battle, unit: BattleUnit, ability: AbilityData, from: Vector3i, target: BattleUnit
) -> bool:
	# The nearest pair of cells, since both bodies may be large.
	var target_cell: Vector3i = from.clamp(
		target.cell, target.cell + target.data.body - Vector3i.ONE
	)
	var own_cell: Vector3i = target_cell.clamp(from, from + unit.data.body - Vector3i.ONE)
	if GridShapes.distance_between(own_cell, target_cell) > ability.attack_range:
		return false
	if not ability.needs_sight:
		return true
	for cell: Vector3i in BattleGrid.body_cells(from, unit.data.body):
		if GridSight.can_see(battle.grid, cell, target_cell):
			return true
	return false


static func _value(
	battle: Battle, unit: BattleUnit, profile: AiData, events: Array[Dictionary]
) -> float:
	var total: float = 0.0
	for event: Dictionary in events:
		if not event.has("unit"):
			continue
		var id: int = event["unit"]
		# Units summoned during the forecast do not exist yet in the real battle.
		if id >= battle.units.size():
			total += 25.0 * profile.support
			continue
		var target: BattleUnit = battle.units[id]
		var is_foe: bool = target.side != unit.side
		match event["type"]:
			"damaged":
				var amount: int = event["amount"]
				var value: float = minf(amount, target.hp + target.shield)
				value *= 1.4 - 0.4 * target.hp / target.data.max_hp
				if is_foe and target.draws_attacks():
					value += FOCUS_VALUE
				total += value * (profile.damage if is_foe else -profile.friendly_fire)
			"defeated":
				total += profile.defeat if is_foe else -profile.defeat * 2.0
			"healed":
				var healed: int = event["amount"]
				total += healed * profile.support * (-1.0 if is_foe else 1.0)
			"rewound":
				var restored: int = event["hp"]
				total += (restored - target.hp) * profile.support
			"revived":
				total += profile.defeat
			"shielded":
				var shield: int = event["shield"]
				total += maxi(0, shield - target.shield) * 0.6 * profile.support
			"status_added":
				var status_id: String = event["status"]
				var turns: int = event["turns"]
				var known: BattleUnit.Status = target.find_status(status_id)
				var gained: int = turns - (known.turns if known else 0)
				if Content.status(status_id).helpful == is_foe:
					total -= STATUS_VALUE * gained
				else:
					total += STATUS_VALUE * gained * (profile.disrupt if is_foe else profile.support)
			"pushed":
				var path: Array = event["path"]
				total += PUSH_VALUE * path.size() * profile.disrupt * (1.0 if is_foe else -1.0)
			"turn_shifted":
				var shift: EffectData.Shift = event["shift"]
				var power: int = event["power"]
				var amount: float = SHIFT_VALUE * power / 100.0
				if shift in [EffectData.Shift.IMMEDIATE, EffectData.Shift.EXTRA_TURN]:
					amount = SHIFT_VALUE
				if (shift == EffectData.Shift.DELAY) == is_foe:
					total += amount * (profile.disrupt if is_foe else profile.support)
				else:
					total -= amount
	return total


## Heads for the nearest place that is close to an opponent, around any obstacles.
static func _approach(
	battle: Battle, unit: BattleUnit, foes: Array[BattleUnit], places: Array[Option],
	fallback: Vector3i
) -> Vector3i:
	var allowed: Dictionary[Vector3i, bool] = {}
	for place: Option in places:
		allowed[place.stand] = true
	var map: MoveMap = battle.move_map(unit, LONG_MOVE, true)
	var goal: Vector3i = unit.cell
	var goal_distance: int = 1000
	# Cells come nearest first, so the first one at each distance is the easiest to reach.
	for cell: Vector3i in map.cells:
		for foe: BattleUnit in foes:
			var apart: int = foe.distance_to_cell(cell)
			if apart < goal_distance:
				goal = cell
				goal_distance = apart
	var path: Array[Vector3i] = map.path_to(goal)
	path.reverse()
	for cell: Vector3i in path:
		if allowed.has(cell):
			return cell if cell != unit.cell else fallback
	return fallback
