class_name MoveMap
extends RefCounted
## Every cell a unit can reach, with costs and shortest paths.
##
## A unit that can fly has a walking map with a flying map added to it. Cells that it
## can reach on foot stay walks.

enum Mode {
	## Moves freely in all six directions.
	FLY,
	## Walks on surfaces, climbs small steps and drops down ledges.
	GROUND,
}

const CLIMB: int = 1
const DROP: int = 3
const UNREACHED: int = -1

## Cells where the unit may stop, nearest first. Includes the starting cell.
var cells: Array[Vector3i] = []

var _grid: BattleGrid
var _id: int
var _body: Vector3i
var _friends: Dictionary[int, bool]
var _costs: PackedInt32Array
var _parents: PackedInt32Array
var _flight: MoveMap = null
## Cells that are reached by flying.
var _flown: Dictionary[Vector3i, bool] = {}


## `friends` holds the IDs of units that can be passed through, but not stopped on.
static func build(
	grid: BattleGrid, id: int, start: Vector3i, body: Vector3i, mode: Mode,
	move: int, friends: Dictionary[int, bool] = {}
) -> MoveMap:
	var map := MoveMap.new()
	map._grid = grid
	map._id = id
	map._body = body
	map._friends = friends
	map._costs.resize(grid.kinds.size())
	map._costs.fill(UNREACHED)
	map._parents.resize(grid.kinds.size())
	map._parents.fill(UNREACHED)
	map._costs[grid.index(start)] = 0
	map.cells.append(start)
	if mode == Mode.GROUND:
		map._walk(start, move)
	elif body == Vector3i.ONE:
		map._fly_small(start, move)
	else:
		map._fly_large(start, move)
	return map


## Adds the cells of a flying map that `is_allowed` accepts and that cannot be walked to.
func add_flight(flight: MoveMap, is_allowed: Callable) -> void:
	_flight = flight
	for cell: Vector3i in flight.cells:
		if not can_stop(cell) and is_allowed.call(cell):
			_flown[cell] = true
			cells.append(cell)


func needs_flight(cell: Vector3i) -> bool:
	return _flown.has(cell)


func can_stop(cell: Vector3i) -> bool:
	if _flown.has(cell):
		return true
	return cost(cell) != UNREACHED and _grid.fits(_id, cell, _body)


## Movement spent to get to the cell, or UNREACHED.
func cost(cell: Vector3i) -> int:
	if _flown.has(cell):
		return _flight.cost(cell)
	return _costs[_grid.index(cell)] if _grid.contains(cell) else UNREACHED


## The cells passed through, from the start to `cell`, including both.
func path_to(cell: Vector3i) -> Array[Vector3i]:
	if _flown.has(cell):
		return _flight.path_to(cell)
	var path: Array[Vector3i] = []
	if cost(cell) == UNREACHED:
		return path
	var i: int = _grid.index(cell)
	while i != UNREACHED:
		path.append(_grid.cell_at(i))
		i = _parents[i]
	path.reverse()
	return path


## Works on plain indices because it runs for every cell on large maps.
func _fly_small(start: Vector3i, move: int) -> void:
	var size: Vector3i = _grid.size
	var kinds: PackedByteArray = _grid.kinds
	var occupants: PackedInt32Array = _grid.occupants
	var row: int = size.x
	var layer: int = size.x * size.z
	var total: int = kinds.size()
	var costs: PackedInt32Array = _costs
	var parents: PackedInt32Array = _parents
	var frontier: PackedInt32Array = [_grid.index(start)]
	var neighbours: PackedInt32Array = []
	var steps: int = 0
	while steps < move and not frontier.is_empty():
		steps += 1
		var next_frontier: PackedInt32Array = []
		for from: int in frontier:
			var x: int = from % row
			var in_layer: int = from % layer
			neighbours.clear()
			if x < row - 1:
				neighbours.append(from + 1)
			if x > 0:
				neighbours.append(from - 1)
			if in_layer < layer - row:
				neighbours.append(from + row)
			if in_layer >= row:
				neighbours.append(from - row)
			if from + layer < total:
				neighbours.append(from + layer)
			if from >= layer:
				neighbours.append(from - layer)
			for to: int in neighbours:
				if costs[to] != UNREACHED or kinds[to] == BattleGrid.Cell.SOLID:
					continue
				var occupant: int = occupants[to]
				var free: bool = occupant == BattleGrid.NO_UNIT or occupant == _id
				if not free and not _friends.has(occupant):
					continue
				costs[to] = steps
				parents[to] = from
				next_frontier.append(to)
				if free:
					cells.append(_grid.cell_at(to))
		frontier = next_frontier
	_costs = costs
	_parents = parents


func _fly_large(start: Vector3i, move: int) -> void:
	var frontier: Array[Vector3i] = [start]
	for step: int in range(1, move + 1):
		var next_frontier: Array[Vector3i] = []
		for from: Vector3i in frontier:
			for direction: Vector3i in BattleGrid.DIRECTIONS:
				var to: Vector3i = from + direction
				if _grid.contains(to) and _costs[_grid.index(to)] == UNREACHED and _can_pass(to):
					_reach(from, to, step)
					next_frontier.append(to)
		frontier = next_frontier


func _walk(start: Vector3i, move: int) -> void:
	# Climbing costs extra, so cells are visited in order of cost.
	var by_cost: Array[Array] = []
	for i: int in move + 1:
		by_cost.append([])
	by_cost[0].append(start)
	for spent: int in move + 1:
		for from: Vector3i in by_cost[spent]:
			if _costs[_grid.index(from)] != spent:
				continue
			for direction: Vector3i in BattleGrid.DIRECTIONS:
				if direction.y != 0:
					continue
				for step: Vector3i in _ground_steps(from, direction):
					var total: int = spent + 1 + maxi(0, step.y - from.y)
					var known: int = _costs[_grid.index(step)]
					if total <= move and (known == UNREACHED or total < known):
						_costs[_grid.index(step)] = total
						_parents[_grid.index(step)] = _grid.index(from)
						by_cost[total].append(step)
	cells.clear()
	for spent: int in move + 1:
		for cell: Vector3i in by_cost[spent]:
			if _costs[_grid.index(cell)] == spent and _grid.fits(_id, cell, _body):
				cells.append(cell)


func _ground_steps(from: Vector3i, direction: Vector3i) -> Array[Vector3i]:
	var steps: Array[Vector3i] = []
	for rise: int in range(1, CLIMB + 1):
		if not _can_pass(from + Vector3i(0, rise, 0)):
			break
		var up: Vector3i = from + direction + Vector3i(0, rise, 0)
		if _can_pass(up) and _grid.body_has_footing(up, _body):
			steps.append(up)
	for fall: int in DROP + 1:
		var down: Vector3i = from + direction - Vector3i(0, fall, 0)
		if not _can_pass(down):
			break
		if _grid.body_has_footing(down, _body):
			steps.append(down)
			break
	return steps


func _can_pass(origin: Vector3i) -> bool:
	for cell: Vector3i in BattleGrid.body_cells(origin, _body):
		if not _grid.contains(cell):
			return false
		var i: int = _grid.index(cell)
		if _grid.kinds[i] == BattleGrid.Cell.SOLID:
			return false
		var occupant: int = _grid.occupants[i]
		if occupant != BattleGrid.NO_UNIT and occupant != _id and not _friends.has(occupant):
			return false
	return true


func _reach(from: Vector3i, to: Vector3i, spent: int) -> void:
	_costs[_grid.index(to)] = spent
	_parents[_grid.index(to)] = _grid.index(from)
	if _grid.fits(_id, to, _body):
		cells.append(to)
