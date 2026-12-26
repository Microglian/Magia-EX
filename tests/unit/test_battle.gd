extends GutTest
## Battle rules. Uses small made-up units, so that balancing content breaks nothing.

const Kind := EffectData.Kind
const NEAR := Vector3i(4, 0, 4)

var battle: Battle


func after_all() -> void:
	Content.reset()


## An empty 9 x 7 x 9 battle.
func _battle() -> Battle:
	var map := MapData.new()
	map.size = Vector3i(9, 7, 9)
	map.objective = BattleObjective.new()
	return Battle.create(map, [])


func _data(id: String, changes: Dictionary = {}) -> UnitData:
	var data := UnitData.new()
	data.id = id
	data.character_id = id
	data.defence = 0
	data.resistance = 0
	for field: String in changes:
		data.set(field, changes[field])
	Content.register(data)
	return data


func _ability(id: String, effects: Array[EffectData], changes: Dictionary = {}) -> AbilityData:
	var ability := AbilityData.new()
	ability.id = id
	ability.effects = effects
	for field: String in changes:
		ability.set(field, changes[field])
	Content.register(ability)
	return ability


func _effect(kind: Kind, changes: Dictionary = {}) -> EffectData:
	var effect := EffectData.new()
	effect.kind = kind
	for field: String in changes:
		effect.set(field, changes[field])
	return effect


## A fast girl with the ability at NEAR, and one enemy.
func _duel(ability: AbilityData, enemy_cell: Vector3i, enemy: Dictionary = {}) -> void:
	battle = _battle()
	battle.add_unit(
		_data("t_girl", {
			"speed": 200, "mana_regen": 0, "ability_ids": PackedStringArray([ability.id]),
		}),
		Battle.PLAYER, NEAR, true
	)
	battle.add_unit(_data("t_enemy", enemy), Battle.ENEMY, enemy_cell, false)
	battle.begin()


func _use(ability: AbilityData, target: Vector3i, direction := Vector3i.UP) -> Array[Dictionary]:
	return battle.execute({
		"type": "ability", "id": ability.id, "target": target, "direction": direction,
	})


func _of_type(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	return events.filter(func(event: Dictionary) -> bool: return event["type"] == type)


func test_move_then_act_then_turn_ends() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)])
	_duel(hit, NEAR + Vector3i(3, 0, 0))
	battle.execute({"type": "move", "to": NEAR + Vector3i(2, 0, 0)})
	assert_eq(battle.last_error, "")
	assert_eq(battle.active_id, 0, "still her turn")
	battle.execute({"type": "move", "to": NEAR})
	assert_eq(battle.last_error, "ERROR_ALREADY_MOVED")
	var events: Array[Dictionary] = _use(hit, NEAR + Vector3i(3, 0, 0))
	assert_eq(_of_type(events, "damaged")[0]["amount"], 20)
	assert_eq(_of_type(events, "turn_ended").size(), 1)


func test_can_act_and_then_move() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)])
	_duel(hit, NEAR + Vector3i(1, 0, 0))
	_use(hit, NEAR + Vector3i(1, 0, 0))
	assert_true(battle.can_move)
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	assert_eq(battle.last_error, "")
	assert_false(battle.can_undo(), "nothing can be undone after acting")


func test_undo_restores_everything() -> void:
	_duel(_ability("t_hit", [_effect(Kind.DAMAGE)]), Vector3i(8, 0, 8))
	var before: Dictionary = battle.to_dict()
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 4, 0)})
	assert_ne(var_to_str(battle.to_dict()), var_to_str(before))
	assert_true(battle.undo_move())
	assert_eq(var_to_str(battle.to_dict()), var_to_str(before))
	assert_false(battle.undo_move())


func test_refused_commands_change_nothing() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)], {"mana_cost": 10})
	_duel(hit, NEAR + Vector3i(4, 0, 0))
	var before: String = var_to_str(battle.to_dict())
	assert_eq(_use(hit, NEAR + Vector3i(4, 0, 0)).size(), 0)
	assert_eq(battle.last_error, "ERROR_BAD_TARGET")
	battle.execute({"type": "move", "to": Vector3i(4, 6, 0)})
	assert_eq(battle.last_error, "ERROR_CANNOT_REACH")
	battle.active_unit().mana = 5
	_use(hit, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.last_error, "ERROR_NO_MANA")
	battle.active_unit().mana = 60
	assert_eq(var_to_str(battle.to_dict()), before)


func test_defence_elements_and_cover() -> void:
	var hit: AbilityData = _ability("t_shot", [_effect(Kind.DAMAGE)], {"attack_range": 6})
	var far := NEAR + Vector3i(4, 0, 2)
	_duel(hit, far, {"defence": 100})
	var girl: BattleUnit = battle.units[0]
	var enemy: BattleUnit = battle.units[1]
	var damage: EffectData = hit.effects[0]
	assert_eq(battle.damage_for(girl, enemy, damage, false), 10, "100 defence halves")
	assert_eq(battle.damage_for(girl, enemy, damage, true), 20, "spells use resistance")
	girl.data.element = UnitData.Element.WATER
	enemy.data.element = UnitData.Element.FLAME
	assert_eq(battle.damage_for(girl, enemy, damage, true), 25)
	assert_eq(battle.damage_for(enemy, girl, damage, true), 16)
	battle.grid.set_cell(far - Vector3i(1, 0, 0), BattleGrid.Cell.SOLID)
	assert_eq(battle.damage_for(girl, enemy, damage, true), 18, "25 with 30% off")


func test_shield_absorbs_before_hp() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)])
	_duel(hit, NEAR + Vector3i(1, 0, 0))
	battle.units[1].shield = 15
	_use(hit, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].hp, 95)
	assert_eq(battle.units[1].shield, 0)


func test_status_changes_speed_and_runs_out() -> void:
	var status := StatusData.new()
	status.id = "t_slow"
	status.helpful = false
	status.stat_percent = {"speed": -50}
	Content.register(status)
	var slow: AbilityData = _ability("t_slow_hit", [
		_effect(Kind.STATUS, {"status_id": "t_slow", "turns": 1}),
	])
	_duel(slow, NEAR + Vector3i(1, 0, 0))
	var before: float = battle.timeline.action_value(1)
	_use(slow, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].speed(), 50)
	assert_almost_eq(battle.timeline.action_value(1), before * 2.0, 0.01)
	while battle.active_id != 1:
		battle.execute({"type": "wait"})
	assert_eq(battle.units[1].speed(), 50)
	battle.execute({"type": "wait"})
	assert_eq(battle.units[1].speed(), 100, "ends with the bearer's turn")


func test_statuses_on_yourself_do_not_count_the_current_turn() -> void:
	var status := StatusData.new()
	status.id = "t_strong"
	status.stat_percent = {"attack": 50}
	Content.register(status)
	var buff: AbilityData = _ability("t_buff", [
		_effect(Kind.STATUS, {"status_id": "t_strong", "turns": 1}),
	], {"aim": AbilityData.Aim.SELF, "affects": AbilityData.Affects.ALLIES})
	_duel(buff, Vector3i(8, 0, 8))
	_use(buff, NEAR)
	battle.execute({"type": "wait"})
	assert_eq(battle.active_id, 0)
	assert_eq(battle.units[0].attack(), 30)
	battle.execute({"type": "wait"})
	assert_eq(battle.units[0].attack(), 20)


func test_nullify_cancels_one_enemy_spell() -> void:
	var spell: AbilityData = _ability("t_spell", [_effect(Kind.DAMAGE)], {"is_spell": true})
	_duel(spell, NEAR + Vector3i(1, 0, 0))
	var status := BattleUnit.Status.new()
	status.data = Content.status("nullify")
	status.turns = 9
	battle.units[1].statuses.append(status)
	var events: Array[Dictionary] = _use(spell, NEAR + Vector3i(1, 0, 0))
	assert_eq(_of_type(events, "nullified").size(), 1)
	assert_eq(battle.units[1].hp, 100)
	battle.execute({"type": "wait"})
	_use(spell, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].hp, 80)


func test_stunned_unit_loses_one_turn() -> void:
	var stun: AbilityData = _ability("t_stun", [
		_effect(Kind.STATUS, {"status_id": "stunned", "turns": 1}),
	])
	_duel(stun, NEAR + Vector3i(1, 0, 0), {"speed": 190})
	_use(stun, NEAR + Vector3i(1, 0, 0))
	var events: Array[Dictionary] = battle.execute({"type": "wait"})
	assert_eq(_of_type(events, "turn_lost").size(), 1)
	assert_eq(battle.active_id, 0)
	battle.execute({"type": "wait"})
	assert_eq(battle.active_id, 1)


func test_pushing_into_a_wall_hurts_and_breaks_it() -> void:
	var push: AbilityData = _ability("t_push", [_effect(Kind.MOVE, {"distance": 4})])
	_duel(push, NEAR + Vector3i(1, 0, 0))
	battle.grid.set_cell(NEAR + Vector3i(3, 0, 0), BattleGrid.Cell.SOLID, 10)
	var events: Array[Dictionary] = _use(push, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].cell, NEAR + Vector3i(2, 0, 0))
	assert_eq(battle.units[1].hp, 100 - 21, "20 x 35% x 3 cells left")
	assert_eq(_of_type(events, "terrain_changed").size(), 1)


func test_pushing_into_a_unit_hurts_both() -> void:
	var push: AbilityData = _ability("t_push", [_effect(Kind.MOVE, {"distance": 4})])
	_duel(push, NEAR + Vector3i(1, 0, 0))
	battle.add_unit(_data("t_other"), Battle.ENEMY, NEAR + Vector3i(2, 0, 0), false)
	_use(push, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].hp, 100 - 28)
	assert_eq(battle.units[2].hp, 100 - 14)


func test_launched_ghoul_stays_up_until_its_turn_then_falls() -> void:
	var launch: AbilityData = _ability("t_launch", [
		_effect(Kind.MOVE, {"push": EffectData.Push.UP, "distance": 4}),
	])
	_duel(launch, NEAR + Vector3i(1, 0, 0), {"movement": MoveMap.Mode.GROUND, "speed": 150})
	_use(launch, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].cell.y, 4)
	assert_true(battle.units[1].airborne)
	battle.execute({"type": "wait"})
	assert_eq(battle.active_id, 1)
	assert_eq(battle.units[1].cell.y, 0)
	assert_eq(battle.units[1].hp, 100 - 24, "8% for each of 3 cells after the first")


func test_slam_into_the_ground() -> void:
	var slam: AbilityData = _ability("t_slam", [
		_effect(Kind.MOVE, {"push": EffectData.Push.DOWN, "distance": 3}),
	])
	_duel(slam, NEAR + Vector3i(1, 0, 0))
	_use(slam, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.units[1].hp, 100 - 21)


func test_breaking_the_ground_makes_units_fall_out_of_the_sky() -> void:
	var smash: AbilityData = _ability("t_smash", [
		_effect(Kind.TERRAIN, {"power": 50}),
	], {"aim": AbilityData.Aim.DIRECTION, "shape": GridShapes.Shape.LINE, "reach": 2})
	battle = _battle()
	battle.grid.has_floor = false
	battle.grid.set_cell(Vector3i(5, 3, 4), BattleGrid.Cell.SOLID, 40)
	battle.add_unit(
		_data("t_girl", {"speed": 200, "ability_ids": PackedStringArray(["t_smash"])}),
		Battle.PLAYER, Vector3i(4, 3, 4), true
	)
	battle.add_unit(
		_data("t_walker", {"movement": MoveMap.Mode.GROUND}), Battle.ENEMY, Vector3i(5, 4, 4), false
	)
	battle.begin()
	var events: Array[Dictionary] = _use(smash, Vector3i(5, 3, 4), Vector3i(1, 0, 0))
	assert_true(_of_type(events, "defeated")[0]["fell"])
	assert_eq(battle.result, Battle.Result.WON)


func test_large_units_cannot_be_pushed() -> void:
	var push: AbilityData = _ability("t_push", [_effect(Kind.MOVE, {"distance": 4})])
	_duel(push, NEAR + Vector3i(1, 0, 0), {"body": Vector3i(2, 2, 2)})
	_use(push, NEAR + Vector3i(1, 1, 0))
	assert_eq(battle.units[1].cell, NEAR + Vector3i(1, 0, 0))


func test_large_units_are_hit_once_by_an_area() -> void:
	var blast: AbilityData = _ability("t_blast", [_effect(Kind.DAMAGE)], {
		"aim": AbilityData.Aim.SELF, "shape": GridShapes.Shape.CUBE, "reach": 2,
	})
	_duel(blast, NEAR + Vector3i(1, 0, 0), {"body": Vector3i(2, 2, 2)})
	assert_eq(_of_type(_use(blast, NEAR), "damaged").size(), 1)


func test_dive_is_stronger_from_above() -> void:
	var dive: AbilityData = _ability("t_dive", [
		_effect(Kind.DAMAGE),
		_effect(Kind.DAMAGE, {"when": EffectData.When.CASTER_IS_ABOVE}),
		_effect(Kind.MOVE, {"push": EffectData.Push.CASTER_TO_TARGET}),
	], {"attack_range": 5})
	_duel(dive, NEAR + Vector3i(2, 0, 0))
	assert_eq(_of_type(_use(dive, NEAR + Vector3i(2, 0, 0)), "damaged").size(), 1)
	assert_eq(battle.units[0].distance_to(battle.units[1]), 1)
	_duel(dive, NEAR + Vector3i(2, 0, 0))
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	assert_eq(_of_type(_use(dive, NEAR + Vector3i(2, 0, 0)), "damaged").size(), 2)


func test_flying_down_before_attacking_hits_harder() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)], {"attack_range": 6})
	_duel(hit, NEAR + Vector3i(1, 0, 0))
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	assert_eq(_of_type(_use(hit, NEAR + Vector3i(1, 0, 0)), "damaged")[0]["amount"], 20)
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 1, 0)})
	assert_eq(_of_type(_use(hit, NEAR + Vector3i(1, 0, 0)), "damaged")[0]["amount"], 26)


func test_prepared_strike_follows_an_allys_attack() -> void:
	var prepare: AbilityData = _ability("t_prepare", [
		_effect(Kind.STATUS, {"status_id": "ni_no_yaiba", "turns": 3}),
	])
	_duel(prepare, NEAR + Vector3i(1, 0, 0), {"max_hp": 200, "speed": 1})
	_ability("t_hit", [_effect(Kind.DAMAGE)])
	battle.add_unit(
		_data("t_friend", {"ability_ids": PackedStringArray(["t_hit"])}),
		Battle.PLAYER, NEAR + Vector3i(2, 0, 0), true
	)
	_use(prepare, NEAR + Vector3i(1, 0, 0))
	while battle.active_id != 2:
		battle.execute({"type": "wait"})
	var events: Array[Dictionary] = _use(Content.ability("t_hit"), NEAR + Vector3i(1, 0, 0))
	assert_eq(_of_type(events, "follow_up").size(), 1)
	assert_eq(battle.units[1].hp, 200 - 20 - 34)
	assert_null(battle.units[1].find_status("ni_no_yaiba"), "used up")


func test_rewind_restores_allies_but_not_enemies() -> void:
	var rewind: AbilityData = _ability("t_rewind", [_effect(Kind.REWIND)], {
		"aim": AbilityData.Aim.SELF, "affects": AbilityData.Affects.ALLIES, "once_per_battle": true,
	})
	var smash: AbilityData = _ability("t_smash_all", [_effect(Kind.DAMAGE, {"power": 900})])
	_duel(rewind, Vector3i(8, 0, 8), {"speed": 190, "ability_ids": PackedStringArray([smash.id])})
	battle.add_unit(_data("t_victim", {"speed": 1}), Battle.PLAYER, Vector3i(7, 0, 8), true)
	battle.execute({"type": "wait"})
	assert_eq(battle.active_id, 1)
	_use(smash, Vector3i(7, 0, 8))
	battle.execute({"type": "wait"})
	assert_true(battle.units[2].defeated)
	battle.units[1].hp = 50
	_use(rewind, NEAR)
	assert_false(battle.units[2].defeated)
	assert_eq(battle.units[2].hp, 100)
	assert_eq(battle.units[2].cell, Vector3i(7, 0, 8))
	assert_true(battle.timeline.has(2))
	assert_eq(battle.units[1].hp, 50, "enemies stay as they are")
	battle.execute({"type": "wait"})
	while battle.active_id != 0:
		battle.execute({"type": "wait"})
	_use(rewind, NEAR)
	assert_eq(battle.last_error, "ERROR_ONCE")


func test_revive_brings_back_the_latest_fallen_ally() -> void:
	var revive: AbilityData = _ability("t_revive", [_effect(Kind.REVIVE, {"power": 50})], {
		"aim": AbilityData.Aim.CELL, "affects": AbilityData.Affects.ALLIES, "attack_range": 3,
	})
	_duel(revive, Vector3i(8, 0, 8))
	battle.add_unit(_data("t_first"), Battle.PLAYER, Vector3i(0, 0, 0), true)
	battle.add_unit(_data("t_second"), Battle.PLAYER, Vector3i(0, 0, 1), true)
	battle._defeat(battle.units[2])
	battle._defeat(battle.units[3])
	_use(revive, NEAR + Vector3i(0, 1, 0))
	assert_true(battle.units[2].defeated)
	assert_false(battle.units[3].defeated)
	assert_eq(battle.units[3].hp, 50)
	assert_eq(battle.unit_at(NEAR + Vector3i(0, 1, 0)), battle.units[3])


func test_quick_warp_goes_through_walls_and_keeps_the_action() -> void:
	var warp: AbilityData = _ability("t_warp", [
		_effect(Kind.MOVE, {"push": EffectData.Push.CASTER_TO_CELL}),
	], {
		"aim": AbilityData.Aim.CELL, "affects": AbilityData.Affects.ALLIES, "attack_range": 4,
		"needs_sight": false, "is_quick": true, "cooldown": 2,
	})
	_duel(warp, Vector3i(8, 0, 8))
	for y: int in 7:
		for z: int in 9:
			battle.grid.set_cell(Vector3i(5, y, z), BattleGrid.Cell.SOLID)
	_use(warp, NEAR + Vector3i(2, 0, 0))
	assert_eq(battle.units[0].cell, NEAR + Vector3i(2, 0, 0))
	assert_true(battle.can_act)
	assert_true(battle.can_move)
	_use(warp, NEAR)
	assert_eq(battle.last_error, "ERROR_COOLDOWN")


func test_defeat_target_and_survive_objectives() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE, {"power": 900})])
	_duel(hit, NEAR + Vector3i(1, 0, 0))
	battle.add_unit(_data("t_other"), Battle.ENEMY, Vector3i(8, 0, 8), false)
	battle.units[1].is_target = true
	battle.objective_kind = BattleObjective.Kind.DEFEAT_TARGET
	_use(hit, NEAR + Vector3i(1, 0, 0))
	assert_eq(battle.result, Battle.Result.WON)

	_duel(hit, Vector3i(8, 0, 8))
	battle.objective_kind = BattleObjective.Kind.SURVIVE
	battle.objective_rounds = 2
	for i: int in 20:
		if battle.result == Battle.Result.ONGOING:
			battle.execute({"type": "wait"})
	assert_eq(battle.result, Battle.Result.WON)
	assert_almost_eq(battle.timeline.elapsed, 250.0, 0.01)


func test_battle_is_lost_when_all_girls_are_defeated() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE, {"power": 900})])
	_duel(hit, NEAR + Vector3i(1, 0, 0), {
		"speed": 300, "ability_ids": PackedStringArray(["t_hit"]),
	})
	battle.add_unit(_data("t_soldier"), Battle.PLAYER, Vector3i(0, 0, 0), false)
	_use(hit, NEAR)
	assert_true(battle.units[0].defeated)
	assert_eq(battle.grid.unit_at(NEAR), BattleGrid.NO_UNIT)
	assert_eq(battle.result, Battle.Result.LOST, "soldiers alone cannot continue")


func test_two_forms_of_one_character_cannot_deploy_together() -> void:
	var first: UnitData = _data("t_form_a", {"character_id": "t_same"})
	var second: UnitData = _data("t_form_b", {"character_id": "t_same"})
	assert_eq(Battle.team_problem([first, second]), "ERROR_SAME_CHARACTER")
	assert_eq(Battle.team_problem([first, _data("t_else")]), "")


func test_summoned_unit_joins_the_battle() -> void:
	_data("t_summoned", {"movement": MoveMap.Mode.GROUND})
	var summon: AbilityData = _ability("t_summon", [
		_effect(Kind.SUMMON, {"summon_id": "t_summoned"}),
	], {"aim": AbilityData.Aim.CELL, "attack_range": 5})
	_duel(summon, Vector3i(8, 0, 8))
	_use(summon, NEAR + Vector3i(0, 2, 1))
	assert_eq(battle.units.size(), 3)
	assert_eq(battle.units[2].cell, NEAR + Vector3i(0, 0, 1), "lands on the ground")
	assert_true(battle.timeline.has(2))


func test_soldier_attacks_the_marked_target_when_able() -> void:
	var mark: AbilityData = _ability("t_mark", [
		_effect(Kind.DAMAGE, {"power": 10}),
		_effect(Kind.STATUS, {"status_id": "marked", "turns": 3}),
	], {"attack_range": 20})
	for reachable: bool in [true, false]:
		_duel(mark, Vector3i(6, 0, 4) if reachable else Vector3i(8, 6, 8), {"max_hp": 300, "speed": 1})
		battle.add_unit(_data("t_weak", {"max_hp": 10, "speed": 1}), Battle.ENEMY, Vector3i(0, 0, 3), false)
		var soldier: UnitData = _data("t_rifle", {
			"movement": MoveMap.Mode.GROUND, "move": 0, "ability_ids": PackedStringArray(["t_shoot"]),
		})
		_ability("t_shoot", [_effect(Kind.DAMAGE)], {"attack_range": 6})
		battle.add_unit(soldier, Battle.PLAYER, Vector3i(2, 0, 4), false)
		_use(mark, battle.units[1].cell)
		while battle.active_id != 3:
			battle.execute({"type": "wait"})
		var plan: Array[Dictionary] = BattleAi.plan(battle)
		var expected := Vector3i(6, 0, 4) if reachable else Vector3i(0, 0, 3)
		assert_eq(plan[0]["target"], expected)


# --- Flight -----------------------------------------------------------------


func _wait_until(id: int) -> void:
	for i: int in 50:
		if battle.active_id == id:
			return
		battle.execute({"type": "wait"})


func test_walking_is_free_and_flying_costs_mana() -> void:
	_duel(_ability("t_hit", [_effect(Kind.DAMAGE)]), Vector3i(8, 0, 8))
	var girl: BattleUnit = battle.units[0]
	battle.execute({"type": "move", "to": NEAR + Vector3i(2, 0, 0)})
	assert_eq(girl.mana, 60)
	assert_false(girl.aloft)
	battle.undo_move()
	girl = battle.units[0]
	var events: Array[Dictionary] = battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	assert_eq(events[0]["type"], "took_off")
	assert_eq(girl.mana, 60 - 25, "taking off")
	assert_true(girl.aloft)
	battle.execute({"type": "wait"})
	assert_eq(girl.mana, 60 - 25 - 10, "4, and 2 for each of 3 levels")


func test_hovering_costs_more_higher_up() -> void:
	assert_gt(Battle.hover_cost(5), Battle.hover_cost(1))
	assert_lt(Battle.hover_cost(5), Battle.TAKE_OFF_COST, "small next to taking off")


func test_landing_means_paying_to_take_off_again() -> void:
	_duel(_ability("t_hit", [_effect(Kind.DAMAGE)]), Vector3i(8, 0, 8))
	var girl: BattleUnit = battle.units[0]
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 1, 0)})
	battle.execute({"type": "wait"})
	_wait_until(0)
	girl.mana = 40
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 2, 0)})
	assert_eq(girl.mana, 40, "still in the air, so there is no second take-off")
	battle.execute({"type": "wait"})
	_wait_until(0)
	battle.execute({"type": "move", "to": NEAR})
	assert_false(girl.aloft)
	var before: int = girl.mana
	battle.execute({"type": "wait"})
	assert_eq(girl.mana, before, "nothing to pay on the ground")
	_wait_until(0)
	girl.mana = 60
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 1, 0)})
	assert_eq(girl.mana, 35)


func test_flying_over_a_wall_costs_only_the_take_off() -> void:
	_duel(_ability("t_hit", [_effect(Kind.DAMAGE)]), Vector3i(8, 0, 8))
	for y: int in 2:
		for z: int in 9:
			battle.grid.set_cell(Vector3i(5, y, z), BattleGrid.Cell.SOLID)
	var girl: BattleUnit = battle.units[0]
	girl.mana = 24
	assert_false(battle.move_map(girl).can_stop(Vector3i(5, 2, 4)), "too little mana to fly")
	girl.mana = 25
	battle.execute({"type": "move", "to": Vector3i(5, 2, 4)})
	assert_eq(battle.last_error, "")
	assert_false(girl.aloft, "standing on the wall")
	battle.execute({"type": "wait"})
	assert_eq(girl.mana, 0)


func test_water_is_crossed_by_flying_or_over_a_bridge() -> void:
	_duel(_ability("t_hit", [_effect(Kind.DAMAGE)]), Vector3i(8, 0, 8))
	for x: int in [5, 6]:
		for z: int in 9:
			battle.grid.set_cell(Vector3i(x, 0, z), BattleGrid.Cell.WATER)
	var girl: BattleUnit = battle.units[0]
	var across := Vector3i(7, 0, 4)
	assert_true(battle.move_map(girl).needs_flight(across))
	assert_eq(battle.flight_cost(girl, across), 25)
	for x: int in [5, 6]:
		battle.grid.set_cell(Vector3i(x, 0, 4), BattleGrid.Cell.PLATFORM)
	assert_true(battle.move_map(girl).can_stop(across))
	assert_false(battle.move_map(girl).needs_flight(across))


func test_out_of_mana_she_glides_down_unhurt() -> void:
	_duel(_ability("t_costly", [_effect(Kind.SHIELD)], {
		"aim": AbilityData.Aim.SELF, "affects": AbilityData.Affects.ALLIES, "mana_cost": 30,
	}), Vector3i(8, 0, 8))
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	var events: Array[Dictionary] = _use(Content.ability("t_costly"), NEAR)
	var girl: BattleUnit = battle.units[0]
	assert_eq(_of_type(events, "glided_down").size(), 1)
	assert_eq(girl.cell, NEAR)
	assert_eq(girl.hp, 100)
	assert_false(girl.aloft)


func test_a_flying_unit_catches_herself_if_she_has_mana() -> void:
	var push: AbilityData = _ability("t_push", [_effect(Kind.MOVE, {"distance": 2})])
	for mana: int in [30, 10]:
		battle = _battle()
		for y: int in 4:
			battle.grid.set_cell(Vector3i(4, y, 4), BattleGrid.Cell.SOLID)
			battle.grid.set_cell(Vector3i(5, y, 4), BattleGrid.Cell.SOLID)
		battle.add_unit(
			_data("t_girl", {"speed": 200, "ability_ids": PackedStringArray(["t_push"])}),
			Battle.PLAYER, Vector3i(4, 4, 4), true
		)
		battle.add_unit(_data("t_enemy"), Battle.ENEMY, Vector3i(5, 4, 4), false)
		battle.begin()
		var enemy: BattleUnit = battle.units[1]
		enemy.mana = mana
		_use(push, enemy.cell)
		if mana >= Battle.TAKE_OFF_COST:
			assert_eq(enemy.cell, Vector3i(7, 4, 4))
			assert_eq(enemy.mana, 5)
			assert_eq(enemy.hp, 100)
		else:
			assert_eq(enemy.cell, Vector3i(7, 0, 4))
			assert_eq(enemy.hp, 100 - 24)


func test_slamming_a_flying_unit_down_ends_its_flight() -> void:
	var slam: AbilityData = _ability("t_slam", [
		_effect(Kind.MOVE, {"push": EffectData.Push.DOWN, "distance": 3}),
	], {"attack_range": 3})
	_duel(slam, NEAR + Vector3i(1, 2, 0))
	assert_true(battle.units[1].aloft)
	_use(slam, NEAR + Vector3i(1, 2, 0))
	assert_eq(battle.units[1].cell, NEAR + Vector3i(1, 0, 0))
	assert_false(battle.units[1].aloft)


func test_water_washes_units_ashore() -> void:
	var push: AbilityData = _ability("t_push", [_effect(Kind.MOVE, {"distance": 1})])
	_duel(push, NEAR + Vector3i(1, 0, 0), {"movement": MoveMap.Mode.GROUND})
	battle.grid.set_cell(NEAR + Vector3i(2, 0, 0), BattleGrid.Cell.WATER)
	_use(push, NEAR + Vector3i(1, 0, 0))
	var enemy: BattleUnit = battle.units[1]
	assert_eq(enemy.hp, 100 - 32)
	assert_true(battle.grid.body_has_footing(enemy.cell, Vector3i.ONE))


# --- Large enemies ----------------------------------------------------------


func test_weak_spot_needs_the_right_altitude() -> void:
	var hit: AbilityData = _ability("t_hit", [_effect(Kind.DAMAGE)], {"attack_range": 5})
	var giant: Dictionary = {
		"body": Vector3i(1, 4, 1), "weak_spot": [Vector3i(0, 3, 0)] as Array[Vector3i], "max_hp": 900,
	}
	var at := NEAR + Vector3i(2, 0, 0)
	var head := at + Vector3i(0, 3, 0)
	_duel(hit, at, giant)
	assert_eq(battle.aim_cell(hit, NEAR, battle.units[1]), at, "cannot be aimed at from below")
	assert_eq(_of_type(_use(hit, head), "damaged")[0]["amount"], 20)
	_duel(hit, at, giant)
	battle.execute({"type": "move", "to": NEAR + Vector3i(0, 3, 0)})
	assert_eq(battle.aim_cell(hit, battle.units[0].cell, battle.units[1]), head)
	assert_eq(_of_type(_use(hit, head), "damaged")[0]["amount"], 40)


func test_wound_up_attack_strikes_the_marked_cells_next_turn() -> void:
	var blast: AbilityData = _ability("t_blast", [_effect(Kind.DAMAGE)], {
		"aim": AbilityData.Aim.SELF, "shape": GridShapes.Shape.PLANE, "reach": 2, "winds_up": true,
	})
	for dodges: bool in [true, false]:
		_duel(blast, NEAR + Vector3i(1, 0, 0), {"speed": 190})
		var events: Array[Dictionary] = _use(blast, NEAR)
		assert_eq(_of_type(events, "winding_up").size(), 1)
		assert_eq(battle.units[1].hp, 100)
		battle.execute({"type": "wait"})
		assert_eq(battle.active_id, 1)
		if dodges:
			battle.execute({"type": "move", "to": NEAR + Vector3i(1, 1, 0)})
		battle = Battle.from_dict(str_to_var(var_to_str(battle.to_dict())))
		battle.execute({"type": "wait"})
		assert_eq(battle.active_id, 0)
		assert_eq(battle.units[1].hp, 100 if dodges else 80)
		assert_true(battle.can_act, "striking does not use up the turn")
		assert_true(battle.units[0].charging.is_empty())
