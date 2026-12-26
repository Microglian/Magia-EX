extends GutTest

const SOLID := BattleGrid.Cell.SOLID
const PLATFORM := BattleGrid.Cell.PLATFORM
const FLY := MoveMap.Mode.FLY
const GROUND := MoveMap.Mode.GROUND

var grid: BattleGrid


func before_each() -> void:
	grid = BattleGrid.new(Vector3i(8, 6, 8))


func test_index_and_cell_match_everywhere() -> void:
	var wrong: int = 0
	for i: int in grid.kinds.size():
		if grid.index(grid.cell_at(i)) != i:
			wrong += 1
	assert_eq(wrong, 0)


func test_bounds() -> void:
	assert_true(grid.contains(Vector3i(7, 5, 7)))
	assert_false(grid.contains(Vector3i(8, 0, 0)))
	assert_false(grid.contains(Vector3i(0, 6, 0)))
	assert_false(grid.contains(Vector3i(0, 0, -1)))


func test_large_unit_fills_all_its_cells() -> void:
	grid.place_unit(3, Vector3i(1, 0, 1), Vector3i(2, 3, 2))
	assert_eq(grid.unit_at(Vector3i(2, 2, 2)), 3)
	assert_eq(grid.unit_at(Vector3i(3, 0, 1)), BattleGrid.NO_UNIT)
	assert_false(grid.fits(4, Vector3i(2, 2, 2), Vector3i.ONE))
	assert_true(grid.fits(3, Vector3i(2, 0, 1), Vector3i(2, 3, 2)), "does not block itself")
	assert_false(grid.fits(4, Vector3i(7, 0, 0), Vector3i(2, 1, 1)), "must be inside the map")


func test_terrain_breaks_when_durability_runs_out() -> void:
	var cell := Vector3i(2, 0, 2)
	grid.set_cell(cell, SOLID, 30)
	assert_false(grid.damage_cell(cell, 20))
	assert_true(grid.damage_cell(cell, 20))
	assert_eq(grid.kind(cell), BattleGrid.Cell.OPEN)
	grid.set_cell(cell, SOLID)
	assert_false(grid.damage_cell(cell, 9999), "unbreakable")


func test_landing() -> void:
	grid.set_cell(Vector3i(1, 1, 1), SOLID)
	assert_eq(grid.landing_cell(0, Vector3i(1, 5, 1), Vector3i.ONE), Vector3i(1, 2, 1))
	assert_eq(grid.landing_cell(0, Vector3i(3, 5, 3), Vector3i.ONE), Vector3i(3, 0, 3))
	grid.set_cell(Vector3i(3, 2, 3), PLATFORM)
	assert_eq(grid.landing_cell(0, Vector3i(3, 5, 3), Vector3i.ONE), Vector3i(3, 2, 3))
	grid.has_floor = false
	assert_eq(grid.landing_cell(0, Vector3i(5, 3, 5), Vector3i.ONE).y, -1)


func _map(start: Vector3i, mode: MoveMap.Mode, move: int, body := Vector3i.ONE) -> MoveMap:
	grid.place_unit(0, start, body)
	return MoveMap.build(grid, 0, start, body, mode, move)


func test_flying_reaches_all_cells_within_range() -> void:
	var start := Vector3i(4, 3, 4)
	var map: MoveMap = _map(start, FLY, 2)
	assert_eq(map.cells.size(), 25, "a full octahedron of radius 2")
	assert_true(map.can_stop(start + Vector3i(0, 2, 0)))
	assert_false(map.can_stop(start + Vector3i(1, 1, 1)))


func test_flying_goes_around_walls() -> void:
	for y: int in 6:
		for z: int in 8:
			if not (y == 5 and z == 4):
				grid.set_cell(Vector3i(5, y, z), SOLID)
	var map: MoveMap = _map(Vector3i(4, 3, 4), FLY, 6)
	assert_eq(map.cost(Vector3i(6, 5, 4)), 4)
	assert_eq(map.cost(Vector3i(6, 3, 4)), 6)
	var path: Array[Vector3i] = map.path_to(Vector3i(6, 3, 4))
	assert_eq(path.size(), 7)
	assert_true(Vector3i(5, 5, 4) in path)


func test_large_flyer_needs_room() -> void:
	for y: int in 6:
		for z: int in 8:
			if z != 4:
				grid.set_cell(Vector3i(5, y, z), SOLID)
	assert_true(_map(Vector3i(2, 1, 4), FLY, 5).can_stop(Vector3i(6, 1, 4)))
	grid.occupants.fill(BattleGrid.NO_UNIT)
	assert_false(_map(Vector3i(2, 1, 4), FLY, 9, Vector3i(2, 2, 2)).can_stop(Vector3i(6, 1, 4)))


func test_walking_climbs_one_and_drops_three() -> void:
	grid.set_cell(Vector3i(2, 0, 1), SOLID)
	for y: int in 2:
		grid.set_cell(Vector3i(3, y, 1), SOLID)
	for y: int in 5:
		grid.set_cell(Vector3i(1, y, 0), SOLID)
	var map: MoveMap = _map(Vector3i(1, 0, 1), GROUND, 7)
	assert_eq(map.cost(Vector3i(2, 1, 1)), 2, "climbing costs one extra")
	assert_eq(map.cost(Vector3i(3, 2, 1)), 4)
	assert_eq(map.cost(Vector3i(4, 0, 1)), 5, "drops two cells for the price of one step")
	assert_false(map.can_stop(Vector3i(1, 5, 0)), "too high to climb")
	assert_false(map.can_stop(Vector3i(1, 1, 1)), "cannot stand in mid-air")


func test_walking_does_not_drop_too_far() -> void:
	for y: int in 4:
		grid.set_cell(Vector3i(0, y, 0), SOLID)
	assert_eq(_map(Vector3i(0, 4, 0), GROUND, 5).cells.size(), 1)


func test_friends_can_be_passed_but_not_stopped_on() -> void:
	for y: int in 6:
		for z: int in 8:
			if not (y == 0 and z == 0):
				grid.set_cell(Vector3i(3, y, z), SOLID)
	grid.place_unit(0, Vector3i(2, 0, 0), Vector3i.ONE)
	grid.place_unit(1, Vector3i(3, 0, 0), Vector3i.ONE)
	var alone: MoveMap = MoveMap.build(grid, 0, Vector3i(2, 0, 0), Vector3i.ONE, FLY, 3)
	assert_false(alone.can_stop(Vector3i(4, 0, 0)))
	var friends: Dictionary[int, bool] = {1: true}
	var together: MoveMap = MoveMap.build(grid, 0, Vector3i(2, 0, 0), Vector3i.ONE, FLY, 3, friends)
	assert_true(together.can_stop(Vector3i(4, 0, 0)))
	assert_false(together.can_stop(Vector3i(3, 0, 0)))


## The target is 5 ms on a desktop. The limit here is looser, because shared test
## machines are slow.
func test_largest_map_is_fast_enough() -> void:
	grid = BattleGrid.new(Vector3i(18, 12, 18))
	var fastest: float = INF
	for i: int in 5:
		var started: int = Time.get_ticks_usec()
		var map: MoveMap = _map(Vector3i(9, 6, 9), FLY, 60)
		fastest = minf(fastest, (Time.get_ticks_usec() - started) / 1000.0)
		assert_eq(map.cells.size(), 18 * 12 * 18)
	gut.p("Reaching every cell took %.2f ms" % fastest)
	assert_lt(fastest, 15.0)
