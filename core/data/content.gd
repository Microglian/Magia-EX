class_name Content
extends RefCounted
## Finds content by its ID. Files are loaded once, on first use.

const ROOT: String = "res://data/"

static var _loaded: bool = false
static var _units: Dictionary[String, UnitData] = {}
static var _abilities: Dictionary[String, AbilityData] = {}
static var _statuses: Dictionary[String, StatusData] = {}
static var _passives: Dictionary[String, PassiveData] = {}
static var _ai: Dictionary[String, AiData] = {}
static var _maps: Dictionary[String, MapData] = {}
static var _problems: PackedStringArray = []


static func unit(id: String) -> UnitData:
	_load_all()
	return _units[id]


static func ability(id: String) -> AbilityData:
	_load_all()
	return _abilities[id]


static func status(id: String) -> StatusData:
	_load_all()
	return _statuses[id]


static func passive(id: String) -> PassiveData:
	_load_all()
	return _passives[id]


static func ai(id: String) -> AiData:
	_load_all()
	return _ai[id]


static func map(id: String) -> MapData:
	_load_all()
	return _maps[id]


static func units() -> Array[UnitData]:
	_load_all()
	return _units.values()


static func abilities() -> Array[AbilityData]:
	_load_all()
	return _abilities.values()


static func statuses() -> Array[StatusData]:
	_load_all()
	return _statuses.values()


static func passives() -> Array[PassiveData]:
	_load_all()
	return _passives.values()


static func ai_profiles() -> Array[AiData]:
	_load_all()
	return _ai.values()


static func maps() -> Array[MapData]:
	_load_all()
	return _maps.values()


static func has_unit(id: String) -> bool:
	_load_all()
	return _units.has(id)


static func has_ability(id: String) -> bool:
	_load_all()
	return _abilities.has(id)


static func has_status(id: String) -> bool:
	_load_all()
	return _statuses.has(id)


static func has_passive(id: String) -> bool:
	_load_all()
	return _passives.has(id)


static func has_ai(id: String) -> bool:
	_load_all()
	return _ai.has(id)


## Files that could not be used, and IDs that appear twice.
static func load_problems() -> PackedStringArray:
	_load_all()
	return _problems


## Adds one item that has no file. Tests use this.
static func register(item: Resource) -> void:
	_load_all()
	_add(item, "")


## Forgets everything, including registered items. Files are loaded again when needed.
static func reset() -> void:
	_loaded = false
	for table: Dictionary in [_units, _abilities, _statuses, _passives, _ai, _maps]:
		table.clear()
	_problems.clear()


static func _load_all() -> void:
	if _loaded:
		return
	_loaded = true
	for folder: String in ["statuses", "passives", "ai", "abilities", "units", "maps"]:
		var path: String = ROOT + folder + "/"
		# Works in exported builds too, where files have been renamed.
		for file: String in ResourceLoader.list_directory(path):
			if file.ends_with(".tres"):
				_add(load(path + file), path + file)


static func _add(item: Resource, path: String) -> void:
	if item == null:
		_problems.append("%s: cannot be loaded" % path)
		return
	var table: Dictionary
	if item is UnitData:
		table = _units
	elif item is AbilityData:
		table = _abilities
	elif item is StatusData:
		table = _statuses
	elif item is PassiveData:
		table = _passives
	elif item is AiData:
		table = _ai
	elif item is MapData:
		table = _maps
	else:
		_problems.append("%s: is not a known kind of content" % path)
		return
	var id: String = item.get("id")
	if path != "":
		if table.has(id):
			_problems.append("%s: the ID \"%s\" is already used" % [path, id])
		if path.get_file().get_basename() != id:
			_problems.append("%s: the file name should match the ID \"%s\"" % [path, id])
	table[id] = item
