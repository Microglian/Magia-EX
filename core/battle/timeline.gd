class_name Timeline
extends RefCounted
## Speed-based turn order, modelled on Honkai: Star Rail's action value.
##
## Each unit has a gauge that starts at 10,000 and runs down at a rate equal to
## her speed. Her action value (AV) is the time left until it reaches 0. The exact
## rules are in docs/CONCEPT.md, section 6.

const FULL_GAUGE: float = 10000.0
const FIRST_ROUND: float = 150.0
const ROUND: float = 100.0
## Times are rounded to this, so that saving them as text loses nothing.
const PRECISION: float = 0.0001


class Entry:
	extends RefCounted
	var id: int
	var speed: float
	var gauge: float = FULL_GAUGE
	## Lower goes first when units are tied: the player's side, then team slot.
	var rank: int
	## Above 0 when an effect brought the gauge to 0. The latest effect goes first.
	var jump: int = 0

	func action_value() -> float:
		return gauge / speed

	func copy() -> Entry:
		var result := Entry.new()
		result.id = id
		result.speed = speed
		result.gauge = gauge
		result.rank = rank
		result.jump = jump
		return result


## Total AV that has passed.
var elapsed: float = 0.0
## The unit whose turn it is, or -1.
var acting: int = -1

var _entries: Array[Entry] = []
var _extra_turns: Array[int] = []
var _on_extra_turn: bool = false
var _jumps: int = 0
## Gauge changes the acting unit made to herself, applied once her gauge refills.
var _own_shift: float = 0.0
var _own_immediate: bool = false


func copy() -> Timeline:
	var result := Timeline.new()
	result.elapsed = elapsed
	result.acting = acting
	for entry: Entry in _entries:
		result._entries.append(entry.copy())
	result._extra_turns = _extra_turns.duplicate()
	result._on_extra_turn = _on_extra_turn
	result._jumps = _jumps
	result._own_shift = _own_shift
	result._own_immediate = _own_immediate
	return result


func add(id: int, speed: float, rank: int) -> void:
	var entry := Entry.new()
	entry.id = id
	entry.speed = speed
	entry.rank = rank
	_entries.append(entry)


func remove(id: int) -> void:
	_entries = _entries.filter(func(entry: Entry) -> bool: return entry.id != id)
	_extra_turns = _extra_turns.filter(func(extra: int) -> bool: return extra != id)
	if acting == id:
		acting = -1
		_clear_own_shift()


func has(id: int) -> bool:
	return _find(id) != null


## Time left until the unit acts, or INF if it has left the battle.
func action_value(id: int) -> float:
	var entry: Entry = _find(id)
	return entry.action_value() if entry else INF


func round_number() -> int:
	return round_at(elapsed)


static func round_at(time: float) -> int:
	return 1 if time < FIRST_ROUND else 2 + floori((time - FIRST_ROUND) / ROUND)


## Passes time until the next unit acts, and returns its ID.
func start_next_turn() -> int:
	if not _extra_turns.is_empty():
		acting = _extra_turns.pop_front()
		_on_extra_turn = true
		return acting
	_on_extra_turn = false
	var next: Entry = _next_entry()
	if next == null:
		acting = -1
		return acting
	var passed: float = next.action_value()
	elapsed = snappedf(elapsed + passed, PRECISION)
	for entry: Entry in _entries:
		entry.gauge = maxf(0.0, snappedf(entry.gauge - passed * entry.speed, PRECISION))
	next.gauge = 0.0
	acting = next.id
	return acting


## Refills the acting unit's gauge. An extra turn leaves the gauge alone.
func finish_turn() -> void:
	var entry: Entry = _find(acting)
	acting = -1
	if entry and not _on_extra_turn:
		entry.gauge = FULL_GAUGE
		entry.jump = 0
	_on_extra_turn = false
	if entry:
		_shift_entry(entry, _own_shift)
		if _own_immediate:
			_jump_to_front(entry)
	_clear_own_shift()


## A speed change keeps the remaining gauge, so the AV changes in proportion.
func set_speed(id: int, speed: float) -> void:
	var entry: Entry = _find(id)
	if entry:
		entry.speed = maxf(1.0, speed)


## Brings the unit's turn closer by a fraction of a full gauge, such as 0.25.
func advance(id: int, fraction: float) -> void:
	_shift(id, -fraction * FULL_GAUGE)


## Pushes the unit's turn away by a fraction of a full gauge.
func delay(id: int, fraction: float) -> void:
	_shift(id, fraction * FULL_GAUGE)


## Makes the unit act next, however far away its turn was.
func act_immediately(id: int) -> void:
	if id == acting:
		_own_immediate = true
		return
	var entry: Entry = _find(id)
	if entry:
		_jump_to_front(entry)


## Gives a turn after the current one that does not use the gauge.
func add_extra_turn(id: int) -> void:
	if has(id):
		_extra_turns.append(id)


## The next `count` turns as {"id", "av"}, if nothing changes. The acting unit's
## current turn is not included.
func preview(count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var future: Timeline = copy()
	if future.acting != -1:
		future.finish_turn()
	while result.size() < count:
		var id: int = future.start_next_turn()
		if id == -1:
			break
		result.append({"id": id, "av": future.elapsed - elapsed})
		future.finish_turn()
	return result


func to_dict() -> Dictionary:
	var entries: Array[Dictionary] = []
	for entry: Entry in _entries:
		entries.append({
			"id": entry.id, "speed": entry.speed, "gauge": entry.gauge,
			"rank": entry.rank, "jump": entry.jump,
		})
	return {
		"elapsed": elapsed, "acting": acting, "entries": entries, "jumps": _jumps,
		"extra_turns": _extra_turns.duplicate(), "on_extra_turn": _on_extra_turn,
		"own_shift": _own_shift, "own_immediate": _own_immediate,
	}


static func from_dict(source: Dictionary) -> Timeline:
	var result := Timeline.new()
	result.elapsed = source["elapsed"]
	result.acting = source["acting"]
	result._jumps = source["jumps"]
	result._extra_turns.assign(source["extra_turns"])
	result._on_extra_turn = source["on_extra_turn"]
	result._own_shift = source["own_shift"]
	result._own_immediate = source["own_immediate"]
	for saved: Dictionary in source["entries"]:
		var entry := Entry.new()
		entry.id = saved["id"]
		entry.speed = saved["speed"]
		entry.gauge = saved["gauge"]
		entry.rank = saved["rank"]
		entry.jump = saved["jump"]
		result._entries.append(entry)
	return result


func _find(id: int) -> Entry:
	for entry: Entry in _entries:
		if entry.id == id:
			return entry
	return null


func _next_entry() -> Entry:
	var best: Entry = null
	for entry: Entry in _entries:
		if best == null or _goes_before(entry, best):
			best = entry
	return best


func _goes_before(a: Entry, b: Entry) -> bool:
	var a_value: float = a.action_value()
	var b_value: float = b.action_value()
	if not is_equal_approx(a_value, b_value):
		return a_value < b_value
	if a.jump != b.jump:
		return a.jump > b.jump
	return a.rank < b.rank


func _shift(id: int, amount: float) -> void:
	if id == acting:
		_own_shift += amount
		return
	var entry: Entry = _find(id)
	if entry:
		_shift_entry(entry, amount)


func _shift_entry(entry: Entry, amount: float) -> void:
	if amount == 0.0:
		return
	entry.gauge = maxf(0.0, snappedf(entry.gauge + amount, PRECISION))
	if amount > 0.0:
		entry.jump = 0
	elif entry.gauge == 0.0:
		_jumps += 1
		entry.jump = _jumps


func _jump_to_front(entry: Entry) -> void:
	entry.gauge = 0.0
	_jumps += 1
	entry.jump = _jumps


func _clear_own_shift() -> void:
	_own_shift = 0.0
	_own_immediate = false
