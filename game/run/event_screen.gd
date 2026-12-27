class_name EventScreen
extends RunScreen
## Plays a scene: portraits, words one line at a time, a choice, and what came of it.

const LETTERS_PER_SECOND: float = 60.0

var _lines: Array[EventData.Line] = []
var _shown: int = -1
var _log: PackedStringArray = []
var _stage := Control.new()
var _portrait: TextureRect
var _name := GameTheme.label("", 20, true, GameTheme.PINK)
var _words := RichTextLabel.new()
var _choices := VBoxContainer.new()
var _next: Button
var _skip: Button
var _typing: Tween
var _log_panel: PanelContainer


func build() -> void:
	heading(tr(run.event().title))
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	add_child(_stage)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("separation", 10)
	_portrait = RunWidgets.picture(null, Vector2.ZERO)
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_portrait)
	_stage.add_child(center)
	center.add_child(_choices)

	var box: VBoxContainer = RunWidgets.column(4)
	_name.custom_minimum_size.y = 28
	box.add_child(_name)
	_words.custom_minimum_size = Vector2(0, 92)
	_words.scroll_active = false
	_words.add_theme_font_size_override("normal_font_size", 21)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_words)
	var buttons: HBoxContainer = RunWidgets.row()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_child(RunWidgets.button(tr("SCENE_LOG"), show_log, Vector2(110, 54)))
	_skip = RunWidgets.button(tr("SCENE_SKIP"), skip, Vector2(110, 54))
	buttons.add_child(_skip)
	_next = RunWidgets.main_button(tr("SCENE_NEXT"), advance, Vector2(160, 54))
	buttons.add_child(_next)
	# A press on a button must not count as a press on the text as well.
	for button: Node in buttons.get_children():
		(button as Button).mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(buttons)
	var panel: PanelContainer = RunWidgets.panel(box)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_box_input)
	add_child(panel)
	_play(run.event().lines if run.chosen == -1 else run.event().choices[run.chosen].lines)


## Tapping anywhere on the text goes on.
func _on_box_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _next.visible:
		advance()


func _play(lines: Array[EventData.Line]) -> void:
	_lines = lines.filter(run.is_heard)
	_shown = -1
	RunWidgets.clear(_choices)
	_next.visible = true
	_skip.visible = true
	if _lines.is_empty():
		_finish_lines()
	else:
		_show_line(0)


func _show_line(index: int) -> void:
	_shown = index
	var line: EventData.Line = _lines[index]
	_name.text = RunText.speaker_name(line.speaker) if line.speaker != "" else ""
	_words.text = tr(line.text)
	_log.append("%s: %s" % [_name.text, _words.text] if _name.text != "" else _words.text)
	_show_portrait(line.speaker)
	_words.visible_ratio = 0.0
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_words, "visible_ratio", 1.0, _words.text.length() / LETTERS_PER_SECOND)


func _show_portrait(speaker: String) -> void:
	_portrait.texture = null
	if not EventData.is_character(speaker):
		return
	for member: RunMember in run.members:
		if member.base().character_id == speaker:
			_portrait.texture = RunWidgets.full_texture(member.base())
			return


func advance() -> void:
	if _words.visible_ratio < 1.0:
		_typing.kill()
		_words.visible_ratio = 1.0
	elif _shown + 1 < _lines.size():
		_show_line(_shown + 1)
	else:
		_finish_lines()


## Goes straight to the choice, or to the end of the scene.
func skip() -> void:
	for i: int in range(_shown + 1, _lines.size()):
		_show_line(i)
	if _typing:
		_typing.kill()
	_words.visible_ratio = 1.0
	_finish_lines()


func _finish_lines() -> void:
	_next.visible = false
	_skip.visible = false
	RunWidgets.clear(_choices)
	_portrait.modulate = Color(0.55, 0.5, 0.65)
	if run.chosen == -1:
		for i: int in run.event().choices.size():
			_choices.add_child(_choice_button(i))
		return
	for event: Dictionary in run.happened:
		var text: String = RunText.happened(event)
		if text != "":
			var line: Label = RunWidgets.wrapped(text, 19, 620, Color("ffe27a"))
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_choices.add_child(RunWidgets.panel(line))
	var go_on: Button = RunWidgets.main_button(tr("SCENE_END"), finish)
	go_on.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_choices.add_child(go_on)


func _choice_button(index: int) -> Button:
	var choice: EventData.Choice = run.event().choices[index]
	var words: VBoxContainer = RunWidgets.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = GameTheme.label(tr(choice.text), 20, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(title)
	var effects: PackedStringArray = []
	if choice.cost > 0:
		effects.append(tr("RESULT_COST").format({"amount": choice.cost}))
	for line: String in choice.results:
		effects.append(RunText.preview(line))
	var details: Label = RunWidgets.wrapped("   ".join(effects), 15, 640, Color("bfe4ff"))
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(details)
	var result: Button = RunWidgets.card(words, GameTheme.PINK, Vector2(680, 78), choose.bind(index))
	result.disabled = not run.can_choose(choice)
	if result.disabled:
		result.modulate.a = 0.6
	return result


func choose(index: int) -> void:
	if Run.needs_target(run.event().choices[index]):
		pick_member(tr("PICK_GIRL"), func(member: RunMember) -> bool: return member.is_ready(),
			func(member: RunMember) -> void: _choose(index, member))
	else:
		_choose(index, null)


func _choose(index: int, target: RunMember) -> void:
	if run.choose(index, target):
		_portrait.modulate = Color.WHITE
		RunSession.save()
		_play(run.event().choices[index].lines)


func finish() -> void:
	if run.leave():
		changed.emit()


func show_log() -> void:
	if _log_panel:
		_log_panel.queue_free()
		_log_panel = null
		return
	var words: Label = RunWidgets.wrapped("\n\n".join(_log), 18, 900)
	_log_panel = RunWidgets.panel(RunWidgets.scroll(words))
	_log_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_log_panel)
