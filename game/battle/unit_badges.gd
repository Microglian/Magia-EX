class_name UnitBadges
extends Control
## Draws HP, altitude and statuses beside every unit, at a size that stays readable
## however far away the camera is.

const BAR := Vector2(58.0, 8.0)
## A pin is a round frame with a point that touches the unit's cell, as on a map.
const PIN_RADIUS: float = 28.0
const PIN_HEIGHT: float = 74.0
const GIANT_PIN_SCALE: float = 1.35

var views: Dictionary[int, UnitView] = {}
var battle: Battle
var camera: Camera3D
## Expected damage or healing for each unit, shown before confirming.
var forecast: Dictionary[int, int] = {}
var selected_id: int = -1
## Where the chosen unit would move to, if that is being chosen.
var ghost: UnitView
## Units that the current ability can be aimed at.
var target_ids: Array[int] = []

## Bars already drawn this frame, so that later ones can move out of their way.
var _bars: Array[Rect2] = []
## The middle of each pin's round part, after crowded pins have leaned apart.
var _pin_heads: Dictionary[int, Vector2] = {}
var _font: Font = GameTheme.BOLD_FONT


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	queue_redraw()


func is_pinned(view: UnitView) -> bool:
	return view.pin > 0.5


## The part of the screen that a unit's picture or pin covers.
func screen_rect(view: UnitView) -> Rect2:
	if is_pinned(view):
		var radius: float = PIN_RADIUS * _pin_scale(view)
		return Rect2(_pin_head(view) - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var top: Vector2 = camera.unproject_position(view.head())
	var bottom: Vector2 = camera.unproject_position(view.position)
	var height: float = maxf(24.0, bottom.y - top.y)
	var width: float = maxf(34.0, height * 0.8)
	return Rect2(Vector2((top.x + bottom.x - width) / 2.0, bottom.y - height), Vector2(width, height))


func _draw() -> void:
	if battle == null or camera == null:
		return
	var order: Array[UnitView] = views.values()
	order = order.filter(func(view: UnitView) -> bool: return not view.is_gone)
	order.sort_custom(func(a: UnitView, b: UnitView) -> bool:
		return _distance(a) > _distance(b))
	_bars.clear()
	_spread_pins(order)
	# The nearest units choose first, and are drawn last.
	var places: Dictionary[int, Rect2] = {}
	for i: int in range(order.size() - 1, -1, -1):
		var area: Rect2 = screen_rect(order[i])
		if is_pinned(order[i]):
			places[order[i].unit_id] = Rect2(Vector2(area.get_center().x - BAR.x / 2.0, area.position.y - 2.0), BAR)
		else:
			places[order[i].unit_id] = _free_bar(area)
	if ghost and is_pinned(ghost):
		_draw_pin(ghost)
	for view: UnitView in order:
		if not camera.is_position_behind(view.position):
			_draw_badge(view, places[view.unit_id])


func _free_bar(area: Rect2) -> Rect2:
	var bar := Rect2(Vector2(area.get_center().x - BAR.x / 2.0, area.position.y - 15.0), BAR)
	for attempt: int in 6:
		var around: Rect2 = bar.grow_individual(18.0, 4.0, 34.0, 4.0)
		if not _bars.any(func(other: Rect2) -> bool: return other.intersects(around)):
			break
		bar.position.y -= 19.0
	_bars.append(bar)
	return bar


func _distance(view: UnitView) -> float:
	return camera.global_position.distance_squared_to(view.position)


func _draw_badge(view: UnitView, bar: Rect2) -> void:
	var area: Rect2 = screen_rect(view)
	var color: Color = BattleColors.side(view.side)
	var alpha: float = 1.0 - view.fade * 0.6
	if view.unit_id == selected_id or view.unit_id in target_ids:
		var is_target: bool = view.unit_id in target_ids
		_draw_corners(area.grow(5.0), BattleColors.TARGET if is_target else color)
	if is_pinned(view):
		_draw_pin(view)
		if forecast.has(view.unit_id):
			_draw_forecast_words(view, bar, forecast[view.unit_id])
		return
	_draw_weak_spot(view, alpha)
	draw_rect(bar.grow(2.0), Color(0.08, 0.05, 0.16, 0.85 * alpha))
	var ratio: float = float(view.hp) / view.data.max_hp
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(color, alpha))
	if view.shield > 0:
		var shield: float = minf(1.0, float(view.shield) / view.data.max_hp)
		draw_rect(
			Rect2(bar.position + Vector2(0.0, -3.0), Vector2(bar.size.x * shield, 3.0)),
			Color(BattleColors.SHIELD, alpha)
		)
	_draw_sign(Vector2(bar.position.x - 11.0, bar.get_center().y), view.side, alpha)
	_text(
		Vector2(bar.end.x + 5.0, bar.end.y + 3.0), "▲%d" % roundi(view.position.y),
		15, Color(1.0, 1.0, 1.0, alpha)
	)
	if forecast.has(view.unit_id):
		_draw_forecast(view, bar, forecast[view.unit_id])
	var unit: BattleUnit = battle.units[view.unit_id]
	var x: float = bar.position.x
	for status: BattleUnit.Status in unit.statuses:
		var mark: String = "+" if status.data.helpful else "-"
		var initial: String = tr(status.data.name_key).left(2)
		var tint: Color = BattleColors.HEAL if status.data.helpful else BattleColors.DANGER
		_text(Vector2(x, bar.position.y - 6.0), mark + initial, 12, Color(tint, alpha))
		x += 27.0


## A round sign for allies and a pointed one for enemies.
func _draw_sign(at: Vector2, side: int, alpha: float) -> void:
	var color := Color(BattleColors.side(side), alpha)
	if side == Battle.PLAYER:
		draw_circle(at, 6.0, color)
	else:
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-7.0, -6.0), at + Vector2(7.0, -6.0), at + Vector2(0.0, 7.0),
		]), color)


func _pin_head(view: UnitView) -> Vector2:
	var upright: Vector2 = camera.unproject_position(view.position)
	upright.y += (PIN_RADIUS - PIN_HEIGHT) * _pin_scale(view)
	return _pin_heads.get(view.unit_id, upright) if not view.is_ghost else upright


## Moves the round parts of crowded pins apart, so that every face can be seen.
func _spread_pins(order: Array[UnitView]) -> void:
	_pin_heads.clear()
	var upright: Dictionary[int, Vector2] = {}
	var pinned: Array[UnitView] = order.filter(is_pinned)
	for view: UnitView in pinned:
		upright[view.unit_id] = _pin_head(view)
	var heads: Dictionary[int, Vector2] = upright.duplicate()
	for step: int in 12:
		for i: int in pinned.size():
			for j: int in range(i + 1, pinned.size()):
				var a: int = pinned[i].unit_id
				var b: int = pinned[j].unit_id
				var apart: Vector2 = heads[b] - heads[a]
				var wanted: float = (_pin_scale(pinned[i]) + _pin_scale(pinned[j])) * PIN_RADIUS + 5.0
				if apart.length() >= wanted:
					continue
				var direction: Vector2 = apart.normalized() if apart.length() > 1.0 else Vector2.RIGHT
				var push: Vector2 = direction * (wanted - apart.length()) / 2.0
				heads[a] -= push
				heads[b] += push
		for view: UnitView in pinned:
			var id: int = view.unit_id
			heads[id] = upright[id] + (heads[id] - upright[id]).limit_length(PIN_RADIUS * 1.5)
	_pin_heads = heads


func _pin_scale(view: UnitView) -> float:
	return GIANT_PIN_SCALE if view.data.body.y > 1 else 1.0


## Her face in a frame like a pin on a map, with a ring for HP. The point is on the
## cell she is in.
func _draw_pin(view: UnitView) -> void:
	var grown: float = _pin_scale(view) * view.pin
	var tip: Vector2 = camera.unproject_position(view.position)
	var alpha: float = (0.6 if view.is_ghost else 1.0) * (1.0 - view.fade * 0.6)
	var radius: float = PIN_RADIUS * grown
	var middle: Vector2 = tip.lerp(_pin_head(view), view.pin)
	var color: Color = BattleColors.side(view.side)
	var edge: Color = Color.WHITE if view.unit_id == selected_id else Color(0.1, 0.05, 0.2)
	draw_colored_polygon(_teardrop(middle, radius + 2.5, tip.move_toward(middle, -3.0)), Color(edge, alpha))
	draw_colored_polygon(_teardrop(middle, radius, tip), Color(color.darkened(0.35), alpha))
	var inner: float = radius - 5.0 * grown
	var ratio: float = float(view.hp) / view.data.max_hp
	draw_circle(middle, radius, Color(0.1, 0.05, 0.2, alpha))
	if ratio > 0.0:
		draw_arc(middle, radius - 2.5 * grown, -PI / 2.0, -PI / 2.0 + TAU * ratio, 40, Color(color, alpha), 5.0 * grown, true)
	draw_circle(middle, inner, Color(Color("f4eeff") if view.side == Battle.PLAYER else Color("3a2338"), alpha))
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	for i: int in 32:
		var direction: Vector2 = Vector2.from_angle(TAU * i / 32.0)
		points.append(middle + direction * inner)
		places.append(Vector2(0.5, 0.5) + direction * 0.5)
	draw_colored_polygon(points, Color(view.tint(), alpha), places, CharacterArt.icon(view.data))
	if view.shield > 0:
		var shield: float = minf(1.0, float(view.shield) / view.data.max_hp)
		draw_arc(middle, inner - 1.0, -PI / 2.0, -PI / 2.0 + TAU * shield, 40, Color(BattleColors.SHIELD, alpha), 3.0, true)
	_draw_sign(middle + Vector2(-0.75, -0.75) * radius, view.side, alpha)
	_text(middle + Vector2(0.35, 0.95) * radius, "▲%d" % roundi(view.position.y), 14, Color(1.0, 1.0, 1.0, alpha))


## A circle that narrows to a point.
static func _teardrop(middle: Vector2, radius: float, tip: Vector2) -> PackedVector2Array:
	# The straight sides leave the circle where they touch it.
	var side: float = acos(clampf(radius / maxf(middle.distance_to(tip), radius + 0.1), 0.0, 1.0))
	var points := PackedVector2Array([tip])
	for i: int in 33:
		points.append(middle + Vector2.from_angle(lerpf(PI / 2.0 + side, PI / 2.0 - side + TAU, i / 32.0)) * radius)
	return points


## A ring around the weak spot, if the unit has one.
func _draw_weak_spot(view: UnitView, alpha: float) -> void:
	if view.data.weak_spot.is_empty():
		return
	var middle := Vector3.ZERO
	for part: Vector3i in view.data.weak_spot:
		middle += Vector3(part) + Vector3.ONE * 0.5
	middle = middle / view.data.weak_spot.size() - Vector3(view.data.body.x, 0.0, view.data.body.z) / 2.0
	var at: Vector2 = camera.unproject_position(view.position + middle)
	var edge: Vector2 = camera.unproject_position(view.position + middle + Vector3.UP * 0.45)
	var radius: float = at.distance_to(edge) + sin(Time.get_ticks_msec() / 220.0) * 1.5
	draw_arc(at, radius, 0.0, TAU, 28, Color(0.1, 0.05, 0.2, 0.8 * alpha), 7.0, true)
	draw_arc(at, radius, 0.0, TAU, 28, Color(BattleColors.TARGET, alpha), 3.0, true)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(at + direction * radius * 0.7, at + direction * radius * 1.35, Color(BattleColors.TARGET, alpha), 3.0)


func _draw_forecast(view: UnitView, bar: Rect2, change: int) -> void:
	var after: int = clampi(view.hp + change, 0, view.data.max_hp)
	var from: float = bar.position.x + bar.size.x * mini(view.hp, after) / view.data.max_hp
	var to: float = bar.position.x + bar.size.x * maxi(view.hp, after) / view.data.max_hp
	var blink: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 140.0)
	draw_rect(Rect2(from, bar.position.y, to - from, bar.size.y), Color(1.0, 1.0, 1.0, blink))
	_draw_forecast_words(view, bar, change)


func _draw_forecast_words(view: UnitView, bar: Rect2, change: int) -> void:
	var words: String = "%+d" % change
	if view.hp + change <= 0:
		words += " " + tr("UI_DEFEAT")
	var color: Color = BattleColors.HEAL if change > 0 else BattleColors.TARGET
	_text(Vector2(bar.position.x - 6.0, bar.position.y - 22.0), words, 24, color)


func _draw_corners(area: Rect2, color: Color) -> void:
	var length: float = 13.0
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = area.position + area.size * corner
		var inward := Vector2(1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0)
		for line: Vector2 in [Vector2(inward.x * length, 0.0), Vector2(0.0, inward.y * length)]:
			draw_line(at, at + line, Color(0.1, 0.05, 0.2, 0.8), 7.0)
			draw_line(at, at + line, color, 4.0)


func _text(at: Vector2, words: String, font_size: int, color: Color) -> void:
	draw_string_outline(
		_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 6, Color(0.1, 0.06, 0.2, color.a)
	)
	draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
