class_name LeadScreen
extends RunScreen
## Choosing who leads the run.


func build() -> void:
	heading(tr("LEAD_TITLE"), tr("LEAD_HINT"))
	var cards: HBoxContainer = RunWidgets.row(16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cards)
	var leads: Array[ProtagonistData] = Content.protagonists()
	leads.sort_custom(func(a: ProtagonistData, b: ProtagonistData) -> bool: return a.order < b.order)
	for lead: ProtagonistData in leads:
		cards.add_child(_card(lead))
	var back: Button = RunWidgets.button(tr("UI_BACK"), leave_requested.emit)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(back)


func _card(lead: ProtagonistData) -> Button:
	var unit: UnitData = Content.unit(lead.unit_id)
	var words: VBoxContainer = RunWidgets.column(5)
	var picture: TextureRect = RunWidgets.full_picture(unit, Vector2(0, 190))
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_child(picture)
	if lead.is_recommended:
		words.add_child(_middle(GameTheme.label(tr("LEAD_RECOMMENDED"), 15, true, Color("ffe27a"))))
	words.add_child(_middle(GameTheme.label(tr(unit.name_key), 25, true)))
	words.add_child(_middle(GameTheme.label(tr(lead.school_name_key), 15, true, GameTheme.PINK)))
	words.add_child(RunWidgets.wrapped(tr(lead.about_key), 15, 340))
	words.add_child(RunWidgets.wrapped(tr(lead.route_key), 15, 340, Color("bfe4ff")))
	var result: Button = RunWidgets.card(
		words, PlaceholderArt.accent(unit), Vector2(380, 0), _choose.bind(lead))
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return result


func _middle(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _choose(lead: ProtagonistData) -> void:
	RunSession.begin(lead, randi())
	changed.emit()
