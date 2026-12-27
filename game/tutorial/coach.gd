class_name Coach
extends CanvasLayer
## The tutorial's window: who is speaking, what to do, and an arrow to where to do it.
## RunGuide and BattleGuide decide what it shows.

signal next_pressed
signal end_pressed

const WIDTH: float = 660.0
const EDGE: float = 14.0
const GOLD := Color("ffe27a")

## Returns the corners of the thing to point at on the screen, or nothing.
var find_target: Callable = func() -> PackedVector2Array: return PackedVector2Array()
## Darkens the rest of the screen and catches presses there.
var blocks: bool = false
## In battles the window stays in its place. Elsewhere it avoids what it points at.
var place: Vector2 = Vector2.INF

var next_button: Button
var end_button: Button

var _root := Control.new()
var _shades: Array[ColorRect] = []
var _marks := Control.new()
var _panel: PanelContainer
var _face: TextureRect
var _name := GameTheme.label("", 17, true, GameTheme.PINK)
var _words := GameTheme.label("", 17)
var _instruction := GameTheme.label("", 18, true, GOLD)
var _target: PackedVector2Array = []
var _time: float = 0.0
var _wants_to_end: bool = false


func _init() -> void:
	# Above the screens, and below the window for choosing a girl.
	layer = 10
	visible = false
	_root.theme = GameTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for i: int in 4:
		var shade := ColorRect.new()
		shade.color = Color(0.04, 0.02, 0.1, 0.6)
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		_shades.append(shade)
		_root.add_child(shade)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	_root.add_child(_marks)

	var line: HBoxContainer = RunWidgets.row(12)
	_face = RunWidgets.picture(null, Vector2(76, 76))
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(_face)
	var words: VBoxContainer = RunWidgets.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	for label: Label in [_name, _words, _instruction]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(label)
	var buttons: VBoxContainer = RunWidgets.column(6)
	line.add_child(buttons)
	next_button = RunWidgets.main_button(tr("TUTORIAL_NEXT"), next_pressed.emit, Vector2(126, 56))
	end_button = RunWidgets.button("", _on_end, Vector2(126, 40))
	end_button.add_theme_font_size_override("font_size", 14)
	for button: Button in [next_button, end_button]:
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		buttons.add_child(button)
	_panel = RunWidgets.panel(line, GameTheme.PINK)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.custom_minimum_size.x = WIDTH
	_root.add_child(_panel)


func _ready() -> void:
	for control: Control in [_root, _marks]:
		control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameTheme.apply_safe_area(_root)


func show_step(step: TutorialData.Step) -> void:
	for unit: UnitData in Content.units():
		if unit.character_id == step.speaker:
			_face.texture = CharacterArt.icon(unit)
			break
	_name.text = RunText.speaker_name(step.speaker)
	_words.text = tr(step.text)
	_instruction.text = "▶ " + tr(step.instruction)
	_instruction.visible = step.instruction != ""
	next_button.visible = step.task == "next"
	_wants_to_end = false
	end_button.text = tr("TUTORIAL_END")
	visible = true
	_update()


## Draws attention to the instruction after something else was tried.
func insist() -> void:
	var tween: Tween = create_tween()
	for i: int in 2:
		tween.tween_property(_panel, "modulate", Color(1.7, 1.5, 1.1), 0.1)
		tween.tween_property(_panel, "modulate", Color.WHITE, 0.15)


## Ending needs two presses.
func _on_end() -> void:
	if _wants_to_end:
		end_pressed.emit()
	_wants_to_end = true
	end_button.text = tr("TUTORIAL_END_YES")


## The middle of what the arrow points at, or INF.
func target_point() -> Vector2:
	return _bounds().get_center() if not _target.is_empty() else Vector2.INF


func _bounds() -> Rect2:
	var bounds := Rect2(_target[0], Vector2.ZERO)
	for point: Vector2 in _target:
		bounds = bounds.expand(point)
	return bounds


func _process(delta: float) -> void:
	_time += delta
	if visible:
		_update()


func _update() -> void:
	_target = find_target.call()
	_panel.reset_size()
	if place != Vector2.INF:
		_panel.position = place
	else:
		_panel.position = _free_place()
	_place_shades()
	_marks.queue_redraw()


## Below, above or beside what it points at, wherever it covers the least of it.
func _free_place() -> Vector2:
	var room: Vector2 = _root.size - _panel.size
	var middle: float = room.x / 2.0
	var places: Array[Vector2] = [
		Vector2(middle, room.y - EDGE), Vector2(middle, 84.0), Vector2(EDGE, room.y - EDGE),
		Vector2(room.x - EDGE, room.y - EDGE), Vector2(EDGE, 84.0), Vector2(room.x - EDGE, 84.0),
	]
	if _target.is_empty():
		return places[0]
	var best: Vector2 = places[0]
	var least: float = INF
	for option: Vector2 in places:
		# The arrow above the target should stay visible too.
		var covered: float = Rect2(option, _panel.size).intersection(
			_local_bounds().grow_individual(8, 50, 8, 8)).get_area()
		if covered < least - 1.0:
			best = option
			least = covered
	return best


func _local_bounds() -> Rect2:
	var bounds: Rect2 = _bounds()
	bounds.position -= _root.global_position
	return bounds


## Four shades leave a hole where the target is.
func _place_shades() -> void:
	var size: Vector2 = _root.size
	var hole := Rect2(Vector2(0.0, size.y), Vector2.ZERO)
	if not _target.is_empty():
		hole = _local_bounds().grow(6.0).intersection(Rect2(Vector2.ZERO, size))
	var parts: Array[Rect2] = [
		Rect2(0.0, 0.0, size.x, hole.position.y),
		Rect2(0.0, hole.end.y, size.x, size.y - hole.end.y),
		Rect2(0.0, hole.position.y, hole.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y),
	]
	for i: int in 4:
		_shades[i].visible = blocks
		_shades[i].position = parts[i].position
		_shades[i].size = parts[i].size


## While something is only being explained, the thing itself can't be pressed either.
func set_hole_open(is_open: bool) -> void:
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_open else Control.MOUSE_FILTER_STOP


func _draw_marks() -> void:
	if _target.is_empty():
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	var offset: Vector2 = -_marks.global_position
	var bounds: Rect2 = _bounds()
	bounds.position += offset
	var is_frame: bool = _target.size() == 4 and _target[0].y == _target[1].y
	if is_frame:
		_marks.draw_style_box(_frame(pulse), bounds.grow(4.0 + pulse * 3.0))
	else:
		var outline: PackedVector2Array = []
		for point: Vector2 in _target:
			outline.append(point + offset)
		_marks.draw_colored_polygon(outline, Color(GOLD, 0.25 + 0.25 * pulse))
		outline.append(outline[0])
		_marks.draw_polyline(outline, GOLD, 4.0, true)
	if is_frame and bounds.position.x > _marks.size.x * 0.85:
		# Other buttons stand above those at the right edge.
		var side := Vector2(bounds.position.x - 8.0 - pulse * 10.0, bounds.get_center().y)
		_draw_arrow([side, side + Vector2(-24, -17), side + Vector2(-24, 17)])
		return
	var up: float = -1.0 if bounds.position.y > 60.0 else 1.0
	var tip := Vector2(bounds.get_center().x, bounds.position.y if up < 0.0 else bounds.end.y)
	tip.y += up * (8.0 + pulse * 10.0)
	_draw_arrow([tip, tip + Vector2(-17, up * 24), tip + Vector2(17, up * 24)])


func _draw_arrow(arrow: PackedVector2Array) -> void:
	_marks.draw_colored_polygon(arrow, GOLD)
	arrow.append(arrow[0])
	_marks.draw_polyline(arrow, GameTheme.NAVY, 3.0, true)


func _frame(pulse: float) -> StyleBoxFlat:
	var style: StyleBoxFlat = GameTheme.box(Color.TRANSPARENT, 16, Color(GOLD, 0.6 + 0.4 * pulse), 4)
	style.draw_center = false
	return style


## The corners of a control, or of several together.
static func around(controls: Array[Control]) -> PackedVector2Array:
	var bounds := Rect2()
	for control: Control in controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			var area: Rect2 = control.get_global_rect()
			bounds = bounds.merge(area) if bounds.has_area() else area
	return corners(bounds) if bounds.has_area() else PackedVector2Array()


static func corners(area: Rect2) -> PackedVector2Array:
	return [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
