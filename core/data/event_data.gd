class_name EventData
extends RefCounted
## A scene during a run, read from a text file in data/events/.
## docs/CONTENT_GUIDE.md explains the format.


## Something said, or told if there is no speaker.
class Line:
	extends RefCounted
	## A character ID, a name such as "Shopkeeper", or "".
	var speaker: String
	var text: String
	## Shown only if the speaker leads the run.
	var for_lead: bool = false


class Choice:
	extends RefCounted
	var text: String
	## Money it costs.
	var cost: int = 0
	## A character who must be able to fight for this choice to appear.
	var needs: String = ""
	## See RunResult.
	var results: PackedStringArray = []
	var lines: Array[Line] = []


var id: String
var title: String
## "event", "camp" for talks at a camp, or "join" for soldiers who offer to help.
var kind: String = "event"
var weight: int = 10
## Counted from 0. Empty means everywhere.
var areas: PackedInt32Array = []
## Characters who must be able to fight.
var needs: PackedStringArray = []
## Protagonists, by character ID. Empty means any.
var leads: PackedStringArray = []
var lines: Array[Line] = []
var choices: Array[Choice] = []
var problems: PackedStringArray = []


static func parse(event_id: String, source: String) -> EventData:
	var event := EventData.new()
	event.id = event_id
	var choice: Choice = null
	var in_header: bool = true
	var number: int = 0
	for raw: String in source.split("\n"):
		number += 1
		var line: String = raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if in_header:
			if line == "---":
				in_header = false
			else:
				event._read_header(line, number)
		elif line.begins_with("?"):
			choice = Choice.new()
			choice.text = line.substr(1).strip_edges()
			event.choices.append(choice)
		elif line.begins_with("=") or line.begins_with("cost ") or line.begins_with("needs "):
			if choice == null:
				event.problems.append("line %d: results belong to a choice" % number)
			elif line.begins_with("="):
				choice.results.append(line.substr(1).strip_edges())
			elif line.begins_with("cost "):
				choice.cost = line.substr(5).to_int()
			else:
				choice.needs = line.substr(6).strip_edges()
		else:
			(choice.lines if choice else event.lines).append(_read_line(line))
	if event.title == "":
		event.problems.append("has no title")
	if event.lines.is_empty() or event.choices.is_empty():
		event.problems.append("needs lines and at least one choice")
	return event


func _read_header(line: String, number: int) -> void:
	var key: String = line.get_slice(":", 0).strip_edges()
	var value: String = line.substr(line.find(":") + 1).strip_edges()
	match key:
		"title":
			title = value
		"kind":
			kind = value
		"weight":
			weight = value.to_int()
		"areas":
			for part: String in _list(value):
				areas.append(part.to_int() - 1)
		"needs":
			needs = _list(value)
		"leads":
			leads = _list(value)
		_:
			problems.append("line %d: \"%s\" is not known" % [number, key])


static func _list(value: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in value.split(",", false):
		result.append(part.strip_edges())
	return result


static func _read_line(source: String) -> Line:
	var line := Line.new()
	var bar: int = source.find("|")
	if bar == -1:
		line.text = source
		return line
	line.speaker = source.left(bar).strip_edges()
	line.text = source.substr(bar + 1).strip_edges()
	if line.speaker.begins_with("@"):
		line.speaker = line.speaker.substr(1)
		line.for_lead = true
	return line


## Character IDs look like "s3_hero". Other speakers are written as names.
static func is_character(speaker: String) -> bool:
	return speaker != "" and speaker == speaker.to_lower() and "_" in speaker


## Everything that can be read, for checks and translation.
func all_lines() -> Array[Line]:
	var all: Array[Line] = lines.duplicate()
	for choice: Choice in choices:
		all.append_array(choice.lines)
	return all
