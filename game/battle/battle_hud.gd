class_name BattleHud
extends Control
## Everything drawn over the battle: turn order, the active girl, abilities, altitude.
## It only shows things and reports presses. BattleScene decides what they do.

signal move_pressed
signal fly_pressed
signal ability_pressed(id: String)
signal confirm_pressed
signal cancel_pressed
signal undo_pressed
signal end_turn_pressed
signal rotate_pressed(steps: int)
signal tilt_pressed
signal speed_pressed
signal turn_shape_pressed
signal altitude_pressed(steps: int)
signal altitude_chosen(altitude: int)
signal direction_pressed(direction: Vector3i)
signal unit_pressed(id: int)
signal leave_pressed

const TURNS_SHOWN: int = 7
## Large enough for a finger on a phone.
const TOUCH := Vector2(64.0, 60.0)

var _timeline := VBoxContainer.new()
var _name := GameTheme.label("", 24, true)
var _statuses := GameTheme.label("", 14, false, Color("d8ccff"))
var _bars: Dictionary[String, ProgressBar] = {}
var _abilities := HBoxContainer.new()
var _move := Button.new()
var _undo := Button.new()
var _end := Button.new()
var _confirm := Button.new()
var _cancel := Button.new()
var _turn_shape := Button.new()
var _speed := Button.new()
var _view_buttons := HBoxContainer.new()
var _actions := HBoxContainer.new()
var _panel := PanelContainer.new()
var _hint := GameTheme.label("", 17)
var _hint_box := PanelContainer.new()
var _banner := GameTheme.label("", 40, true)
var _objective := GameTheme.label("", 17, true)
var _slider := VSlider.new()
var _up := Button.new()
var _down := Button.new()
var _altitude_box := PanelContainer.new()
var _fly := Button.new()
var _altitude := GameTheme.label("", 22, true)
var _pad := GridContainer.new()
var _pad_buttons: Dictionary[Vector2i, Button] = {}
var _info := PanelContainer.new()
var _info_text := RichTextLabel.new()
var _cut_in := Control.new()
var _result := PanelContainer.new()
var _result_text := GameTheme.label("", 52, true, GameTheme.PINK)


func _ready() -> void:
	theme = GameTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameTheme.apply_safe_area(self)
	_build_timeline()
	_build_top()
	_build_altitude()
	_build_bottom()
	_build_info()
	_build_banner()
	_build_result()


# --- Showing the state ------------------------------------------------------


func show_timeline(battle: Battle) -> void:
	for child: Node in _timeline.get_children():
		child.queue_free()
	var turns: Array[Dictionary] = []
	if battle.active_id != -1:
		turns.append({"id": battle.active_id, "av": 0.0})
	turns.append_array(battle.timeline.preview(TURNS_SHOWN - turns.size()))
	for i: int in turns.size():
		var id: int = turns[i]["id"]
		var av: float = turns[i]["av"]
		_timeline.add_child(_timeline_entry(battle.units[id], av, i == 0 and battle.active_id != -1))


func show_objective(battle: Battle) -> void:
	var words: String = tr("OBJECTIVE_%s" % BattleObjective.Kind.find_key(battle.objective_kind))
	var target: String = ""
	for unit: BattleUnit in battle.units:
		if unit.is_target:
			target = tr(unit.data.name_key)
	_objective.text = "%s\n%s" % [
		words.format({"rounds": battle.objective_rounds, "target": target}),
		tr("UI_ROUND").format({"round": battle.timeline.round_number()}),
	]


## Shows the girl whose turn it is, and which of her buttons work.
func show_unit(battle: Battle, unit: BattleUnit, chosen: String) -> void:
	_panel.visible = true
	_abilities.visible = true
	_actions.visible = true
	_name.text = tr(unit.data.name_key)
	_set_bar("hp", unit.hp, unit.data.max_hp, unit.shield)
	_set_bar("mana", unit.mana, unit.data.max_mana)
	_set_bar("ex", unit.ex, BattleUnit.FULL_EX)
	_statuses.text = _status_line(unit)
	_move.disabled = not battle.can_move
	_move.set_pressed_no_signal(chosen == "")
	_undo.disabled = not battle.can_undo()
	for child: Node in _abilities.get_children():
		child.queue_free()
	for id: String in unit.data.ability_ids:
		_abilities.add_child(_ability_button(battle, unit, Content.ability(id), id == chosen))


## A part of the display that the tutorial can point at.
func part(id: String) -> Control:
	match id:
		"timeline":
			return _timeline
		"move":
			return _move
		"undo":
			return _undo
		"end_turn":
			return _end
		"confirm":
			return _confirm
		"fly":
			return _fly
		"up":
			return _up
		"down":
			return _down
		"view":
			return _view_buttons
		"mana", "ex":
			return _bars[id]
	return null


## The button of an ability of the girl whose turn it is.
func ability_button(id: String) -> Control:
	return _find_marked(_abilities, id)


## A unit's first card in the turn order.
func turn_card(id: int) -> Control:
	return _find_marked(_timeline, id)


func _find_marked(parent: Control, id: Variant) -> Control:
	for child: Node in parent.get_children():
		if not child.is_queued_for_deletion() and child.get_meta("shows") == id:
			return child as Control
	return null


func hide_unit() -> void:
	_panel.visible = false
	_abilities.visible = false
	_actions.visible = false
	show_confirm(false, false)
	show_directions(false)
	show_flight(false, false, false)
	show_hint("")


func show_confirm(can_confirm: bool, can_cancel: bool, can_turn: bool = false) -> void:
	_confirm.visible = can_confirm
	_cancel.visible = can_cancel
	_turn_shape.visible = can_turn


func show_directions(is_visible_now: bool, chosen: Vector2i = Vector2i.ZERO) -> void:
	_pad.visible = is_visible_now
	for key: Vector2i in _pad_buttons:
		_pad_buttons[key].set_pressed_no_signal(key == chosen)


func show_hint(text: String) -> void:
	_hint_box.visible = text != ""
	_hint.text = text


## `cost` is the mana that the choice on the screen would take.
func show_mana_cost(unit: BattleUnit, cost: int) -> void:
	var number: Label = _bars["mana"].get_node("Number")
	number.text = "%d / %d" % [unit.mana, unit.data.max_mana] + (" −%d" % cost if cost > 0 else "")


## The altitude slider, or the button to start flying in its place.
func show_flight(
	has_altitude: bool, can_take_off: bool, is_offered: bool, take_off_cost: int = 0
) -> void:
	_fly.text = tr("UI_FLY").format({"cost": take_off_cost})
	_altitude_box.visible = has_altitude
	_fly.visible = is_offered and not has_altitude
	_fly.disabled = not can_take_off


func show_altitude(altitude: int, height: int) -> void:
	_slider.max_value = height - 1
	_slider.tick_count = height
	_slider.set_value_no_signal(altitude)
	_altitude.text = "▲%d" % altitude


func show_speed(speed: int) -> void:
	_speed.text = "×%d" % speed


func show_info(text: String) -> void:
	_info.visible = text != ""
	_info_text.text = text


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	_banner.scale = Vector2(1.25, 1.25)
	_banner.pivot_offset = _banner.size / 2.0
	var tween: Tween = _banner.create_tween()
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.12)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.35).set_delay(0.75)


## The band that crosses the screen before an EX technique.
func show_cut_in(unit: UnitData, ability: AbilityData, duration: float) -> void:
	for child: Node in _cut_in.get_children():
		child.queue_free()
	var middle: float = size.y * 0.42
	var art: BattleArt = CharacterArt.battle(unit, false)
	var color: Color = PlaceholderArt.accent(unit)
	var band := Polygon2D.new()
	band.color = color.darkened(0.25)
	band.polygon = PackedVector2Array([
		Vector2(0, middle - 110), Vector2(size.x, middle - 170),
		Vector2(size.x, middle + 110), Vector2(0, middle + 170),
	])
	var edge := Polygon2D.new()
	edge.color = Color("fff6d8")
	edge.polygon = PackedVector2Array([
		Vector2(0, middle - 122), Vector2(size.x, middle - 182),
		Vector2(size.x, middle + 122), Vector2(0, middle + 182),
	])
	var frame := Control.new()
	frame.clip_contents = true
	frame.position = Vector2(0.0, middle - 170.0)
	frame.size = Vector2(size.x, 340.0)
	var girl := TextureRect.new()
	girl.texture = art.texture
	girl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	girl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	girl.flip_h = true
	girl.size = Vector2(800.0, 900.0)
	girl.position = Vector2(size.x * 0.02, -60.0)
	frame.add_child(girl)
	var kanji: Label = GameTheme.label(tr(ability.name_key + "_KANJI"), 54, true)
	var reading: Label = GameTheme.label(tr(ability.name_key), 26, true, Color("fff1c9"))
	for label: Label in [kanji, reading]:
		label.add_theme_color_override("font_outline_color", Color("2b1a45"))
		label.add_theme_constant_override("outline_size", 14)
	kanji.position = Vector2(size.x * 0.44, middle - 62.0)
	reading.position = Vector2(size.x * 0.45, middle + 22.0)
	for node: CanvasItem in [edge, band, frame, kanji, reading]:
		_cut_in.add_child(node)
	_cut_in.visible = true
	_cut_in.modulate.a = 0.0
	_cut_in.position.x = -size.x * 0.3
	var tween: Tween = _cut_in.create_tween()
	tween.tween_property(_cut_in, "modulate:a", 1.0, duration * 0.12)
	tween.parallel().tween_property(_cut_in, "position:x", 0.0, duration * 0.15)
	tween.tween_interval(duration * 0.65)
	tween.tween_property(_cut_in, "modulate:a", 0.0, duration * 0.15)
	tween.tween_callback(_cut_in.hide)


func show_result(is_won: bool) -> void:
	_result_text.text = tr("UI_VICTORY" if is_won else "UI_LOSS")
	_result.visible = true


# --- Building ---------------------------------------------------------------


func _button(text: String, action: Callable, smallest: Vector2 = TOUCH) -> Button:
	return _set_up(Button.new(), text, action, smallest)


func _set_up(button: Button, text: String, action: Callable, smallest: Vector2 = TOUCH) -> Button:
	button.text = text
	button.custom_minimum_size = smallest
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


## Puts a control in a corner. Each side is 0 or 1, and the control grows inwards.
func _pin(control: Control, side: Vector2, margin: Vector2) -> void:
	add_child(control)
	control.anchor_left = side.x
	control.anchor_right = side.x
	control.anchor_top = side.y
	control.anchor_bottom = side.y
	control.grow_horizontal = _growth(side.x)
	control.grow_vertical = _growth(side.y)
	control.offset_left = margin.x
	control.offset_right = margin.x
	control.offset_top = margin.y
	control.offset_bottom = margin.y


static func _growth(side: float) -> Control.GrowDirection:
	if side == 0.5:
		return Control.GROW_DIRECTION_BOTH
	return Control.GROW_DIRECTION_END if side < 0.5 else Control.GROW_DIRECTION_BEGIN


func _build_timeline() -> void:
	_timeline.add_theme_constant_override("separation", 4)
	_pin(_timeline, Vector2(0, 0), Vector2(12, 12))


func _timeline_entry(unit: BattleUnit, av: float, is_active: bool) -> Button:
	var button: Button = _button("", unit_pressed.emit.bind(unit.id), Vector2(150 if is_active else 128, 50))
	var color: Color = BattleColors.side(unit.side)
	var fill: Color = Color(GameTheme.NAVY, 0.88) if not is_active else color.darkened(0.45)
	for state: String in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = GameTheme.box(fill, 10, color, 4 if is_active else 2)
		button.add_theme_stylebox_override(state, style)
	var face := TextureRect.new()
	face.texture = CharacterArt.icon(unit.data)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.position = Vector2(5, 4)
	face.size = Vector2(44, 42)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	var mark: String = "●" if unit.side == Battle.PLAYER else "▼"
	var words: Label = GameTheme.label(tr("UI_NOW") if is_active else "%d" % roundi(av), 19, true)
	words.position = Vector2(76, 10)
	button.add_child(words)
	var sign_label: Label = GameTheme.label(mark, 14, true, color)
	sign_label.position = Vector2(54, 14)
	button.add_child(sign_label)
	button.tooltip_text = tr(unit.data.name_key)
	button.set_meta("shows", unit.id)
	return button


func _build_top() -> void:
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_objective)
	_pin(box, Vector2(0.5, 0), Vector2(0, 10))
	var row: HBoxContainer = _view_buttons
	row.add_child(_icon_button("left", rotate_pressed.emit.bind(-1)))
	row.add_child(_icon_button("right", rotate_pressed.emit.bind(1)))
	row.add_child(_icon_button("tilt", tilt_pressed.emit))
	row.add_child(_set_up(_speed, "×1", speed_pressed.emit))
	row.add_child(_icon_button("leave", leave_pressed.emit))
	_pin(row, Vector2(1, 0), Vector2(-12, 10))


func _icon_button(icon: String, action: Callable) -> Button:
	var button: Button = _button("", action)
	button.icon = HudIcons.get_icon(icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.tooltip_text = tr("TIP_%s" % icon.to_upper())
	return button


func _build_altitude() -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_altitude_box.add_child(column)
	column.add_child(_set_up(_up, "▲", altitude_pressed.emit.bind(1), Vector2(64, 56)))
	_slider.custom_minimum_size = Vector2(64, 130)
	_slider.min_value = 0
	_slider.step = 1
	_slider.ticks_on_borders = true
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_slider.value_changed.connect(func(value: float) -> void: altitude_chosen.emit(int(value)))
	column.add_child(_slider)
	column.add_child(_set_up(_down, "▼", altitude_pressed.emit.bind(-1), Vector2(64, 56)))
	_altitude.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_altitude)
	_pin(_altitude_box, Vector2(1, 0.5), Vector2(-12, -40))
	_pin(_set_up(_fly, "", fly_pressed.emit, Vector2(104, 84)), Vector2(1, 0.5), Vector2(-12, -10))
	for state: String in ["normal", "hover"]:
		_fly.add_theme_stylebox_override(state, GameTheme.box(Color("ddd0ff"), 14, BattleColors.FLIGHT, 4))


func _build_bottom() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_panel.add_child(column)
	column.add_child(_name)
	for bar: Array in [["hp", BattleColors.ALLY], ["mana", BattleColors.MANA], ["ex", BattleColors.EX]]:
		var id: String = bar[0]
		column.add_child(_build_bar(id, bar[1]))
	column.add_child(_statuses)
	_pin(_panel, Vector2(0, 1), Vector2(12, -12))

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(right, Vector2(1, 1), Vector2(-12, -12))
	var upper := HBoxContainer.new()
	upper.alignment = BoxContainer.ALIGNMENT_END
	upper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upper.add_theme_constant_override("separation", 10)
	right.add_child(upper)
	_hint_box.size_flags_vertical = Control.SIZE_SHRINK_END
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.add_child(_hint)
	_hint.custom_minimum_size.x = 400
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upper.add_child(_hint_box)
	_build_pad()
	upper.add_child(_pad)
	var buttons := VBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	upper.add_child(buttons)
	buttons.add_child(_set_up(_turn_shape, tr("UI_TURN_SHAPE"), turn_shape_pressed.emit, Vector2(130, 54)))
	buttons.add_child(_set_up(_cancel, tr("UI_CANCEL"), cancel_pressed.emit, Vector2(130, 54)))
	buttons.add_child(_set_up(_confirm, tr("UI_CONFIRM"), confirm_pressed.emit, Vector2(130, 66)))
	for state: String in ["normal", "hover"]:
		_confirm.add_theme_stylebox_override(state, GameTheme.box(Color("ffe27a"), 14, Color("c78a1c"), 4))

	var lower := HBoxContainer.new()
	lower.alignment = BoxContainer.ALIGNMENT_END
	lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(lower)
	lower.add_child(_abilities)
	lower.add_child(_actions)
	_move.toggle_mode = true
	_actions.add_child(_set_up(_move, tr("UI_MOVE"), move_pressed.emit, Vector2(76, 76)))
	_actions.add_child(_set_up(_undo, tr("UI_UNDO"), undo_pressed.emit, Vector2(76, 76)))
	_actions.add_child(_set_up(_end, tr("UI_END_TURN"), end_turn_pressed.emit, Vector2(76, 76)))
	for button: Button in [_move, _undo, _end]:
		button.add_theme_font_size_override("font_size", 16)


func _build_bar(id: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	var title: Label = GameTheme.label(tr("UI_%s" % id.to_upper()), 14, true)
	title.custom_minimum_size.x = 42
	row.add_child(title)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(150, 20)
	bar.show_percentage = false
	var fill: StyleBoxFlat = GameTheme.box(color, 6, color, 0)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", GameTheme.box(Color("0f0b22"), 6, Color("0f0b22"), 0))
	var number: Label = GameTheme.label("", 14, true)
	number.name = "Number"
	number.set_anchors_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_color_override("font_outline_color", Color("1d1838"))
	number.add_theme_constant_override("outline_size", 6)
	bar.add_child(number)
	row.add_child(bar)
	_bars[id] = bar
	return row


func _set_bar(id: String, value: int, most: int, extra: int = 0) -> void:
	var bar: ProgressBar = _bars[id]
	bar.max_value = most
	bar.value = value
	var number: Label = bar.get_node("Number")
	number.text = "%d / %d" % [value, most] + (" +%d" % extra if extra > 0 else "")


func _ability_button(battle: Battle, unit: BattleUnit, ability: AbilityData, is_chosen: bool) -> Button:
	var button: Button = _button("", ability_pressed.emit.bind(ability.id), Vector2(118, 76))
	button.toggle_mode = true
	button.set_meta("shows", ability.id)
	button.set_pressed_no_signal(is_chosen)
	var problem: String = battle.ability_problem(unit, ability)
	button.disabled = problem != "" or not battle.can_act
	var words := Label.new()
	words.text = tr(ability.name_key)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_override("font", GameTheme.BOLD_FONT)
	words.add_theme_font_size_override("font_size", 14 if words.text.length() < 22 else 11)
	words.add_theme_constant_override("line_spacing", -4)
	words.add_theme_color_override("font_color", Color.WHITE if is_chosen else GameTheme.INK)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = Vector2(4, 5)
	words.size = Vector2(110, 46)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(words)
	var cost: String = tr("UI_FREE")
	if problem == "ERROR_COOLDOWN":
		cost = tr("UI_WAIT").format({"turns": unit.cooldowns[ability.id]})
	elif problem != "":
		cost = tr(problem)
	elif ability.is_ex:
		cost = tr("UI_EX")
	elif ability.mana_cost > 0:
		cost = "%s %d" % [tr("UI_MANA"), ability.mana_cost]
	var cost_label: Label = GameTheme.label(cost, 13, true, Color.WHITE if is_chosen else Color("5a4bb0"))
	if button.disabled:
		cost_label.add_theme_color_override("font_color", Color("3f3958"))
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.position = Vector2(4, 52)
	cost_label.size = Vector2(110, 20)
	button.add_child(cost_label)
	return button


func _status_line(unit: BattleUnit) -> String:
	var parts: PackedStringArray = []
	for status: BattleUnit.Status in unit.statuses:
		parts.append("%s %d" % [tr(status.data.name_key), status.turns])
	return "  ".join(parts)


## Six directions. The four diagonal arrows match how grid directions look on screen.
func _build_pad() -> void:
	_pad.columns = 3
	_pad.size_flags_vertical = Control.SIZE_SHRINK_END
	var layout: Array[Array] = [
		["↖", Vector2i(-1, 0)], ["▲", Vector2i(0, 2)], ["↗", Vector2i(0, -1)],
		["↙", Vector2i(0, 1)], ["▼", Vector2i(0, -2)], ["↘", Vector2i(1, 0)],
	]
	for entry: Array in layout:
		var key: Vector2i = entry[1]
		var direction := Vector3i(key.x, 0, key.y)
		if absi(key.y) == 2:
			direction = Vector3i(0, signi(key.y), 0)
		var button: Button = _button(entry[0] as String, direction_pressed.emit.bind(direction))
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 28)
		_pad_buttons[key] = button
		_pad.add_child(button)


func _build_info() -> void:
	_info_text.bbcode_enabled = true
	_info_text.fit_content = true
	_info_text.custom_minimum_size = Vector2(330, 0)
	_info_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_text.add_theme_font_size_override("normal_font_size", 16)
	_info_text.add_theme_font_override("bold_font", GameTheme.BOLD_FONT)
	_info_text.add_theme_font_size_override("bold_font_size", 19)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(_info_text)
	_pin(_info, Vector2(1, 0), Vector2(-108, 82))
	_info.visible = false


func _build_banner() -> void:
	_banner.add_theme_color_override("font_outline_color", Color("2b1a45"))
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(_banner, Vector2(0.5, 0), Vector2(0, 88))
	_cut_in.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_in.visible = false
	add_child(_cut_in)


func _build_result() -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.custom_minimum_size = Vector2(460, 220)
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_text)
	var button: Button = _button(tr("UI_BACK"), leave_pressed.emit, Vector2(220, 70))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	_result.add_child(column)
	_pin(_result, Vector2(0.5, 0.5), Vector2.ZERO)
	_result.visible = false
