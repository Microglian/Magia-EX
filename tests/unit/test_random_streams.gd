extends GutTest


func test_same_seed_gives_same_numbers() -> void:
	var a := RandomStreams.new(42)
	var b := RandomStreams.new(42)
	for i: int in 20:
		assert_eq(a.stream("map").randi(), b.stream("map").randi())


func test_streams_do_not_affect_each_other() -> void:
	var a := RandomStreams.new(42)
	var b := RandomStreams.new(42)
	for i: int in 5:
		a.stream("gacha").randi()
	assert_eq(a.stream("battle").randi(), b.stream("battle").randi())


func test_continues_identically_after_saving_as_json() -> void:
	var original := RandomStreams.new(7)
	original.stream("events").randi()
	var saved: String = JSON.stringify(original.to_dict())
	var data: Dictionary = JSON.parse_string(saved)
	var loaded: RandomStreams = RandomStreams.from_dict(data)
	for stream_name: String in RandomStreams.STREAMS:
		assert_eq(loaded.stream(stream_name).randi(), original.stream(stream_name).randi())
