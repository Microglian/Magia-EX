class_name CampScreen
extends RunScreen
## One thing can be done at a camp: rest, train or talk.

var _cards := HBoxContainer.new()


func find_parts(id: String) -> Array[Control]:
	var cards: Array[Control] = []
	if id == "cards":
		cards.assign(_cards.get_children())
	return cards



func build() -> void:
	var rules: RunRules = Content.run_rules()
	heading(tr("CAMP_TITLE"), tr("CAMP_HINT"))
	var cards: HBoxContainer = _cards
	cards.add_theme_constant_override("separation", 18)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cards)
	cards.add_child(_card("REST", {"amount": rules.camp_rest_percent}, Color("c6f0b8"), rest))
	cards.add_child(_card("TRAIN", {"amount": rules.camp_training}, Color("ffc2a8"), train))
	var talk_card: Button = _card("TALK", {}, Color("d9ccff"), talk)
	talk_card.disabled = not run.can_talk()
	cards.add_child(talk_card)
	var faces: HBoxContainer = RunWidgets.row(10)
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	for member: RunMember in run.members:
		var stack: VBoxContainer = RunWidgets.column(2)
		var face: TextureRect = RunWidgets.face(member.data(), 72)
		face.modulate = Color(0.4, 0.4, 0.5) if member.retired else Color.WHITE
		stack.add_child(face)
		stack.add_child(RunWidgets.bar(member.hp, member.max_hp(), BattleColors.ALLY, 72))
		faces.add_child(stack)
	add_child(faces)


func _card(key: String, values: Dictionary, color: Color, action: Callable) -> Button:
	var words: VBoxContainer = RunWidgets.column(10)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = GameTheme.label(tr("CAMP_%s" % key), 28, true, color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(title)
	var details: Label = RunWidgets.wrapped(tr("CAMP_%s_HINT" % key).format(values), 17, 260)
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(details)
	var result: Button = RunWidgets.card(words, color, Vector2(300, 220), action)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return result


func rest() -> void:
	if run.rest():
		changed.emit()


func train() -> void:
	pick_member(tr("PICK_GIRL"), func(member: RunMember) -> bool: return member.is_ready(),
		func(member: RunMember) -> void:
			if run.train(member):
				changed.emit())


func talk() -> void:
	if run.talk():
		changed.emit()
