class_name RewardScreen
extends RunScreen
## After a won battle: what was gained, and one item to choose.

var _gains: Label
var _cards: Array[Control] = []


func find_parts(id: String) -> Array[Control]:
	match id:
		"gains":
			return [_gains]
		"cards":
			return _cards
	return []



func build() -> void:
	var reward: Dictionary = run.reward
	heading(tr("UI_VICTORY"))
	var gains: PackedStringArray = [
		tr("RUN_TICKETS").format({"amount": "+%d" % reward["tickets"]}),
		tr("RUN_MONEY").format({"amount": "+%d" % reward["money"]}),
	]
	if reward["civilians"] > 0:
		gains.append(tr("REWARD_SAVED").format({"saved": reward["saved"], "all": reward["civilians"]}))
	var line: Label = GameTheme.label("     ".join(gains), 21, true, Color("ffe27a"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	_gains = line
	for unit_id: String in reward["retired"]:
		var lost: Label = GameTheme.label(_loss(unit_id), 18, false, BattleColors.FOE.lightened(0.3))
		lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lost)
	var hint: Label = GameTheme.label(tr("REWARD_CHOOSE"), 20, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	var cards: HBoxContainer = RunWidgets.row(16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cards)
	var choices: Array = reward["choices"]
	for i: int in choices.size():
		var card: Button = RunWidgets.item_card(
			Content.item(choices[i] as String), 1, take.bind(i), Vector2(272, 220))
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cards.add_child(card)
		_cards.append(card)
	var nothing: Button = RunWidgets.button(tr("REWARD_NOTHING"), take.bind(-1))
	nothing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(nothing)


## Losing one form is a worry. Losing the last one is frightening (Concept 3).
func _loss(unit_id: String) -> String:
	var character: String = Content.unit(unit_id).character_id
	var key: String = "REWARD_RETIRED" if run.has_character(character) else "REWARD_LAST_FORM"
	return tr(key).format({"name": RunText.unit_name(unit_id)})


func take(choice: int) -> void:
	if run.take_reward(choice):
		changed.emit()
