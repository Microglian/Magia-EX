class_name TeamScreen
extends RunScreen
## The girls and their equipment, the soldiers, and the bag.

var member: RunMember
## The item chosen in the bag, or "".
var held: String = ""

var _list := VBoxContainer.new()
var _details := VBoxContainer.new()
var _bag := GridContainer.new()
var _hint := GameTheme.label("", 16, true, Color("ffe27a"))


func find_parts(id: String) -> Array[Control]:
	match id:
		"bag":
			return [_bag]
		"details":
			return [_details.get_parent() as Control]
	return []



func build() -> void:
	member = run.members[0]
	var parts: HBoxContainer = RunWidgets.row(12)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(parts)
	_list.add_theme_constant_override("separation", 8)
	var list: ScrollContainer = RunWidgets.scroll(_list)
	list.custom_minimum_size.x = 240
	parts.add_child(RunWidgets.panel(list))
	_details.add_theme_constant_override("separation", 8)
	var details: ScrollContainer = RunWidgets.scroll(_details)
	details.custom_minimum_size.x = 380
	parts.add_child(RunWidgets.panel(details))
	var bag: VBoxContainer = RunWidgets.column(8)
	bag.add_child(GameTheme.label(tr("TEAM_BAG"), 20, true))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag.add_child(_hint)
	_bag.columns = 2
	_bag.add_theme_constant_override("h_separation", 8)
	_bag.add_theme_constant_override("v_separation", 8)
	bag.add_child(RunWidgets.scroll(_bag))
	var bag_panel: PanelContainer = RunWidgets.panel(bag)
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.add_child(bag_panel)
	refresh()


func refresh() -> void:
	if held != "" and not run.items.has(held):
		held = ""
	RunWidgets.clear(_list)
	for each: RunMember in run.members + run.soldiers:
		var card: Button = RunWidgets.member_card(each, select.bind(each), 226)
		card.toggle_mode = true
		card.set_pressed_no_signal(each == member)
		_list.add_child(card)
	_show_details()
	_show_bag()


func select(new_member: RunMember) -> void:
	member = new_member
	refresh()


func _show_details() -> void:
	RunWidgets.clear(_details)
	var data: UnitData = member.data()
	var top: HBoxContainer = RunWidgets.row(8)
	top.add_child(RunWidgets.full_picture(data, Vector2(130, 190)))
	var words: VBoxContainer = RunWidgets.column(2)
	words.add_child(GameTheme.label(tr(data.name_key), 21, true))
	words.add_child(GameTheme.label(tr("ELEMENT_%s" % UnitData.Element.find_key(data.element)), 14, false, GameTheme.SOFT))
	for stat: String in ["max_hp", "attack", "magic", "defence", "resistance", "speed", "move", "max_mana", "take_off_cost"]:
		var line: Label = GameTheme.label(
			"%s  %d" % [tr("STAT_%s" % stat.to_upper()), data.get(stat)], 15)
		var base: int = member.base().get(stat)
		if data.get(stat) != base:
			var is_better: bool = (data.get(stat) > base) != (stat == "take_off_cost")
			line.add_theme_color_override("font_color", Color("a8f0a0") if is_better else Color("ff9d9d"))
		words.add_child(line)
	top.add_child(words)
	_details.add_child(top)
	if not member.is_soldier():
		if member.constellation > 0:
			_details.add_child(RunWidgets.wrapped(tr("TEAM_CONSTELLATION").format({
				"count": member.constellation,
				"amount": member.constellation * Content.run_rules().constellation_percent,
			}), 15, 356, Color("ffe27a")))
		_details.add_child(GameTheme.label(tr("TEAM_GEAR"), 17, true))
		for slot: int in RunMember.GEAR_SLOTS:
			_details.add_child(_slot(slot))
	_details.add_child(GameTheme.label(tr("TEAM_ABILITIES"), 17, true))
	for id: String in data.passive_ids:
		if id in member.base().passive_ids:
			_add_text(tr(Content.passive(id).name_key), RunText.passive(Content.passive(id)))
	for id: String in data.ability_ids:
		var ability: AbilityData = Content.ability(id)
		_add_text("%s  (%s)" % [tr(ability.name_key), _cost(ability)], AbilityText.describe(ability))


func _cost(ability: AbilityData) -> String:
	if ability.is_ex:
		return tr("UI_EX")
	return "%s %d" % [tr("UI_MANA"), ability.mana_cost] if ability.mana_cost > 0 else tr("UI_FREE")


func _add_text(title: String, text: String) -> void:
	_details.add_child(RunWidgets.wrapped(title, 15, 356, GameTheme.PINK))
	_details.add_child(RunWidgets.wrapped(text, 13, 356, GameTheme.SOFT))


func _slot(slot: int) -> Button:
	var id: String = member.gear[slot]
	if id == "":
		var empty: Button = RunWidgets.card(
			GameTheme.label(tr("TEAM_EMPTY_SLOT"), 15, false, GameTheme.SOFT), Color("6a5fa0"),
			Vector2(360, 46), put_in.bind(slot))
		empty.disabled = not run.is_calm()
		return empty
	var item: ItemData = Content.item(id)
	var result: Button = RunWidgets.item_card(item, 1, put_in.bind(slot), Vector2(360, 92))
	result.disabled = not run.is_calm()
	return result


## Puts the held item into the slot, or takes off what is there.
func put_in(slot: int) -> void:
	if held != "" and not Content.item(held).is_equipment:
		held = ""
	if held == "" and member.gear[slot] == "":
		_hint.text = tr("TEAM_HINT")
		return
	if run.equip(member, slot, held):
		held = ""
		changed.emit()
		refresh()


func _show_bag() -> void:
	RunWidgets.clear(_bag)
	_hint.text = tr("TEAM_HINT")
	if held != "":
		_hint.text = tr("TEAM_HINT_SLOT").format({"item": tr(Content.item(held).name_key)})
	if not run.is_calm():
		_hint.text = tr("TEAM_HINT_LATER")
	if run.items.is_empty():
		_bag.add_child(GameTheme.label(tr("TEAM_BAG_EMPTY"), 15, false, GameTheme.SOFT))
	var ids: Array[String] = run.items.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var first: ItemData = Content.item(a)
		var second: ItemData = Content.item(b)
		if first.is_equipment != second.is_equipment:
			return first.is_equipment
		return first.rarity > second.rarity if first.rarity != second.rarity else a < b)
	for id: String in ids:
		var card: Button = RunWidgets.item_card(Content.item(id), run.items[id], press_item.bind(id), Vector2(248, 110))
		card.toggle_mode = true
		card.set_pressed_no_signal(id == held)
		card.disabled = not run.is_calm()
		_bag.add_child(card)


## Equipment goes into the first empty slot, or waits for a slot to be chosen. Other
## items are used.
func press_item(id: String) -> void:
	var item: ItemData = Content.item(id)
	if item.is_equipment:
		if held == id:
			held = ""
		elif not member.is_soldier() and "" in member.gear:
			run.equip(member, member.gear.find(""), id)
			changed.emit()
		else:
			held = id
		refresh()
	elif item.needs_target():
		pick_member(tr("TEAM_USE_ON").format({"item": tr(item.name_key)}),
			func(each: RunMember) -> bool: return run.can_use(id, each),
			func(each: RunMember) -> void: _use(id, each))
	else:
		_use(id, null)


func _use(id: String, target: RunMember) -> void:
	var lines: PackedStringArray = []
	for event: Dictionary in run.use_item(id, target):
		lines.append(RunText.happened(event))
	changed.emit()
	refresh()
	if not lines.is_empty():
		_hint.text = "\n".join(lines)
