extends GutTest
## Saves must never lose anything, and a damaged save must not end a run.

const PATH: String = "user://test_run_saving.save"


func after_each() -> void:
	SaveFile.remove(PATH)


func test_a_save_comes_back_as_it_was() -> void:
	var data: Dictionary = {"version": 1, "cell": Vector3i(1, 2, 3), "list": [1, "a", {"b": 2.5}]}
	assert_true(SaveFile.write(PATH, data))
	assert_eq(var_to_str(SaveFile.read(PATH)), var_to_str(data))
	SaveFile.remove(PATH)
	assert_true(SaveFile.read(PATH).is_empty())


func test_a_damaged_save_falls_back_to_the_one_before() -> void:
	SaveFile.write(PATH, {"version": 1, "number": 1})
	SaveFile.write(PATH, {"version": 1, "number": 2})
	assert_eq(SaveFile.read(PATH)["number"], 2)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	for broken: PackedByteArray in [bytes.slice(0, bytes.size() - 4), PackedByteArray(), bytes.duplicate()]:
		if broken.size() == bytes.size():
			broken[40] = broken[40] ^ 255
		var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
		file.store_buffer(broken)
		file.close()
		assert_eq(SaveFile.read(PATH)["number"], 1)
	# Saving again must not replace the good backup with the damaged file.
	SaveFile.write(PATH, {"version": 1, "number": 3})
	assert_eq(SaveFile.read(PATH)["number"], 3)
	assert_eq(SaveFile.read(PATH + SaveFile.BACKUP)["number"], 1)


func test_an_old_save_is_brought_up_to_date() -> void:
	SaveFile.write(PATH, {"version": 1, "coins": 5})
	var migrations: Dictionary[int, Callable] = {
		1: func(old: Dictionary) -> Dictionary: return {"version": 1, "money": old["coins"]},
	}
	assert_eq(SaveFile.read(PATH, 2, migrations), {"version": 2, "money": 5})
	assert_true(SaveFile.read(PATH, 3, migrations).is_empty(), "no way from 2 to 3")


## Plays on from a save in the middle of a battle, and compares with the original.
func test_a_battle_goes_on_exactly_where_it_stopped() -> void:
	var run: Run = Run.start(Content.protagonist("s1_lead"), 9)
	run.pull(run.tickets)
	run.soldiers.append(RunMember.create("soldier_medic"))
	run.go_to(run.open_nodes()[0])
	run.start_battle(run.suggested_team())
	run.battle.begin()
	for i: int in 9:
		BattleAi.take_turn(run.battle)
	assert_eq(run.battle.result, Battle.Result.ONGOING)
	SaveFile.write(PATH, run.to_dict())
	var copy: Run = Run.from_dict(SaveFile.read(PATH))
	for each: Run in [run, copy]:
		var player := RunPlayer.new(each, 5)
		player.step()
		for i: int in 3:
			if not each.is_over():
				player.step()
	assert_eq(var_to_str(copy.to_dict()), var_to_str(run.to_dict()))
