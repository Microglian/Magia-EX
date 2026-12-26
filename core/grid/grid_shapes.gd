class_name GridShapes
extends RefCounted
## The cells covered by each kind of area. Every shape can point along any axis.

enum Shape {
	## One cell.
	SINGLE,
	## A straight row starting next to the caster.
	LINE,
	## A line that is also one cell wide on each side.
	BEAM,
	## A row through the target cell, running both ways along the direction.
	COLUMN,
	## A flat square facing the direction.
	PLANE,
	## Widens with distance from the caster.
	CONE,
	CUBE,
	SPHERE,
	## The target cell and arms in all six directions.
	CROSS,
	## A hollow circle facing the direction.
	RING,
	## Jumps from target to target. See chain().
	CHAIN,
}


## True for shapes that start from the caster and need only a direction.
static func starts_at_caster(shape: Shape) -> bool:
	return shape in [Shape.LINE, Shape.BEAM, Shape.CONE]


## True for shapes at a target cell that look different when turned.
static func can_turn(shape: Shape) -> bool:
	return shape in [Shape.COLUMN, Shape.PLANE, Shape.RING]


## `origin` is the caster's cell for lines, beams and cones, and the target cell for
## the rest. `reach` is the length or radius. Cells behind solid terrain are left out,
## but solid cells that the area touches are included, so that they can be damaged.
static func cells(
	grid: BattleGrid, shape: Shape, origin: Vector3i, direction: Vector3i, reach: int,
	width: int = 0
) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for offset: Vector3i in offsets(shape, direction, reach, width):
		var cell: Vector3i = origin + offset
		if grid.contains(cell) and GridSight.can_see(grid, origin, cell):
			result.append(cell)
	return result


## The shape as distances from its origin, ignoring terrain.
static func offsets(
	shape: Shape, direction: Vector3i, reach: int, width: int = 0
) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	match shape:
		Shape.SINGLE, Shape.CHAIN:
			result.append(Vector3i.ZERO)
		Shape.LINE:
			for distance: int in range(1, reach + 1):
				result.append(direction * distance)
		Shape.COLUMN:
			for across: Vector3i in _solid_offsets(Shape.PLANE, direction, width):
				for distance: int in range(-reach, reach + 1):
					result.append(across + direction * distance)
		Shape.CROSS:
			result.append(Vector3i.ZERO)
			for arm: Vector3i in BattleGrid.DIRECTIONS:
				for distance: int in range(1, reach + 1):
					result.append(arm * distance)
		_:
			result = _solid_offsets(shape, direction, reach)
	return result


static func _solid_offsets(shape: Shape, direction: Vector3i, reach: int) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for y: int in range(-reach, reach + 1):
		for z: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var offset := Vector3i(x, y, z)
				# Distance along the direction, and squared distance away from its line.
				var along: int = x * direction.x + y * direction.y + z * direction.z
				var aside: Vector3i = (offset - direction * along).abs()
				var widest: int = maxi(aside.x, maxi(aside.y, aside.z))
				var squared: int = x * x + y * y + z * z
				var inside: bool = false
				match shape:
					Shape.BEAM:
						inside = along >= 1 and aside.x + aside.y + aside.z <= 1
					Shape.CONE:
						@warning_ignore("integer_division")
						inside = along >= 1 and aside.x + aside.y + aside.z <= along / 2 + int(along > 1)
					Shape.PLANE:
						inside = along == 0 and widest <= reach
					Shape.CUBE:
						inside = true
					Shape.SPHERE:
						# The extra reach keeps small spheres round.
						inside = squared <= reach * reach + reach - int(reach == 1)
					Shape.RING:
						inside = (
							along == 0
							and squared <= reach * reach + reach
							and squared > (reach - 1) * (reach - 1) + reach - 1
						)
				if inside:
					result.append(offset)
	return result


## Jumps from `first` to the nearest unused candidate within `jump` steps, up to
## `count` cells in total. Ties go to the earlier candidate.
static func chain(
	grid: BattleGrid, first: Vector3i, candidates: Array[Vector3i], jump: int, count: int
) -> Array[Vector3i]:
	var result: Array[Vector3i] = [first]
	while result.size() < count:
		var last: Vector3i = result[-1]
		var best := first
		var best_distance: int = jump + 1
		for candidate: Vector3i in candidates:
			var apart: int = distance_between(last, candidate)
			if apart < best_distance and candidate not in result and GridSight.can_see(grid, last, candidate):
				best = candidate
				best_distance = apart
		if best_distance > jump:
			break
		result.append(best)
	return result


## Steps between two cells, moving through faces.
static func distance_between(a: Vector3i, b: Vector3i) -> int:
	var delta: Vector3i = (a - b).abs()
	return delta.x + delta.y + delta.z
