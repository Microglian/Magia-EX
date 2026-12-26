class_name MapBattleTest
extends GutTest
## Plays the real maps between two computer teams. Each map has its own test file,
## so that they can run at the same time.

const TEAM: PackedStringArray = [
	"s3_hero_form_1", "s3_lancer_form_1", "s3_brains_form_1", "s3_brawn_form_1", "s3_heart_form_1",
]
const BATTLES_PER_MAP: int = 34
const TURN_LIMIT: int = 400


func _start(map: MapData) -> Battle:
	var team: Array[UnitData] = []
	for id: String in TEAM:
		team.append(Content.unit(id))
	var battle: Battle = Battle.create(map, team)
	battle.begin()
	return battle


## The map to play. Each test file overrides this.
func map_id() -> String:
	return ""


## The forecast must match the result exactly, and saving must lose nothing.
func check_forecasts_replays_and_saves_are_exact() -> void:
	var map: MapData = Content.map(map_id())
	var battle: Battle = _start(map)
	var wrong: PackedStringArray = []
	var noise := RandomNumberGenerator.new()
	noise.seed = 3
	var turns: int = 0
	while battle.result == Battle.Result.ONGOING and turns < TURN_LIMIT:
		turns += 1
		var turn_unit: int = battle.active_id
		for command: Dictionary in BattleAi.plan(battle, noise):
			var expected: Array[Dictionary] = []
			if command["type"] == "ability":
				expected = battle.forecast(battle.active_unit().cell, command)
			var events: Array[Dictionary] = battle.execute(command)
			if var_to_str(events.slice(0, expected.size())) != var_to_str(expected):
				wrong.append("%s turn %d" % [map.id, turns])
			if battle.last_error != "":
				wrong.append("%s turn %d: %s" % [map.id, turns, battle.last_error])
			if battle.active_id != turn_unit or battle.result != Battle.Result.ONGOING:
				break
		if battle.active_id == turn_unit and battle.result == Battle.Result.ONGOING:
			battle.execute({"type": "wait"})
		if turns == 10:
			battle = Battle.from_dict(str_to_var(var_to_str(battle.to_dict())))
	assert_eq(wrong, PackedStringArray())

	var replay: Battle = _start(map)
	for command: Dictionary in battle.history:
		replay.execute(command)
	assert_eq(var_to_str(replay.to_dict()), var_to_str(battle.to_dict()), "replay of %s" % map.id)


func check_computer_teams_always_finish() -> void:
	var slowest: int = 0
	var map: MapData = Content.map(map_id())
	var unfinished: int = 0
	for seed_value: int in BATTLES_PER_MAP:
		var battle: Battle = _start(map)
		var noise := RandomNumberGenerator.new()
		noise.seed = seed_value
		var turns: int = 0
		while battle.result == Battle.Result.ONGOING and turns < TURN_LIMIT:
			var started: int = Time.get_ticks_usec()
			BattleAi.take_turn(battle, noise)
			slowest = maxi(slowest, Time.get_ticks_usec() - started)
			turns += 1
		unfinished += int(battle.result == Battle.Result.ONGOING)
	assert_eq(unfinished, 0, map.id)
	gut.p("Slowest computer turn: %.1f ms" % (slowest / 1000.0))
