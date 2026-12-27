class_name ContentValidator
extends RefCounted
## Finds mistakes in content files, such as references to things that do not exist.


## Every problem found, in plain words. Empty if all content is fine.
static func problems() -> PackedStringArray:
	var found: PackedStringArray = Content.load_problems().duplicate()
	for unit: UnitData in Content.units():
		found.append_array(unit_problems(unit))
	for ability: AbilityData in Content.abilities():
		found.append_array(ability_problems(ability))
	for passive: PassiveData in Content.passives():
		var label: String = "Passive %s" % passive.id
		_check_text(found, label, passive.name_key)
		_check_effects(found, label, passive.effects)
	for status: StatusData in Content.statuses():
		_check_text(found, "Status %s" % status.id, status.name_key)
	for map: MapData in Content.maps():
		found.append_array(map_problems(map))
	for item: ItemData in Content.items():
		found.append_array(item_problems(item))
	for encounter: EncounterData in Content.encounters():
		found.append_array(encounter_problems(encounter))
	for piece: MapPieceData in Content.map_pieces():
		if piece.rows.size() != MapPieceData.SIDE or Array(piece.rows).any(func(row: String) -> bool:
			return row.length() != MapPieceData.SIDE):
			found.append("Map piece %s: needs 4 rows of 4 signs" % piece.id)
	for lead: ProtagonistData in Content.protagonists():
		found.append_array(protagonist_problems(lead))
	for table: GachaTable in Content.gacha_tables():
		var total: int = 0
		for chance: int in table.rates.values():
			total += chance
		if total != 1000:
			found.append("Gacha table %s: the rates add up to %d instead of 1000" % [table.id, total])
	for event: EventData in Content.events():
		found.append_array(event_problems(event))
	for tutorial: TutorialData in Content.tutorials():
		found.append_array(tutorial_problems(tutorial))
	return found


static func tutorial_problems(tutorial: TutorialData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Tutorial %s" % tutorial.id
	for problem: String in tutorial.problems:
		found.append("%s: %s" % [label, problem])
	if not Content.has_protagonist(tutorial.lead):
		found.append("%s: protagonist \"%s\" does not exist" % [label, tutorial.lead])
	var units: PackedStringArray = tutorial.team.duplicate()
	var items: PackedStringArray = tutorial.shop.duplicate()
	for id: String in tutorial.pulls:
		(units if Content.has_unit(id) else items).append(id)
	for id: String in tutorial.rewards:
		items.append_array(tutorial.rewards[id])
	if tutorial.stops.is_empty() or tutorial.stops[-1].place != RunMap.Place.BOSS:
		found.append("%s: the route must end with a boss" % label)
	for stop: TutorialData.Stop in tutorial.stops:
		if stop.place in RunMap.FIGHTS:
			if not Content.has_encounter(stop.content):
				found.append("%s: encounter \"%s\" does not exist" % [label, stop.content])
			elif stop.place != RunMap.Place.BOSS and not tutorial.rewards.has(stop.content):
				found.append("%s: \"%s\" has no reward" % [label, stop.content])
		elif stop.place in [RunMap.Place.EVENT, RunMap.Place.JOIN] and not Content.has_event(stop.content):
			found.append("%s: event \"%s\" does not exist" % [label, stop.content])
	for section: String in tutorial.sections:
		for step: TutorialData.Step in tutorial.steps(section):
			var place: String = "%s: \"%s\"" % [label, step.text.left(30)]
			for character: String in [step.speaker, step.turn]:
				if character != "" and not Content.units().any(func(unit: UnitData) -> bool:
					return unit.character_id == character):
					found.append("%s: character \"%s\" does not exist" % [place, character])
			match step.task:
				"ability":
					if not Content.has_ability(step.wanted):
						found.append("%s: ability \"%s\" does not exist" % [place, step.wanted])
					if step.target != "":
						units.append(step.target)
				"inspect", "recruit":
					units.append(step.wanted)
				"open":
					if step.wanted not in TutorialData.SCREENS:
						found.append("%s: screen \"%s\" does not exist" % [place, step.wanted])
	for id: String in units:
		if not Content.has_unit(id):
			found.append("%s: unit \"%s\" does not exist" % [label, id])
	for id: String in items:
		if not Content.has_item(id):
			found.append("%s: item \"%s\" does not exist" % [label, id])
	return found


static func item_problems(item: ItemData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Item %s" % item.id
	_check_text(found, label, item.name_key)
	for id: String in item.passive_ids:
		if not Content.has_passive(id):
			found.append("%s: passive \"%s\" does not exist" % [label, id])
	for stat: String in item.stat_percent.keys() + item.stat_add.keys():
		if stat not in UnitData.STATS:
			found.append("%s: \"%s\" is not a stat" % [label, stat])
	for line: String in item.use:
		var problem: String = RunResult.problem(line)
		if problem != "":
			found.append("%s: %s" % [label, problem])
	if item.is_equipment != item.use.is_empty():
		found.append("%s: must be either worn or used" % label)
	return found


static func encounter_problems(encounter: EncounterData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Encounter %s" % encounter.id
	for id: String in encounter.enemy_ids:
		if not Content.has_unit(id):
			found.append("%s: unit \"%s\" does not exist" % [label, id])
	if encounter.map_id != "" and not Content.has_map(encounter.map_id):
		found.append("%s: map \"%s\" does not exist" % [label, encounter.map_id])
	if encounter.enemy_ids.is_empty() and encounter.map_id == "":
		found.append("%s: has no enemies" % label)
	if encounter.areas.is_empty() and not encounter.is_tutorial:
		found.append("%s: appears in no area" % label)
	return found


static func protagonist_problems(lead: ProtagonistData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Protagonist %s" % lead.id
	for key: String in [lead.about_key, lead.school_name_key, lead.route_key]:
		_check_text(found, label, key)
	if not Content.has_unit(lead.unit_id):
		found.append("%s: unit \"%s\" does not exist" % [label, lead.unit_id])
	var schoolmates: Dictionary[String, bool] = {}
	for unit: UnitData in Content.units():
		if unit.school == lead.school:
			schoolmates[unit.character_id] = true
	if schoolmates.size() < 3:
		found.append("%s: her school needs at least 3 characters" % label)
	for id: String in lead.start_items:
		if not Content.has_item(id):
			found.append("%s: item \"%s\" does not exist" % [label, id])
	return found


static func event_problems(event: EventData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Event %s" % event.id
	for problem: String in event.problems:
		found.append("%s: %s" % [label, problem])
	if event.kind not in ["event", "join", "camp", "tutorial"]:
		found.append("%s: \"%s\" is not a kind of event" % [label, event.kind])
	var characters: Dictionary[String, bool] = {}
	for unit: UnitData in Content.units():
		characters[unit.character_id] = true
	var named: Array[String] = []
	named.assign(Array(event.needs) + Array(event.leads))
	for line: EventData.Line in event.all_lines():
		if EventData.is_character(line.speaker):
			named.append(line.speaker)
	for choice: EventData.Choice in event.choices:
		if choice.needs != "":
			named.append(choice.needs)
		for result: String in choice.results:
			var problem: String = RunResult.problem(result)
			if problem != "":
				found.append("%s: %s" % [label, problem])
	for character: String in named:
		if not characters.has(character):
			found.append("%s: character \"%s\" does not exist" % [label, character])
	# Whoever is in the team, there must be something to choose without money.
	if not event.choices.is_empty() and event.choices.all(func(choice: EventData.Choice) -> bool:
		return choice.cost > 0 or choice.needs != ""):
		found.append("%s: needs one choice that is always possible" % label)
	return found


static func unit_problems(unit: UnitData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Unit %s" % unit.id
	_check_text(found, label, unit.name_key)
	if unit.character_id == "":
		found.append("%s: has no character ID" % label)
	if unit.ability_ids.is_empty() and unit.family != UnitData.Family.CIVILIAN:
		found.append("%s: has no abilities" % label)
	for id: String in unit.ability_ids:
		if not Content.has_ability(id):
			found.append("%s: ability \"%s\" does not exist" % [label, id])
	for id: String in unit.passive_ids:
		if not Content.has_passive(id):
			found.append("%s: passive \"%s\" does not exist" % [label, id])
	if not Content.has_ai(unit.ai_id):
		found.append("%s: AI \"%s\" does not exist" % [label, unit.ai_id])
	for part: Vector3i in unit.weak_spot:
		if part.clamp(Vector3i.ZERO, unit.body - Vector3i.ONE) != part:
			found.append("%s: the weak spot %s is outside its body" % [label, part])
	if unit.next_phase_id != "":
		if not Content.has_unit(unit.next_phase_id):
			found.append("%s: next phase \"%s\" does not exist" % [label, unit.next_phase_id])
		elif Content.unit(unit.next_phase_id).body != unit.body:
			found.append("%s: its next phase has a different body" % label)
	if unit.max_hp <= 0 or unit.speed <= 0:
		found.append("%s: HP and speed must be above 0" % label)
	return found


static func ability_problems(ability: AbilityData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Ability %s" % ability.id
	_check_text(found, label, ability.name_key)
	_check_effects(found, label, ability.effects)
	if ability.effects.is_empty():
		found.append("%s: does nothing" % label)
	var starts_at_caster: bool = GridShapes.starts_at_caster(ability.shape)
	if starts_at_caster != (ability.aim == AbilityData.Aim.DIRECTION):
		found.append("%s: lines, beams and cones must be aimed by direction, and others not" % label)
	return found


static func map_problems(map: MapData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Map %s" % map.id
	_check_text(found, label, map.name_key)
	if map.objective == null:
		found.append("%s: has no objective" % label)
		return found
	var bounds := AABB(Vector3.ZERO, Vector3(map.size))
	for block: MapBlock in map.blocks:
		if not bounds.encloses(AABB(Vector3(block.from), Vector3(block.to - block.from + Vector3i.ONE))):
			found.append("%s: the block at %s is outside the map" % [label, block.from])
			return found
		if block.kind == BattleGrid.Cell.WATER and block.to.y > 0:
			found.append("%s: the water at %s is not at the bottom" % [label, block.from])
	for placed: MapUnit in map.enemies:
		if not Content.has_unit(placed.unit_id):
			found.append("%s: unit \"%s\" does not exist" % [label, placed.unit_id])
			return found
	var has_target: bool = map.enemies.any(func(placed: MapUnit) -> bool: return placed.is_target)
	if map.objective.kind == BattleObjective.Kind.DEFEAT_TARGET and not has_target:
		found.append("%s: no enemy is marked as the target" % label)

	# Place everyone one by one, to find units inside terrain or each other.
	var grid: BattleGrid = Battle.create(map, []).grid
	grid.occupants.fill(BattleGrid.NO_UNIT)
	var starts: Array[Vector3i] = map.player_cells + map.helper_cells
	for i: int in starts.size():
		if not grid.fits(i, starts[i], Vector3i.ONE):
			found.append("%s: starting place %s is not free" % [label, starts[i]])
			continue
		if not grid.has_footing(starts[i]):
			found.append("%s: starting place %s has nothing to stand on" % [label, starts[i]])
		grid.place_unit(i, starts[i], Vector3i.ONE)
	for i: int in map.enemies.size():
		var placed: MapUnit = map.enemies[i]
		var data: UnitData = Content.unit(placed.unit_id)
		if not grid.fits(100 + i, placed.cell, data.body):
			found.append("%s: %s at %s does not fit" % [label, placed.unit_id, placed.cell])
			continue
		if not grid.body_has_footing(placed.cell, data.body):
			found.append("%s: %s at %s has nothing to stand on" % [label, placed.unit_id, placed.cell])
		grid.place_unit(100 + i, placed.cell, data.body)
	return found


static func _check_text(found: PackedStringArray, label: String, key: String) -> void:
	if key == "" or TranslationServer.translate(key) == key:
		found.append("%s: the text \"%s\" is missing from data/text/text.csv" % [label, key])


static func _check_effects(
	found: PackedStringArray, label: String, effects: Array[EffectData]
) -> void:
	for effect: EffectData in effects:
		if effect.kind == EffectData.Kind.STATUS and not Content.has_status(effect.status_id):
			found.append("%s: status \"%s\" does not exist" % [label, effect.status_id])
		if effect.kind == EffectData.Kind.SUMMON and not Content.has_unit(effect.summon_id):
			found.append("%s: unit \"%s\" does not exist" % [label, effect.summon_id])
		if effect.when == EffectData.When.TARGET_HAS_STATUS and not Content.has_status(effect.when_status):
			found.append("%s: status \"%s\" does not exist" % [label, effect.when_status])
