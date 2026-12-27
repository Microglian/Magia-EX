class_name BattleMaker
extends RefCounted
## Builds the battles of a run: terrain put together from pieces, and a group of enemies.
##
## A plan holds everything needed to build the same battle again: "encounter" (its ID),
## "seed", "area" and "step".

const SIDE: int = MapPieceData.SIDE
const PIECES: int = 3
const HEIGHT: int = 8
## Themes of each area.
const THEMES: Array[Array] = [
	["street", "shrine"], ["rooftops", "harbor"], ["corrupted", "rooftops"],
]
const RIVER_PERCENT: int = 30
const WALL_PERCENT: int = 30
const TRIES: int = 60
const CRATE_DURABILITY: int = 40
## Rows of cells at the back and at the front where each side starts.
const ENEMY_ROWS: int = 5
const PLAYER_ROWS: int = 3
const SOLDIER_PLACES: int = 2


static func pick_encounter(
	random: RandomNumberGenerator, kind: EncounterData.Kind, area: int, step: int, not_id: String = ""
) -> EncounterData:
	var options: Array[EncounterData] = []
	var total: int = 0
	for encounter: EncounterData in Content.encounters():
		if encounter.kind == kind and area in encounter.areas and step >= encounter.first_step:
			if encounter.id != not_id:
				options.append(encounter)
				total += encounter.weight
	if options.is_empty():
		# An event can lead to a fight earlier than the map does.
		if not_id != "":
			return pick_encounter(random, kind, area, step)
		assert(step < 100, "Area %d has no %s" % [area, EncounterData.Kind.find_key(kind)])
		return pick_encounter(random, kind, area, 100)
	var roll: int = random.randi_range(1, total)
	for encounter: EncounterData in options:
		roll -= encounter.weight
		if roll <= 0:
			return encounter
	return options[-1]


static func build(plan: Dictionary) -> MapData:
	var encounter: EncounterData = Content.encounter(plan["encounter"] as String)
	var area: int = plan["area"]
	var step: int = plan["step"]
	var seed_value: int = plan["seed"]
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var map: MapData
	if encounter.map_id != "":
		map = Content.map(encounter.map_id).duplicate()
	else:
		for attempt: int in TRIES:
			map = _build_terrain(random, area, attempt >= TRIES - 10)
			if _place_everyone(random, map, encounter):
				break
	map.objective = map.objective.duplicate() if map.objective else BattleObjective.new()
	var scaling: Dictionary = enemy_scaling(area, step)
	scaling["percent"]["max_hp"] += encounter.enemy_hp_change
	for stat: String in ["attack", "magic"]:
		scaling["percent"][stat] += encounter.enemy_attack_change
	var enemies: Array[MapUnit] = []
	for placed: MapUnit in map.enemies:
		var enemy: MapUnit = placed.duplicate()
		enemy.loadout = scaling
		enemies.append(enemy)
	map.enemies = enemies
	return map


static func enemy_scaling(area: int, step: int) -> Dictionary:
	var rules: RunRules = Content.run_rules()
	var hp: int = rules.enemy_hp[area] + rules.enemy_hp_per_step * step
	var attack: int = rules.enemy_attack[area] + rules.enemy_attack_per_step * step
	return {"percent": {"max_hp": hp, "attack": attack, "magic": attack}}


# --- Terrain ----------------------------------------------------------------


static func _build_terrain(random: RandomNumberGenerator, area: int, is_plain: bool) -> MapData:
	var map := MapData.new()
	var themes: Array = THEMES[area]
	map.id = "generated"
	map.theme = themes[random.randi() % themes.size()]
	map.name_key = "PLACE_%s_%d" % [map.theme.to_upper(), random.randi_range(1, 3)]
	map.size = Vector3i(SIDE * PIECES, HEIGHT, SIDE * PIECES)
	var pieces: Array[MapPieceData] = Content.map_pieces().filter(func(piece: MapPieceData) -> bool:
		return piece.themes.is_empty() or map.theme in piece.themes)
	var total: int = 0
	for piece: MapPieceData in pieces:
		total += piece.weight
	for z: int in PIECES:
		for x: int in PIECES:
			if is_plain and z != 1:
				continue
			var roll: int = random.randi_range(1, total)
			for piece: MapPieceData in pieces:
				roll -= piece.weight
				if roll <= 0:
					_add_piece(map, piece, Vector3i(x, 0, z) * SIDE, random.randi_range(0, 3))
					break
	var chance: int = random.randi_range(1, 100)
	if chance <= RIVER_PERCENT and not is_plain:
		_add_river(random, map)
	elif chance <= RIVER_PERCENT + WALL_PERCENT and not is_plain:
		_add_wall(random, map)
	return map


static func _add_piece(map: MapData, piece: MapPieceData, corner: Vector3i, turns: int) -> void:
	for row: int in SIDE:
		for column: int in SIDE:
			var at := Vector2i(column, row)
			for i: int in turns:
				at = Vector2i(SIDE - 1 - at.y, at.x)
			var cell: Vector3i = corner + Vector3i(at.x, 0, at.y)
			match piece.rows[row][column]:
				"1", "2", "3", "4":
					var height: int = piece.rows[row][column].to_int()
					_block(map, BattleGrid.Cell.SOLID, cell, cell + Vector3i(0, height - 1, 0))
				"c":
					_block(map, BattleGrid.Cell.SOLID, cell, cell, CRATE_DURABILITY)
				"C":
					_block(map, BattleGrid.Cell.SOLID, cell, cell + Vector3i.UP, CRATE_DURABILITY)
				"p":
					_block(map, BattleGrid.Cell.PLATFORM, cell + Vector3i(0, 2, 0), cell + Vector3i(0, 2, 0))
				"h":
					_block(map, BattleGrid.Cell.HAZARD, cell, cell)


static func _block(
	map: MapData, kind: BattleGrid.Cell, from: Vector3i, to: Vector3i,
	durability: int = BattleGrid.UNBREAKABLE
) -> void:
	var block := MapBlock.new()
	block.kind = kind
	block.from = from
	block.to = to
	block.durability = durability
	map.blocks.append(block)


## Two rows of water across the middle, with two bridges.
static func _add_river(random: RandomNumberGenerator, map: MapData) -> void:
	var z: int = random.randi_range(5, 6)
	var last := Vector3i(map.size.x - 1, map.size.y - 1, z + 1)
	_block(map, BattleGrid.Cell.OPEN, Vector3i(0, 0, z), last)
	_block(map, BattleGrid.Cell.WATER, Vector3i(0, 0, z), Vector3i(last.x, 0, last.z))
	for x: int in [random.randi_range(1, 4), random.randi_range(7, 10)]:
		_block(map, BattleGrid.Cell.PLATFORM, Vector3i(x, 0, z), Vector3i(x, 0, z + 1))


## A high wall across the middle, with a gap.
static func _add_wall(random: RandomNumberGenerator, map: MapData) -> void:
	var z: int = random.randi_range(5, 6)
	var gap: int = random.randi_range(2, map.size.x - 4)
	var height: int = random.randi_range(2, 3)
	_block(map, BattleGrid.Cell.OPEN, Vector3i(0, 0, z), Vector3i(map.size.x - 1, map.size.y - 1, z))
	_block(map, BattleGrid.Cell.SOLID, Vector3i(0, 0, z), Vector3i(gap - 1, height - 1, z))
	_block(map, BattleGrid.Cell.SOLID, Vector3i(gap + 2, 0, z), Vector3i(map.size.x - 1, height - 1, z))


# --- Starting places --------------------------------------------------------


## False if the terrain has no fair place for everybody.
static func _place_everyone(
	random: RandomNumberGenerator, map: MapData, encounter: EncounterData
) -> bool:
	var empty := MapData.new()
	empty.size = map.size
	empty.blocks = map.blocks
	empty.objective = BattleObjective.new()
	var grid: BattleGrid = Battle.create(empty, []).grid
	var standing: Array[Vector3i] = []
	for i: int in grid.kinds.size():
		var cell: Vector3i = grid.cell_at(i)
		if cell.y <= 3 and grid.fits(0, cell, Vector3i.ONE) and grid.has_footing(cell):
			if grid.kind(cell) != BattleGrid.Cell.HAZARD:
				standing.append(cell)
	_shuffle(random, standing)
	var front: Array[Vector3i] = standing.filter(func(cell: Vector3i) -> bool:
		return cell.z >= map.size.z - PLAYER_ROWS)
	if front.is_empty():
		return false
	# Everybody must be able to walk to everybody else.
	var walk: MoveMap = MoveMap.build(grid, 0, front[0], Vector3i.ONE, MoveMap.Mode.GROUND, 80)
	front = front.filter(walk.can_stop)
	var team: int = Content.run_rules().team_size
	if front.size() < team + SOLDIER_PLACES:
		return false
	map.player_cells.assign(front.slice(0, team))
	map.helper_cells.assign(front.slice(team, team + SOLDIER_PLACES))
	for i: int in team + SOLDIER_PLACES:
		grid.place_unit(1000 + i, front[i], Vector3i.ONE)

	var middle: Array[Vector3i] = standing.filter(func(cell: Vector3i) -> bool:
		return cell.z >= ENEMY_ROWS and cell.z < map.size.z - PLAYER_ROWS and walk.can_stop(cell))
	if middle.size() < encounter.civilians:
		return false
	for i: int in encounter.civilians:
		map.bystanders.append(_placed("civilian_%d" % (i % 3 + 1), middle[i]))
		grid.place_unit(2000 + i, middle[i], Vector3i.ONE)

	# The largest enemies choose first.
	var ids: Array[String] = []
	ids.assign(encounter.enemy_ids)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return Vector3(Content.unit(a).body).length_squared() > Vector3(Content.unit(b).body).length_squared())
	for i: int in ids.size():
		var unit: UnitData = Content.unit(ids[i])
		var cell: Vector3i = _enemy_place(grid, standing, walk, unit, 100 + i)
		if cell.x < 0:
			return false
		map.enemies.append(_placed(unit.id, cell))
		grid.place_unit(100 + i, cell, unit.body)
	return true


static func _enemy_place(
	grid: BattleGrid, standing: Array[Vector3i], walk: MoveMap, unit: UnitData, id: int
) -> Vector3i:
	for cell: Vector3i in standing:
		if cell.z >= ENEMY_ROWS or cell.z + unit.body.z > ENEMY_ROWS:
			continue
		if not grid.fits(id, cell, unit.body) or not grid.body_has_footing(cell, unit.body):
			continue
		if unit.body == Vector3i.ONE:
			if walk.can_stop(cell):
				return cell
			continue
		# A giant must be able to get out and reach the girls.
		var way: MoveMap = MoveMap.build(grid, id, cell, unit.body, MoveMap.Mode.GROUND, 40)
		if way.cells.any(func(to: Vector3i) -> bool: return to.z >= grid.size.z - PLAYER_ROWS - 2):
			return cell
	return Vector3i(-1, -1, -1)


static func _placed(unit_id: String, cell: Vector3i) -> MapUnit:
	var placed := MapUnit.new()
	placed.unit_id = unit_id
	placed.cell = cell
	return placed


static func _shuffle(random: RandomNumberGenerator, cells: Array[Vector3i]) -> void:
	for i: int in range(cells.size() - 1, 0, -1):
		var j: int = random.randi_range(0, i)
		var kept: Vector3i = cells[i]
		cells[i] = cells[j]
		cells[j] = kept
