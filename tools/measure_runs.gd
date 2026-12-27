extends SceneTree
## Plays whole runs with computer-controlled girls, and reports how they went:
##
##   godot --headless --path . -s tools/measure_runs.gd -- <protagonist> [runs] [first seed]
##
## Example: tools/measure_runs.gd -- s3_hero 10


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var lead: ProtagonistData = Content.protagonist(arguments[0])
	var runs: int = int(arguments[1]) if arguments.size() > 1 else 10
	var first: int = int(arguments[2]) if arguments.size() > 2 else 0
	for i: int in runs:
		var run: Run = Run.start(lead, first + i)
		var player := RunPlayer.new(run, first + i)
		player.play()
		var turns: int = 0
		var words: PackedStringArray = []
		for battle: Dictionary in player.battles:
			turns += battle["turns"]
			words.append("%s:%d/%d r%d" % [
				battle["encounter"], int(battle["team"]) - int(battle["lost"]), battle["team"], battle["rounds"],
			])
		print("%s seed %d: %s in area %d, %d battles, %d turns, %d pulls, %d girls | %s" % [
			lead.id, first + i, "WON" if run.phase == Run.Phase.WON else "lost", run.area + 1,
			player.battles.size(), turns, run.record.get("pulls", 0), run.members.size(), ", ".join(words),
		])
	quit()
