extends MapBattleTest


func map_id() -> String:
	return "tower_street"


func test_forecasts_replays_and_saves_are_exact() -> void:
	check_forecasts_replays_and_saves_are_exact()


func test_computer_teams_always_finish() -> void:
	check_computer_teams_always_finish()
