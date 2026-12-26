class_name RandomStreams
extends RefCounted
## Seeded randomness for one run.
##
## Each part of the game draws from its own stream, so that, for example, an
## extra gacha pull never changes the next battle. Positions can be saved.

const STREAMS: PackedStringArray = ["map", "battle", "gacha", "events"]

var run_seed: int = 0
var _streams: Dictionary[String, RandomNumberGenerator] = {}


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value
	for stream_name: String in STREAMS:
		var generator := RandomNumberGenerator.new()
		generator.seed = hash("%d/%s" % [seed_value, stream_name])
		_streams[stream_name] = generator


func stream(stream_name: String) -> RandomNumberGenerator:
	return _streams[stream_name]


func to_dict() -> Dictionary:
	# Positions are 64-bit, and JSON numbers are not, so they are kept as text.
	var positions: Dictionary = {}
	for stream_name: String in _streams:
		positions[stream_name] = str(_streams[stream_name].state)
	return {"seed": str(run_seed), "positions": positions}


static func from_dict(source: Dictionary) -> RandomStreams:
	var seed_text: String = source["seed"]
	var result := RandomStreams.new(seed_text.to_int())
	var positions: Dictionary = source["positions"]
	for stream_name: String in positions:
		var position: String = positions[stream_name]
		result._streams[stream_name].state = position.to_int()
	return result
