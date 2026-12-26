extends GutTest

const SOLID := BattleGrid.Cell.SOLID
const Shape := GridShapes.Shape

var grid: BattleGrid


func before_each() -> void:
	grid = BattleGrid.new(Vector3i(9, 9, 9))


func test_walls_block_sight_and_platforms_do_not() -> void:
	var a := Vector3i(1, 4, 4)
	var b := Vector3i(7, 4, 4)
	assert_true(GridSight.can_see(grid, a, b))
	grid.set_cell(Vector3i(4, 4, 4), BattleGrid.Cell.PLATFORM)
	assert_true(GridSight.can_see(grid, a, b))
	grid.set_cell(Vector3i(4, 4, 4), SOLID)
	assert_false(GridSight.can_see(grid, a, b))
	assert_true(GridSight.can_see(grid, a + Vector3i.UP, b + Vector3i.UP), "over the wall")


func test_sight_passes_one_corner_but_not_a_closed_diagonal() -> void:
	var a := Vector3i(3, 3, 3)
	var b := Vector3i(4, 4, 3)
	grid.set_cell(Vector3i(4, 3, 3), SOLID)
	assert_true(GridSight.can_see(grid, a, b))
	grid.set_cell(Vector3i(3, 4, 3), SOLID)
	assert_false(GridSight.can_see(grid, a, b))


func test_sight_is_the_same_in_both_directions() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	for i: int in 250:
		grid.set_cell(_random_cell(random), SOLID)
	var different: int = 0
	for i: int in 5000:
		var a: Vector3i = _random_cell(random)
		var b: Vector3i = _random_cell(random)
		if GridSight.can_see(grid, a, b) != GridSight.can_see(grid, b, a):
			different += 1
	assert_eq(different, 0)


func _random_cell(random: RandomNumberGenerator) -> Vector3i:
	return Vector3i(random.randi() % 9, random.randi() % 9, random.randi() % 9)


func test_cover_depends_on_direction() -> void:
	var target := Vector3i(4, 4, 4)
	grid.set_cell(target + Vector3i(1, 0, 0), SOLID)
	assert_true(GridSight.has_cover(grid, Vector3i(8, 4, 6), target), "from the covered side")
	assert_false(GridSight.has_cover(grid, Vector3i(0, 4, 4), target), "from behind")
	assert_false(GridSight.has_cover(grid, Vector3i(4, 8, 4), target), "from above")
	assert_false(GridSight.has_cover(grid, Vector3i(4, 4, 5), target), "right beside her")


func test_cover_from_above_and_below() -> void:
	var target := Vector3i(4, 4, 4)
	grid.set_cell(target + Vector3i.UP, SOLID)
	assert_true(GridSight.has_cover(grid, Vector3i(6, 8, 4), target))
	assert_false(GridSight.has_cover(grid, Vector3i(6, 0, 4), target))
	grid.set_cell(target + Vector3i.DOWN, SOLID)
	assert_true(GridSight.has_cover(grid, Vector3i(6, 0, 4), target))


func test_shape_sizes_on_every_axis() -> void:
	var expected: Dictionary[Shape, int] = {
		Shape.SINGLE: 1,
		Shape.LINE: 3,
		Shape.BEAM: 15,
		Shape.COLUMN: 7,
		Shape.PLANE: 49,
		Shape.CONE: 1 + 13 + 13,
		Shape.CUBE: 343,
		Shape.CROSS: 19,
	}
	for shape: Shape in expected:
		for direction: Vector3i in BattleGrid.DIRECTIONS:
			assert_eq(
				GridShapes.offsets(shape, direction, 3).size(), expected[shape],
				"%s along %s" % [Shape.find_key(shape), direction]
			)


func test_directed_shapes_follow_their_direction() -> void:
	for direction: Vector3i in BattleGrid.DIRECTIONS:
		for shape: Shape in [Shape.LINE, Shape.BEAM, Shape.CONE]:
			for offset: Vector3i in GridShapes.offsets(shape, direction, 3):
				var along: int = offset.x * direction.x + offset.y * direction.y + offset.z * direction.z
				assert_between(along, 1, 3)
		for shape: Shape in [Shape.PLANE, Shape.RING]:
			for offset: Vector3i in GridShapes.offsets(shape, direction, 2):
				assert_eq(offset * direction, Vector3i.ZERO)


func test_sphere_and_ring() -> void:
	assert_eq(GridShapes.offsets(Shape.SPHERE, Vector3i.UP, 1).size(), 7)
	var sphere: Array[Vector3i] = GridShapes.offsets(Shape.SPHERE, Vector3i.UP, 2)
	assert_true(Vector3i(1, 1, 1) in sphere)
	assert_false(Vector3i(2, 2, 0) in sphere)
	var ring: Array[Vector3i] = GridShapes.offsets(Shape.RING, Vector3i.UP, 2)
	assert_true(Vector3i(2, 0, 0) in ring)
	assert_false(Vector3i.ZERO in ring)
	assert_false(Vector3i(1, 0, 0) in ring)


func test_line_stops_at_a_wall_but_touches_it() -> void:
	grid.set_cell(Vector3i(5, 4, 4), SOLID)
	var cells: Array[Vector3i] = GridShapes.cells(
		grid, Shape.LINE, Vector3i(2, 4, 4), Vector3i(1, 0, 0), 6
	)
	assert_eq(cells, [Vector3i(3, 4, 4), Vector3i(4, 4, 4), Vector3i(5, 4, 4)] as Array[Vector3i])


func test_shapes_stay_inside_the_map() -> void:
	for cell: Vector3i in GridShapes.cells(grid, Shape.CUBE, Vector3i.ZERO, Vector3i.UP, 2):
		assert_true(grid.contains(cell))


func test_chain_jumps_to_the_nearest() -> void:
	var near := Vector3i(3, 1, 1)
	var far := Vector3i(3, 4, 1)
	var candidates: Array[Vector3i] = [far, near, Vector3i(8, 8, 8)]
	assert_eq(
		GridShapes.chain(grid, Vector3i(1, 1, 1), candidates, 3, 5),
		[Vector3i(1, 1, 1), near, far] as Array[Vector3i]
	)
	assert_eq(GridShapes.chain(grid, Vector3i(1, 1, 1), candidates, 3, 2).size(), 2)
