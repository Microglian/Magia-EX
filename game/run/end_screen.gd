class_name EndScreen
extends RunScreen
## The end of a run, won or lost.


func build() -> void:
	var is_won: bool = run.phase == Run.Phase.WON
	spacer()
	if run is TutorialRun:
		heading(tr("TUTORIAL_WON"), tr("TUTORIAL_WON_HINT"))
	else:
		heading(tr("END_WON" if is_won else "END_LOST"), tr("END_WON_HINT" if is_won else "END_LOST_HINT"))
	var pictures: HBoxContainer = RunWidgets.row(4)
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	for member: RunMember in run.members.slice(0, 8):
		var picture: TextureRect = RunWidgets.full_picture(member.data(), Vector2(130, 250))
		if member.retired:
			picture.modulate = Color(0.45, 0.42, 0.55)
		pictures.add_child(picture)
	add_child(pictures)
	var numbers := GridContainer.new()
	numbers.columns = 4
	numbers.add_theme_constant_override("h_separation", 40)
	numbers.add_theme_constant_override("v_separation", 6)
	for what: String in ["battles", "enemies", "saved", "pulls"]:
		var words: Label = GameTheme.label(tr("END_%s" % what.to_upper()).format({
			"amount": run.record.get(what, 0),
		}), 19, true)
		numbers.add_child(words)
	var panel: PanelContainer = RunWidgets.panel(numbers)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(panel)
	spacer()
	var button: Button = RunWidgets.main_button(tr("END_LEAVE"), _leave)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(button)


func _leave() -> void:
	RunSession.finish()
	leave_requested.emit()
