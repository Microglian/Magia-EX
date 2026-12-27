class_name GachaScreen
extends RunScreen
## Spending tickets. The light in the magic circle hints at the best result before the
## cards turn over one by one. A tap skips to the end.

const MOST_AT_ONCE: int = 10

var is_showing: bool = false

var _stage := Control.new()
var _circle := Control.new()
var _light: Color = Color("cfc6ff")
var _turn: float = 0.0
var _size: float = 1.0
var _cards := HFlowContainer.new()
var _buttons := HBoxContainer.new()
var _one: Button
var _ten: Button
var _guarantee := GameTheme.label("", 16, true, Color("ffe27a"))
var _rates_label: Label
var _girl_card: Control
var _show: Tween
var _results: Array[Dictionary] = []


func find_parts(id: String) -> Array[Control]:
	match id:
		"guarantee":
			return [_guarantee]
		"rates":
			return [_rates_label]
		"girl":
			return [_girl_card]
		"pull":
			return [_ten if not _ten.disabled else _one]
	return []



func build() -> void:
	heading(tr("GACHA_TITLE"))
	_guarantee.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_guarantee)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.gui_input.connect(_on_stage_input)
	add_child(_stage)
	_circle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_circle.draw.connect(_draw_circle)
	_stage.add_child(_circle)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards.alignment = FlowContainer.ALIGNMENT_CENTER
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.add_theme_constant_override("h_separation", 12)
	_cards.add_theme_constant_override("v_separation", 12)
	_stage.add_child(_cards)
	add_child(RunWidgets.wrapped(_rates(), 14, 600, GameTheme.SOFT))
	_rates_label = get_child(-1) as Label
	_rates_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	_one = RunWidgets.main_button("", pull.bind(1))
	_ten = RunWidgets.main_button("", func() -> void: pull(mini(MOST_AT_ONCE, run.tickets)))
	_buttons.add_child(_one)
	_buttons.add_child(_ten)
	add_child(_buttons)
	_update()


func _rates() -> String:
	var table: GachaTable = Content.gacha_table(Run.TABLE)
	var parts: PackedStringArray = []
	for rarity: int in [5, 4, 3, 2, 1]:
		parts.append("%s %s%%" % [RunText.stars(rarity), table.rates[rarity] / 10.0])
	return "%s\n%s" % ["    ".join(parts), tr("GACHA_WHAT")]


func _update() -> void:
	var table: GachaTable = Content.gacha_table(Run.TABLE)
	_guarantee.text = tr("GACHA_GUARANTEE").format({"count": maxi(1, table.girl_within - run.pulls_since_girl)})
	var many: int = clampi(run.tickets, 2, MOST_AT_ONCE)
	_one.text = tr("GACHA_PULL").format({"count": 1})
	_ten.text = tr("GACHA_PULL").format({"count": many})
	_one.disabled = run.tickets < 1 or not run.can_pull()
	_ten.disabled = run.tickets < 2 or not run.can_pull()


func pull(times: int) -> void:
	if is_showing:
		return
	_results = run.pull(times)
	if _results.is_empty():
		return
	changed.emit()
	RunWidgets.clear(_cards)
	is_showing = true
	_buttons.visible = false
	var best: int = 0
	for result: Dictionary in _results:
		best = maxi(best, result["rarity"])
	_light = Color("cfc6ff")
	_show = create_tween()
	_show.tween_property(self, "_turn", _turn + TAU, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_show.parallel().tween_property(self, "_size", 1.35, 1.4).set_trans(Tween.TRANS_SINE)
	_show.parallel().tween_property(self, "_light", RunWidgets.rarity_color(best), 0.7).set_delay(0.7)
	_show.tween_property(self, "_size", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for result: Dictionary in _results:
		var is_girl: bool = result["kind"] == "girl"
		_show.tween_callback(_add_card.bind(result))
		_show.tween_interval(0.75 if is_girl else 0.16)
	_show.tween_callback(_finish)


func _process(_delta: float) -> void:
	_circle.queue_redraw()
	if not is_showing and _cards.get_child_count() == 0:
		_turn += _delta * 0.3


func _draw_circle() -> void:
	if _size <= 0.01:
		return
	var middle: Vector2 = _circle.size / 2.0
	var radius: float = minf(middle.x, middle.y) * 0.72 * _size
	_circle.draw_circle(middle, radius, Color(_light, 0.14))
	_circle.draw_arc(middle, radius, 0.0, TAU, 72, _light, 4.0, true)
	_circle.draw_arc(middle, radius * 0.86, 0.0, TAU, 72, Color(_light, 0.7), 2.0, true)
	for triangle: int in 2:
		var points: PackedVector2Array = []
		for i: int in 4:
			points.append(middle + Vector2.from_angle(_turn + triangle * PI + i * TAU / 3.0) * radius * 0.86)
		_circle.draw_polyline(points, _light, 3.0, true)
	for i: int in 12:
		var at: Vector2 = middle + Vector2.from_angle(-_turn * 0.6 + i * TAU / 12.0) * radius * 1.07
		_circle.draw_circle(at, 4.0, _light)


func _add_card(result: Dictionary) -> void:
	var rarity: int = result["rarity"]
	var id: String = result["id"]
	var color: Color = RunWidgets.rarity_color(rarity)
	var words: VBoxContainer = RunWidgets.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var size := Vector2(196, 176)
	var labels: Array[Label] = [GameTheme.label(RunText.stars(rarity), 17, true, color)]
	var is_girl: bool = result["kind"] == "girl"
	if is_girl:
		words.add_child(RunWidgets.full_picture(Content.unit(id), Vector2(0, 88)))
		labels.append(GameTheme.label(RunText.unit_name(id), 16, true))
		labels.append(GameTheme.label(
			tr("GACHA_NEW") if result["is_new"] else tr("GACHA_AGAIN"), 13, true, Color("ffe27a")))
	else:
		var item: ItemData = Content.item(id)
		labels.append(RunWidgets.wrapped(tr(item.name_key), 16, size.x - 20.0))
		labels.append(RunWidgets.wrapped(RunText.item(item), 12, size.x - 20.0, GameTheme.SOFT))
	for label: Label in labels:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(label)
	var card: PanelContainer = RunWidgets.panel(words, color)
	card.custom_minimum_size = size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.pivot_offset = size / 2.0
	_cards.add_child(card)
	if is_girl:
		_girl_card = card
	if is_showing:
		card.modulate = Color(3, 3, 3, 1) if rarity >= 4 else Color(1.6, 1.6, 1.6, 0.4)
		card.create_tween().tween_property(card, "modulate", Color.WHITE, 0.6 if rarity >= 4 else 0.2)


func _on_stage_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and is_showing:
		skip()


## Shows every result at once.
func skip() -> void:
	if not is_showing:
		return
	_show.kill()
	_size = 0.0
	for i: int in range(_cards.get_child_count(), _results.size()):
		_add_card(_results[i])
	_finish()


func _finish() -> void:
	is_showing = false
	_buttons.visible = true
	_update()
