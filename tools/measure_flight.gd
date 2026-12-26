extends SceneTree
## Measures how much flight matters on a map, with computer-controlled girls:
##
##   godot --headless --path . -s tools/measure_flight.gd -- <map> [battles]
##
## Plays every battle twice, once with girls who may fly and once with girls who may
## not. In normal battles both should win about equally often. Against a boss, those
## who stay on the ground should win clearly less often.

const TEAM: PackedStringArray = [
	"s3_hero_form_1", "s3_lancer_form_1", "s3_brains_form_1", "s3_brawn_form_1", "s3_heart_form_1",
]
const TURN_LIMIT: int = 400


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map: MapData = Content.map(arguments[0])
	var battles: int = int(arguments[1]) if arguments.size() > 1 else 40
	for on_foot: bool in [false, true]:
		var wins: int = 0
		var turns: int = 0
		var in_the_air: int = 0
		var take_offs: int = 0
		var fallen: int = 0
		var rounds: int = 0
		for seed_value: int in battles:
			var battle: Battle = _start(map)
			var noise := RandomNumberGenerator.new()
			noise.seed = seed_value
			for i: int in TURN_LIMIT:
				if battle.result != Battle.Result.ONGOING:
					break
				var unit: BattleUnit = battle.active_unit()
				var is_girl: bool = unit.side == Battle.PLAYER
				var events: Array[Dictionary] = BattleAi.take_turn(battle, noise, on_foot and is_girl)
				if not is_girl:
					continue
				turns += 1
				for event: Dictionary in events:
					if event.get("unit", -1) == unit.id:
						take_offs += int(event["type"] == "took_off")
						in_the_air += int(event["type"] == "hovered")
			wins += int(battle.result == Battle.Result.WON)
			fallen += 5 - battle.side_units(Battle.PLAYER).size()
			rounds += battle.timeline.round_number()
		print("%s, %s: won %d of %d, %.1f girls lost, %.1f rounds, %.1f take-offs a battle, %.0f%% of turns ended in the air" % [
			map.id, "on foot" if on_foot else "may fly", wins, battles, float(fallen) / battles,
			float(rounds) / battles, float(take_offs) / battles, 100.0 * in_the_air / maxi(1, turns),
		])
	quit()


func _start(map: MapData) -> Battle:
	var team: Array[UnitData] = []
	for id: String in TEAM:
		team.append(Content.unit(id))
	var battle: Battle = Battle.create(map, team)
	battle.begin()
	return battle
