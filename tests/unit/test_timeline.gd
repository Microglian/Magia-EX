extends GutTest
## Turn order rules from docs/CONCEPT.md, section 6.

var timeline: Timeline


func before_each() -> void:
	timeline = Timeline.new()


func _turns(count: int) -> Array[int]:
	var order: Array[int] = []
	for i: int in count:
		order.append(timeline.start_next_turn())
		timeline.finish_turn()
	return order


func test_action_value_comes_from_speed() -> void:
	timeline.add(0, 100, 0)
	timeline.add(1, 160, 1)
	assert_almost_eq(timeline.action_value(0), 100.0, 0.001)
	assert_almost_eq(timeline.action_value(1), 62.5, 0.001)


func test_faster_units_act_more_often() -> void:
	timeline.add(0, 100, 0)
	timeline.add(1, 200, 1)
	timeline.add(2, 90, 2)
	assert_eq(_turns(5), [1, 0, 1, 2, 1] as Array[int])


func test_ties_go_by_rank() -> void:
	timeline.add(5, 100, 100)
	timeline.add(6, 100, 1)
	timeline.add(7, 100, 0)
	assert_eq(_turns(3), [7, 6, 5] as Array[int])


func test_speed_change_keeps_the_remaining_gauge() -> void:
	timeline.add(0, 100, 0)
	timeline.add(1, 200, 1)
	timeline.start_next_turn()
	assert_almost_eq(timeline.action_value(0), 50.0, 0.001)
	timeline.set_speed(0, 125)
	assert_almost_eq(timeline.action_value(0), 40.0, 0.001)


func test_advance_and_delay_use_a_full_gauge() -> void:
	timeline.add(0, 100, 0)
	timeline.advance(0, 0.25)
	assert_almost_eq(timeline.action_value(0), 75.0, 0.001)
	timeline.delay(0, 0.5)
	assert_almost_eq(timeline.action_value(0), 125.0, 0.001, "can go past a full gauge")
	timeline.advance(0, 1.0)
	assert_almost_eq(timeline.action_value(0), 25.0, 0.001, "a full advance is not immediate")
	timeline.advance(0, 1.0)
	assert_eq(timeline.action_value(0), 0.0, "never below 0")


func test_immediate_action_ignores_delay() -> void:
	timeline.add(0, 200, 0)
	timeline.add(1, 100, 1)
	timeline.delay(1, 3.0)
	timeline.act_immediately(1)
	assert_eq(timeline.start_next_turn(), 1)
	assert_eq(timeline.elapsed, 0.0)


func test_latest_advanced_unit_goes_first() -> void:
	for id: int in 3:
		timeline.add(id, 100, id)
	timeline.act_immediately(1)
	timeline.act_immediately(2)
	assert_eq(_turns(3), [2, 1, 0] as Array[int])


func test_advancing_yourself_applies_after_your_turn() -> void:
	timeline.add(0, 100, 0)
	timeline.start_next_turn()
	timeline.advance(0, 0.3)
	timeline.finish_turn()
	assert_almost_eq(timeline.action_value(0), 70.0, 0.001)


func test_extra_turn_does_not_touch_the_gauge() -> void:
	timeline.add(0, 100, 0)
	timeline.add(1, 80, 1)
	timeline.start_next_turn()
	timeline.add_extra_turn(1)
	timeline.finish_turn()
	assert_eq(timeline.start_next_turn(), 1)
	timeline.finish_turn()
	assert_almost_eq(timeline.action_value(1), 25.0, 0.001)
	assert_almost_eq(timeline.action_value(0), 100.0, 0.001)


func test_rounds() -> void:
	assert_eq(Timeline.round_at(0), 1)
	assert_eq(Timeline.round_at(149.9), 1)
	assert_eq(Timeline.round_at(150), 2)
	assert_eq(Timeline.round_at(249.9), 2)
	assert_eq(Timeline.round_at(250), 3)


func test_preview_matches_what_happens() -> void:
	timeline.add(0, 104, 0)
	timeline.add(1, 118, 1)
	timeline.add(2, 91, 2)
	timeline.delay(1, 0.4)
	timeline.start_next_turn()
	var expected: Array[int] = []
	for turn: Dictionary in timeline.preview(10):
		var id: int = turn["id"]
		expected.append(id)
	timeline.finish_turn()
	assert_eq(_turns(10), expected)


func test_removed_unit_never_acts() -> void:
	timeline.add(0, 100, 0)
	timeline.add(1, 300, 1)
	timeline.add_extra_turn(1)
	timeline.remove(1)
	assert_eq(_turns(2), [0, 0] as Array[int])


func test_empty_timeline() -> void:
	assert_eq(timeline.start_next_turn(), -1)
