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
	return found


static func unit_problems(unit: UnitData) -> PackedStringArray:
	var found: PackedStringArray = []
	var label: String = "Unit %s" % unit.id
	_check_text(found, label, unit.name_key)
	if unit.character_id == "":
		found.append("%s: has no character ID" % label)
	if unit.ability_ids.is_empty():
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
	for i: int in map.player_cells.size():
		if not grid.fits(i, map.player_cells[i], Vector3i.ONE):
			found.append("%s: starting place %s is not free" % [label, map.player_cells[i]])
			continue
		if not grid.has_footing(map.player_cells[i]):
			found.append("%s: starting place %s has nothing to stand on" % [label, map.player_cells[i]])
		grid.place_unit(i, map.player_cells[i], Vector3i.ONE)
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
