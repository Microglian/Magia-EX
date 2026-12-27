class_name RouteScreen
extends RunScreen
## The map of an area. The player taps the next place to go to.

const SPOT := Vector2(78, 78)
const COLORS: Dictionary[RunMap.Place, Color] = {
	RunMap.Place.BATTLE: Color("ffc2c2"), RunMap.Place.ELITE: Color("ff8f8f"),
	RunMap.Place.RESCUE: Color("ffd9a8"), RunMap.Place.BOSS: Color("ff6f8a"),
	RunMap.Place.EVENT: Color("d9ccff"), RunMap.Place.CAMP: Color("c6f0b8"),
	RunMap.Place.SHOP: Color("ffe79a"), RunMap.Place.JOIN: Color("bfe0ff"),
}

var spots: Array[Button] = []

var _field := Control.new()
var _legend: Label


func find_parts(id: String) -> Array[Control]:
	var open: Array[Control] = []
	if id == "places":
		for node: int in run.open_nodes():
			open.append(spots[node])
	return open



func build() -> void:
	heading(tr("ROUTE_TITLE"), tr("ROUTE_HINT"))
	_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_field.draw.connect(_draw_paths)
	_field.resized.connect(_arrange)
	add_child(_field)
	var open: PackedInt32Array = run.open_nodes()
	for i: int in run.map.nodes.size():
		var stop: RunMap.Stop = run.map.nodes[i]
		var is_known: bool = run.can_see(i)
		var is_visited: bool = i in run.visited
		var spot: Button = RunWidgets.button("", _go.bind(i), SPOT)
		spot.icon = RunIcons.place(stop.place) if is_known else RunIcons.unknown()
		spot.expand_icon = true
		spot.disabled = i not in open
		spot.tooltip_text = _name_of(i)
		var color: Color = COLORS[stop.place] if is_known else Color("c9c4d8")
		if is_visited:
			color = Color("8a84a0")
		for state: String in ["normal", "hover", "disabled"]:
			var border: Color = GameTheme.PINK if i in open else color.darkened(0.45)
			if i == run.at:
				border = Color("ffe27a")
			spot.add_theme_stylebox_override(state, GameTheme.box(color, 39, border, 6 if i in open or i == run.at else 2))
		spot.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.85))
		if i in open:
			var pulse: Tween = spot.create_tween().set_loops()
			pulse.tween_property(spot, "scale", Vector2(1.08, 1.08), 0.6).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(spot, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
		spot.pivot_offset = SPOT / 2.0
		_field.add_child(spot)
		spots.append(spot)
		var words: Label = GameTheme.label(_name_of(i), 14, true)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.position = Vector2(-31, SPOT.y - 2.0)
		words.size = Vector2(SPOT.x + 62.0, 20)
		words.add_theme_color_override("font_outline_color", GameTheme.NAVY)
		words.add_theme_constant_override("outline_size", 6)
		spot.add_child(words)
	_arrange()


func _name_of(index: int) -> String:
	return tr("PLACE_KIND_%s" % RunMap.Place.find_key(run.map.nodes[index].place)) if run.can_see(index) else "?"


func _middle_of(index: int) -> Vector2:
	var stop: RunMap.Stop = run.map.nodes[index]
	var steps: int = run.map.step_count()
	var lane: float = stop.lane
	if run.map.is_only_way(index):
		lane = (RunMap.LANES - 1) / 2.0
	return Vector2(
		(stop.step + 0.5) / steps * _field.size.x,
		(lane + 0.42) / RunMap.LANES * _field.size.y
	)


func _arrange() -> void:
	for i: int in spots.size():
		spots[i].size = SPOT
		spots[i].position = _middle_of(i) - SPOT / 2.0
	_field.queue_redraw()


func _draw_paths() -> void:
	for i: int in run.map.nodes.size():
		for next: int in run.map.nodes[i].next:
			var is_open: bool = i == run.at and next in run.open_nodes()
			var is_walked: bool = i in run.visited and next in run.visited
			var color := Color(1, 1, 1, 0.35)
			if is_open or is_walked:
				color = GameTheme.PINK if is_open else Color("ffe27a")
			_field.draw_line(_middle_of(i), _middle_of(next), color, 6.0 if is_open or is_walked else 3.0, true)


func _go(index: int) -> void:
	if run.go_to(index):
		changed.emit()
