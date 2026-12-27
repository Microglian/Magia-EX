class_name RunScene
extends Control
## Shows the screen that fits what is happening in the run, below a bar with money,
## tickets, the team and the gacha.

## Colours behind everything, from top to bottom, for each area.
const SKIES: Array[Array] = [
	[Color("3d2f6b"), Color("c4688f")], [Color("131a3d"), Color("3f6f93")], [Color("1b0a1c"), Color("7d2c4a")],
]

## The screen in the middle.
var screen: RunScreen
## The team or gacha screen, when it is open on top.
var overlay: RunScreen
## Opens another scene. Tests replace this.
var open_scene: Callable = func(path: String) -> void: get_tree().change_scene_to_file(path)

var _sky := TextureRect.new()
var _area := MarginContainer.new()
var _body := VBoxContainer.new()
var _bar := HBoxContainer.new()
var _holder := VBoxContainer.new()
var _bar_parts: Dictionary[String, Control] = {}


func _ready() -> void:
	theme = GameTheme.get_theme()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	add_child(_area)
	_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameTheme.apply_safe_area(_area)
	for side: String in ["left", "right", "top", "bottom"]:
		_area.add_theme_constant_override("margin_" + side, 16)
	_area.add_child(_body)
	_body.add_theme_constant_override("separation", 10)
	_bar.add_theme_constant_override("separation", 12)
	_body.add_child(_bar)
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_holder)
	refresh()
	if RunSession.run is TutorialRun and RunSession.run.phase != Run.Phase.BATTLE:
		var guide := RunGuide.new()
		guide.scene = self
		add_child(guide)


## Shows the run as it is now.
func refresh() -> void:
	var run: Run = RunSession.run
	if run and run.phase == Run.Phase.BATTLE:
		if run.battle.result == Battle.Result.ONGOING:
			open_scene.call(RunSession.BATTLE)
			return
		run.finish_battle()
		RunSession.save()
	_paint_sky(run.area if run else 0)
	_show_bar()
	RunWidgets.clear(_holder)
	if overlay:
		_holder.add_child(overlay)
		return
	screen = _screen_for(run)
	_add_screen(screen)


func _screen_for(run: Run) -> RunScreen:
	if run == null:
		return LeadScreen.new()
	match run.phase:
		Run.Phase.DEPLOY:
			return DeployScreen.new()
		Run.Phase.REWARD:
			return RewardScreen.new()
		Run.Phase.EVENT:
			return EventScreen.new()
		Run.Phase.CAMP:
			return CampScreen.new()
		Run.Phase.SHOP:
			return ShopScreen.new()
		Run.Phase.WON, Run.Phase.LOST:
			return EndScreen.new()
	return RouteScreen.new()


func _add_screen(new_screen: RunScreen) -> void:
	new_screen.run = RunSession.run
	new_screen.changed.connect(_on_changed)
	new_screen.leave_requested.connect(leave)
	_holder.add_child(new_screen)
	new_screen.build()


## What the tutorial calls by this name: in the bar at the top, or on the screen.
func find_parts(id: String) -> Array[Control]:
	if _bar_parts.has(id):
		return [_bar_parts[id]]
	return (overlay if overlay else screen).find_parts(id)


func _on_changed() -> void:
	RunSession.save()
	if overlay:
		_show_bar()
	else:
		refresh()


## Goes back to the title. The run is saved.
func leave() -> void:
	open_scene.call(RunSession.TITLE)


func open_overlay(new_overlay: RunScreen) -> void:
	close_overlay(false)
	RunWidgets.clear(_holder)
	overlay = new_overlay
	_add_screen(overlay)
	_show_bar()


func close_overlay(shows_screen: bool = true) -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	if shows_screen:
		refresh()


func _show_bar() -> void:
	RunWidgets.clear(_bar)
	_bar_parts.clear()
	var run: Run = RunSession.run
	_bar.visible = run != null and not run.is_over()
	if not _bar.visible:
		return
	var back: Button = RunWidgets.button(
		tr("RUN_CLOSE") if overlay else tr("RUN_SUSPEND"),
		(func() -> void: close_overlay()) if overlay else leave, Vector2(130, 54)
	)
	_bar_parts["back"] = back
	_bar.add_child(back)
	var place: Label = GameTheme.label(tr("RUN_AREA").format({
		"area": run.area + 1, "areas": Content.run_rules().areas, "name": tr("AREA_%d" % (run.area + 1)),
	}) if run is not TutorialRun else tr("TUTORIAL_BAR"), 20, true)
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place.clip_text = true
	_bar.add_child(place)
	_bar.add_child(_count("RUN_MONEY", run.money, Color("ffd873")))
	_bar.add_child(_count("RUN_TICKETS", run.tickets, Color("ff9fc8")))
	if overlay is not TeamScreen:
		var team: Button = RunWidgets.button(
			tr("RUN_TEAM"), func() -> void: open_overlay(TeamScreen.new()), Vector2(150, 54))
		_bar_parts["team_button"] = team
		_bar.add_child(team)
	if overlay is not GachaScreen:
		var open_gacha: Callable = func() -> void: open_overlay(GachaScreen.new())
		var gacha: Button
		if run.tickets > 0 and run.can_pull():
			gacha = RunWidgets.main_button(tr("RUN_GACHA"), open_gacha, Vector2(130, 54))
		else:
			gacha = RunWidgets.button(tr("RUN_GACHA"), open_gacha, Vector2(130, 54))
		gacha.disabled = not run.can_pull()
		_bar_parts["gacha_button"] = gacha
		_bar.add_child(gacha)


func _count(key: String, amount: int, color: Color) -> PanelContainer:
	return RunWidgets.panel(GameTheme.label(tr(key).format({"amount": amount}), 19, true, color))


func _paint_sky(area: int) -> void:
	_sky.texture = sky(area)


static func sky(area: int) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, SKIES[area][0] as Color)
	gradient.set_color(1, SKIES[area][1] as Color)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.4, 0.0)
	texture.fill_to = Vector2(0.6, 1.0)
	return texture
