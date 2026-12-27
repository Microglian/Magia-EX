class_name TitleScreen
extends Control
## The first screen: a new run, the run that was saved, or a practice battle.

const PRACTICE: PackedStringArray = ["riverside", "rooftops", "tower_street"]
## The girls beside the menu.
const PICTURES: PackedStringArray = ["s3_hero_form_1", "s3_lancer_form_1"]

## Opens another scene. Tests replace this.
var open_scene: Callable = func(path: String) -> void: get_tree().change_scene_to_file(path)
var new_run: Button
var go_on: Button
var practice: Button
var tutorial: Button

@onready var _version: Label = %Version
@onready var _buttons: VBoxContainer = %Buttons
@onready var _maps: HBoxContainer = %Maps
@onready var _question: Label = %Question


func _ready() -> void:
	theme = GameTheme.get_theme()
	GameTheme.apply_safe_area(%Center as Control)
	RunSession.run = null
	(%Background as TextureRect).texture = RunScene.sky(0)
	(%Left as TextureRect).texture = RunWidgets.full_texture(Content.unit(PICTURES[0]))
	(%Right as TextureRect).texture = RunWidgets.full_texture(Content.unit(PICTURES[1]))
	var version: String = ProjectSettings.get_setting("application/config/version")
	_version.text = tr("TITLE_VERSION").format({"version": version})
	if RunSession.can_resume():
		go_on = RunWidgets.main_button(tr("TITLE_CONTINUE"), _continue, Vector2(380, 70))
		_buttons.add_child(go_on)
	if go_on:
		new_run = RunWidgets.button(tr("TITLE_NEW_RUN"), _ask_new_run, Vector2(380, 70))
	else:
		new_run = RunWidgets.main_button(tr("TITLE_NEW_RUN"), _ask_new_run, Vector2(380, 70))
	_buttons.add_child(new_run)
	tutorial = RunWidgets.button(
		tr("TITLE_TUTORIAL_CONTINUE" if RunSession.can_resume_tutorial() else "TITLE_TUTORIAL"),
		_open_tutorial, Vector2(380, 60))
	_buttons.add_child(tutorial)
	practice = RunWidgets.button(tr("TITLE_PRACTICE"), _show_practice, Vector2(380, 60))
	_buttons.add_child(practice)
	for id: String in PRACTICE:
		_maps.add_child(RunWidgets.button(_practice_text(Content.map(id)), _start.bind(id), Vector2(260, 100)))
	_maps.visible = false
	(_buttons.get_child(0) as Button).grab_focus()


func _practice_text(map: MapData) -> String:
	var target: String = ""
	for placed: MapUnit in map.enemies:
		if placed.is_target:
			target = tr(Content.unit(placed.unit_id).name_key)
	var objective: String = tr("OBJECTIVE_%s" % BattleObjective.Kind.find_key(map.objective.kind))
	return "%s\n%s" % [tr(map.name_key), objective.format({"target": target})]


func _continue() -> void:
	if RunSession.resume():
		open_scene.call(RunSession.SCENE)


func _open_tutorial() -> void:
	if not RunSession.resume_tutorial():
		RunSession.begin_tutorial()
	open_scene.call(RunSession.SCENE)


## Starting again ends the saved run, so that is asked first.
func _ask_new_run() -> void:
	if go_on == null or _question.visible:
		RunSession.finish()
		open_scene.call(RunSession.SCENE)
		return
	_question.visible = true
	new_run.text = tr("TITLE_NEW_RUN_YES")


func _show_practice() -> void:
	_maps.visible = not _maps.visible


func _start(map_id: String) -> void:
	BattleScene.map_id = map_id
	open_scene.call(RunSession.BATTLE)
