extends Control
## The first screen. For the prototype, it also chooses the battle.

const BATTLE: String = "res://game/battle/battle_scene.tscn"
const MAP_ORDER: PackedStringArray = ["riverside", "rooftops", "tower_street"]

@onready var _version: Label = %Version
@onready var _maps: HBoxContainer = %Maps


func _ready() -> void:
	theme = GameTheme.get_theme()
	GameTheme.apply_safe_area(%Center as Control)
	var version: String = ProjectSettings.get_setting("application/config/version")
	_version.text = tr("TITLE_VERSION").format({"version": version})
	for id: String in MAP_ORDER:
		var map: MapData = Content.map(id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(260, 110)
		button.text = "%s\n%s" % [
			tr(map.name_key), tr("OBJECTIVE_%s" % BattleObjective.Kind.find_key(map.objective.kind)),
		]
		button.pressed.connect(_start.bind(id))
		_maps.add_child(button)
	(_maps.get_child(0) as Button).grab_focus()


func _start(map_id: String) -> void:
	BattleScene.map_id = map_id
	get_tree().change_scene_to_file(BATTLE)
