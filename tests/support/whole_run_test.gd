class_name WholeRunTest
extends GutTest
## Plays whole runs without graphics, saving and loading after every step. Each
## protagonist has her own test file, so that they can run at the same time.

const RUNS: int = 3


func play_runs(lead: String) -> void:
	for i: int in RUNS:
		var run: Run = Run.start(Content.protagonist(lead), 100 + i)
		var player := RunPlayer.new(run, i)
		var wrong: PackedStringArray = []
		player.after_step = func(now: Run) -> void:
			var saved: String = var_to_str(now.to_dict())
			var again: Dictionary = bytes_to_var(var_to_bytes(now.to_dict()))
			if var_to_str(Run.from_dict(again).to_dict()) != saved:
				wrong.append("a save in phase %s" % Run.Phase.find_key(now.phase))
			var problem: String = _problem(now)
			if problem != "":
				wrong.append(problem)
		player.play()
		assert_true(run.is_over(), "the run ends")
		assert_eq("\n".join(wrong), "")
		gut.p("%s: %s after %d battles, %d pulls" % [
			lead, Run.Phase.find_key(run.phase), player.battles.size(), run.record.get("pulls", 0),
		])


func _problem(run: Run) -> String:
	if run.tickets < 0 or run.money < 0:
		return "less than nothing in the purse"
	for member: RunMember in run.members:
		if member.retired and member.hp != 0 or not member.retired and member.hp < 1 or member.hp > member.max_hp():
			return "%s has %d HP" % [member.unit_id, member.hp]
	var ids: Dictionary[String, bool] = {}
	for member: RunMember in run.members:
		if ids.has(member.unit_id):
			return "%s is here twice" % member.unit_id
		ids[member.unit_id] = true
	return ""
