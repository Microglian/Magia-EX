class_name MemberPicker
extends CanvasLayer
## Asks the player to choose one girl.

var _list: GridContainer = GridContainer.new()


func open(title: String, members: Array[RunMember], action: Callable) -> void:
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.08, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.theme = GameTheme.get_theme()
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var column: VBoxContainer = RunWidgets.column(14)
	center.add_child(RunWidgets.panel(column))
	var words: Label = GameTheme.label(title, 24, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	_list.columns = 3
	_list.add_theme_constant_override("h_separation", 10)
	_list.add_theme_constant_override("v_separation", 10)
	var scroll: ScrollContainer = RunWidgets.scroll(_list)
	@warning_ignore("integer_division")
	scroll.custom_minimum_size = Vector2(840, mini(400, ((members.size() + 2) / 3) * 100))
	column.add_child(scroll)
	for member: RunMember in members:
		_list.add_child(RunWidgets.member_card(member, func() -> void:
			queue_free()
			action.call(member)))
	var cancel: Button = RunWidgets.button(tr("UI_CANCEL"), queue_free)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(cancel)
