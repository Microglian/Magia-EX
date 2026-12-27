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
static var _items: Dictionary[String, ItemData] = {}
static var _encounters: Dictionary[String, EncounterData] = {}
static var _map_pieces: Dictionary[String, MapPieceData] = {}
static var _protagonists: Dictionary[String, ProtagonistData] = {}
static var _gacha_tables: Dictionary[String, GachaTable] = {}
static var _events: Dictionary[String, EventData] = {}
static var _tutorials: Dictionary[String, TutorialData] = {}
static var _rules: RunRules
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


static func item(id: String) -> ItemData:
	_load_all()
	return _items[id]


static func encounter(id: String) -> EncounterData:
	_load_all()
	return _encounters[id]


static func map_piece(id: String) -> MapPieceData:
	_load_all()
	return _map_pieces[id]


static func protagonist(id: String) -> ProtagonistData:
	_load_all()
	return _protagonists[id]


static func gacha_table(id: String) -> GachaTable:
	_load_all()
	return _gacha_tables[id]


static func event(id: String) -> EventData:
	_load_all()
	return _events[id]


static func tutorial(id: String) -> TutorialData:
	_load_all()
	return _tutorials[id]


static func run_rules() -> RunRules:
	_load_all()
	return _rules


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


static func items() -> Array[ItemData]:
	_load_all()
	return _items.values()


static func encounters() -> Array[EncounterData]:
	_load_all()
	return _encounters.values()


static func map_pieces() -> Array[MapPieceData]:
	_load_all()
	return _map_pieces.values()


static func protagonists() -> Array[ProtagonistData]:
	_load_all()
	return _protagonists.values()


static func gacha_tables() -> Array[GachaTable]:
	_load_all()
	return _gacha_tables.values()


static func events() -> Array[EventData]:
	_load_all()
	return _events.values()


static func tutorials() -> Array[TutorialData]:
	_load_all()
	return _tutorials.values()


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


static func has_item(id: String) -> bool:
	_load_all()
	return _items.has(id)


static func has_encounter(id: String) -> bool:
	_load_all()
	return _encounters.has(id)


static func has_event(id: String) -> bool:
	_load_all()
	return _events.has(id)


static func has_protagonist(id: String) -> bool:
	_load_all()
	return _protagonists.has(id)


static func has_map(id: String) -> bool:
	_load_all()
	return _maps.has(id)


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
	for table: Dictionary in [
		_units, _abilities, _statuses, _passives, _ai, _maps, _items, _encounters, _map_pieces,
		_protagonists, _gacha_tables, _events, _tutorials,
	]:
		table.clear()
	_problems.clear()


static func _load_all() -> void:
	if _loaded:
		return
	_loaded = true
	for folder: String in [
		"statuses", "passives", "ai", "abilities", "units", "maps", "items", "encounters",
		"map_pieces", "protagonists", "gacha", "run",
	]:
		var path: String = ROOT + folder + "/"
		# Works in exported builds too, where files have been renamed.
		for file: String in ResourceLoader.list_directory(path):
			if file.ends_with(".tres"):
				_add(load(path + file), path + file)
	for file: String in DirAccess.get_files_at(ROOT + "events/"):
		if file.ends_with(".txt"):
			var event_id: String = file.get_basename()
			_events[event_id] = EventData.parse(event_id, FileAccess.get_file_as_string(ROOT + "events/" + file))
	for file: String in DirAccess.get_files_at(ROOT + "tutorials/"):
		if file.ends_with(".txt"):
			var tutorial_id: String = file.get_basename()
			_tutorials[tutorial_id] = TutorialData.parse(
				tutorial_id, FileAccess.get_file_as_string(ROOT + "tutorials/" + file))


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
	elif item is ItemData:
		table = _items
	elif item is EncounterData:
		table = _encounters
	elif item is MapPieceData:
		table = _map_pieces
	elif item is ProtagonistData:
		table = _protagonists
	elif item is GachaTable:
		table = _gacha_tables
	elif item is RunRules:
		_rules = item
		return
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
