class_name BattleGrid
extends RefCounted
## The cuboid battle space: terrain, and which unit is in each cell.
##
## Cells are Vector3i and Y is up.

enum Cell {
	OPEN,
	## Blocks movement and sight. Grounded units can stand on top.
	SOLID,
	## A thin floor. Units pass through freely, and grounded units can stand in it.
	PLATFORM,
	## Open, but hurts a unit that ends her turn inside.
	HAZARD,
	## A river or lake, only at the bottom of a map. Nobody can stand on it, so it is
	## crossed by flying or over a bridge.
	WATER,
}

const NO_UNIT: int = -1
## Durability of terrain that cannot be destroyed.
const UNBREAKABLE: int = -1

const DIRECTIONS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
]

var size: Vector3i
## False on open-sky maps, where falling past the bottom removes a unit.
var has_floor: bool = true
var kinds: PackedByteArray
var durability: PackedInt32Array
var occupants: PackedInt32Array


func _init(grid_size: Vector3i = Vector3i.ONE) -> void:
	size = grid_size
	var count: int = size.x * size.y * size.z
	kinds.resize(count)
	durability.resize(count)
	durability.fill(UNBREAKABLE)
	occupants.resize(count)
	occupants.fill(NO_UNIT)


func copy() -> BattleGrid:
	var result := BattleGrid.new()
	result.size = size
	result.has_floor = has_floor
	result.kinds = kinds.duplicate()
	result.durability = durability.duplicate()
	result.occupants = occupants.duplicate()
	return result


func index(cell: Vector3i) -> int:
	return cell.x + size.x * (cell.z + size.z * cell.y)


func cell_at(cell_index: int) -> Vector3i:
	var layer: int = size.x * size.z
	@warning_ignore("integer_division")
	return Vector3i(cell_index % size.x, cell_index / layer, (cell_index % layer) / size.x)


func contains(cell: Vector3i) -> bool:
	return (
		cell.x >= 0 and cell.y >= 0 and cell.z >= 0
		and cell.x < size.x and cell.y < size.y and cell.z < size.z
	)


func kind(cell: Vector3i) -> Cell:
	return kinds[index(cell)] as Cell


func is_solid(cell: Vector3i) -> bool:
	return contains(cell) and kinds[index(cell)] == Cell.SOLID


func set_cell(cell: Vector3i, new_kind: Cell, new_durability: int = UNBREAKABLE) -> void:
	kinds[index(cell)] = new_kind
	durability[index(cell)] = new_durability


## Damages terrain. Returns true if the cell was destroyed and is now open.
func damage_cell(cell: Vector3i, amount: int) -> bool:
	var i: int = index(cell)
	if kinds[i] == Cell.OPEN or durability[i] == UNBREAKABLE:
		return false
	durability[i] -= amount
	if durability[i] > 0:
		return false
	set_cell(cell, Cell.OPEN)
	return true


## Every cell filled by something of this size whose lowest corner is at `origin`.
static func body_cells(origin: Vector3i, body: Vector3i) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for y: int in body.y:
		for z: int in body.z:
			for x: int in body.x:
				result.append(origin + Vector3i(x, y, z))
	return result


func unit_at(cell: Vector3i) -> int:
	return occupants[index(cell)] if contains(cell) else NO_UNIT


func place_unit(id: int, origin: Vector3i, body: Vector3i) -> void:
	for cell: Vector3i in body_cells(origin, body):
		occupants[index(cell)] = id


func remove_unit(id: int, origin: Vector3i, body: Vector3i) -> void:
	for cell: Vector3i in body_cells(origin, body):
		if occupants[index(cell)] == id:
			occupants[index(cell)] = NO_UNIT


## True if the body can stop here. The unit `id` itself does not count as an obstacle.
func fits(id: int, origin: Vector3i, body: Vector3i) -> bool:
	for cell: Vector3i in body_cells(origin, body):
		if not contains(cell):
			return false
		var i: int = index(cell)
		if kinds[i] == Cell.SOLID or (occupants[i] != NO_UNIT and occupants[i] != id):
			return false
	return true


## True if a grounded unit can stand in this one cell.
func has_footing(cell: Vector3i) -> bool:
	if kinds[index(cell)] == Cell.PLATFORM:
		return true
	if cell.y == 0:
		return has_floor and kinds[index(cell)] != Cell.WATER
	return kinds[index(cell + Vector3i.DOWN)] == Cell.SOLID


## True if any part of the body's underside is supported.
func body_has_footing(origin: Vector3i, body: Vector3i) -> bool:
	for z: int in body.z:
		for x: int in body.x:
			if has_footing(origin + Vector3i(x, 0, z)):
				return true
	return false


## Where a body lands if it drops from `origin`. Y is -1 if it falls out of the map.
## It stops on top of other units.
func landing_cell(id: int, origin: Vector3i, body: Vector3i) -> Vector3i:
	var current: Vector3i = origin
	while not body_has_footing(current, body):
		var next: Vector3i = current + Vector3i.DOWN
		if next.y < 0:
			return next
		if not fits(id, next, body):
			return current
		current = next
	return current
