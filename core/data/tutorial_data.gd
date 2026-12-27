class_name TutorialData
extends RefCounted
## The tutorial run, read from a text file in data/tutorials/: its route, its fixed
## rewards, and what is explained at each point. docs/CONTENT_GUIDE.md explains the format.

## What finishes a step. NEXT is a button. The others wait for the player to do it.
const TASKS: PackedStringArray = [
	"next", "move", "ability", "wait", "inspect", "open", "equip", "buy", "recruit", "leave",
]
const SCREENS: PackedStringArray = ["team", "gacha"]


## One place on the route.
class Stop:
	extends RefCounted
	var step: int
	var lane: int
	var place: RunMap.Place
	## The encounter or event found there, or "".
	var content: String


## One thing that is explained, and what the player does about it.
class Step:
	extends RefCounted
	var speaker: String
	var text: String
	## What to do, in plain words. Shown below what is said.
	var instruction: String = ""
	var task: String = "next"
	## "move": the cell. "ability": its ID. "inspect": a unit. "open": a screen.
	## "recruit": a unit.
	var cell: Vector3i
	var wanted: String = ""
	## "ability" only: the unit to aim at, or "" for any.
	var target: String = ""
	## Waits until it is this character's turn.
	var turn: String = ""
	## Waits until an enemy has marked cells for a coming attack.
	var on_warning: bool = false
	## What to point at, for steps where the task does not already say it.
	var point: String = ""
	## The player may do other things as well.
	var is_free: bool = false


var id: String
var lead: String
var team: PackedStringArray = []
var tickets: int = 0
var money: int = 0
var stops: Array[Stop] = []
## What the gacha gives, in order: item and unit IDs.
var pulls: PackedStringArray = []
## Items sold in the shop.
var shop: PackedStringArray = []
## Encounter ID to the items offered after it.
var rewards: Dictionary[String, PackedStringArray] = {}
## The gacha opens after this many won battles.
var gacha_after: int = 0
## Steps for each point in the run, such as "battle tutorial_walk" or "camp".
var sections: Dictionary[String, Array] = {}
var problems: PackedStringArray = []


static func parse(tutorial_id: String, source: String) -> TutorialData:
	var data := TutorialData.new()
	data.id = tutorial_id
	var in_header: bool = true
	var section: String = ""
	var step: Step = null
	var number: int = 0
	for raw: String in source.split("\n"):
		number += 1
		var line: String = raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var problem: String = ""
		if in_header:
			if line == "---":
				in_header = false
			else:
				problem = data._read_header(line)
		elif line.begins_with("[") and line.ends_with("]"):
			section = line.substr(1, line.length() - 2)
			if data.sections.has(section):
				problem = "the part \"%s\" appears twice" % section
			data.sections[section] = []
			step = null
		elif "|" in line:
			step = Step.new()
			step.speaker = line.get_slice("|", 0).strip_edges()
			step.text = line.substr(line.find("|") + 1).strip_edges()
			if section == "":
				problem = "this belongs to no part"
			else:
				data.sections[section].append(step)
		elif step == null:
			problem = "this belongs to no line"
		else:
			problem = _read_detail(step, line)
		if problem != "":
			data.problems.append("line %d: %s" % [number, problem])
	return data


func _read_header(line: String) -> String:
	var key: String = line.get_slice(":", 0).strip_edges()
	var value: String = line.substr(line.find(":") + 1).strip_edges()
	match key.get_slice(" ", 0):
		"lead":
			lead = value
		"team":
			team = _list(value)
		"tickets":
			tickets = value.to_int()
		"money":
			money = value.to_int()
		"pulls":
			pulls.append_array(_list(value))
		"shop":
			shop = _list(value)
		"gacha_after":
			gacha_after = value.to_int()
		"reward":
			rewards[key.get_slice(" ", 1)] = _list(value)
		"stop":
			var parts: PackedStringArray = value.split(" ", false)
			var place: String = parts[2].to_upper() if parts.size() > 2 else ""
			if not RunMap.Place.has(place):
				return "a stop needs a step, a lane and a kind of place"
			var stop := Stop.new()
			stop.step = parts[0].to_int()
			stop.lane = parts[1].to_int()
			stop.place = RunMap.Place[place]
			stop.content = parts[3] if parts.size() > 3 else ""
			stops.append(stop)
		_:
			return "\"%s\" is not known" % key
	return ""


static func _read_detail(step: Step, line: String) -> String:
	var words: PackedStringArray = line.split(" ", false)
	match words[0]:
		">":
			step.instruction = line.substr(1).strip_edges()
		"turn":
			step.turn = words[1]
		"warning":
			step.on_warning = true
		"free":
			step.is_free = true
		"point":
			step.point = line.substr(5).strip_edges()
		"do":
			step.task = words[1]
			match step.task:
				"move":
					if words.size() != 5:
						return "a move needs three numbers"
					step.cell = Vector3i(words[2].to_int(), words[3].to_int(), words[4].to_int())
				"ability", "inspect", "open", "recruit":
					if words.size() < 3:
						return "\"%s\" needs an ID" % step.task
					step.wanted = words[2]
					step.target = words[3] if words.size() > 3 else ""
				_:
					if step.task not in TASKS:
						return "\"%s\" is not a task" % step.task
		_:
			return "\"%s\" is not known" % words[0]
	return ""


static func _list(value: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in value.split(",", false):
		result.append(part.strip_edges())
	return result


## The steps of one part of the run. Empty if nothing is explained there.
func steps(section: String) -> Array[Step]:
	var result: Array[Step] = []
	result.assign(sections.get(section, []) as Array)
	return result


func stop_content(node: int) -> String:
	return stops[node].content


## The whole route. Every stop leads to all stops of the next step.
func build_map() -> RunMap:
	var map := RunMap.new()
	for stop: Stop in stops:
		map.add(stop.step, stop.lane, stop.place)
	for from: int in stops.size():
		for to: int in stops.size():
			if stops[to].step == stops[from].step + 1:
				map.connect_nodes(from, to)
	return map
