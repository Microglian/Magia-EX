extends Control
## The first screen. Shows the game's name and version.


@onready var _version: Label = %Version


func _ready() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	_version.text = tr("TITLE_VERSION").format({"version": version})
