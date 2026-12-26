class_name GridSight
extends RefCounted
## Line of sight and cover in 3D. Only solid cells matter; units do not block sight.


## True if a straight line between the two cell centres meets no solid cell.
## The answer is always the same in both directions. A line that passes exactly
## through an edge or corner is blocked only if every cell beside it is solid.
static func can_see(grid: BattleGrid, from: Vector3i, to: Vector3i) -> bool:
	var delta: Vector3i = to - from
	var length: Vector3i = delta.abs()
	var direction: Vector3i = delta.sign()
	var cell: Vector3i = from
	var crossed := Vector3i.ZERO
	# The line leaves its nth cell along an axis at (2n + 1) / (2 * length).
	# Multiplying by all lengths keeps the comparison in whole numbers.
	var scale := Vector3i(
		maxi(1, length.y) * maxi(1, length.z),
		maxi(1, length.x) * maxi(1, length.z),
		maxi(1, length.x) * maxi(1, length.y),
	)
	const NEVER: int = 1 << 60
	while cell != to:
		var time_x: int = (2 * crossed.x + 1) * scale.x if crossed.x < length.x else NEVER
		var time_y: int = (2 * crossed.y + 1) * scale.y if crossed.y < length.y else NEVER
		var time_z: int = (2 * crossed.z + 1) * scale.z if crossed.z < length.z else NEVER
		var soonest: int = mini(time_x, mini(time_y, time_z))
		var step := Vector3i(
			int(time_x == soonest), int(time_y == soonest), int(time_z == soonest)
		)
		if step.x + step.y + step.z > 1 and _corner_is_closed(grid, cell, step * direction):
			return false
		crossed += step
		cell += step * direction
		if cell != to and grid.is_solid(cell):
			return false
	return true


## True if solid terrain next to the target shields it from this attacker.
## It counts on any side that the attack mostly comes from, above and below included.
static func has_cover(grid: BattleGrid, attacker: Vector3i, target: Vector3i) -> bool:
	var delta: Vector3i = attacker - target
	var length: Vector3i = delta.abs()
	var longest: int = maxi(length.x, maxi(length.y, length.z))
	if longest <= 1:
		return false
	for axis: int in 3:
		if length[axis] * 2 >= longest:
			var side := Vector3i.ZERO
			side[axis] = signi(delta[axis])
			if grid.is_solid(target + side):
				return true
	return false


## Checks from both ends of the step, so that the answer is the same in reverse.
static func _corner_is_closed(grid: BattleGrid, cell: Vector3i, step: Vector3i) -> bool:
	return _sides_are_solid(grid, cell, step) or _sides_are_solid(grid, cell + step, -step)


static func _sides_are_solid(grid: BattleGrid, cell: Vector3i, step: Vector3i) -> bool:
	for axis: int in 3:
		if step[axis] == 0:
			continue
		var side := Vector3i.ZERO
		side[axis] = step[axis]
		if not grid.is_solid(cell + side):
			return false
	return true
