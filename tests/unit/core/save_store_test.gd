extends GdUnitTestSuite
## A save must survive a round trip, and a broken one must not break the game.


func test_round_trip_keeps_progress() -> void:
	var save := SaveStore.new()
	save.checkpoint = 3
	save.readings = {"bridge": true, "bedside": false}
	var copy := SaveStore.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(copy.checkpoint).is_equal(3)
	assert_dict(copy.readings).is_equal({"bridge": true, "bedside": false})


func test_broken_data_gives_a_clean_save() -> void:
	for broken: Variant in [null, 5, "x", {}, {"version": 99, "checkpoint": 4}, {"version": 1, "checkpoint": 4}]:
		var save := SaveStore.new()
		save.checkpoint = 2
		save.from_dict(broken)
		assert_bool(save.has_progress()).is_false()


func test_negative_checkpoint_is_the_start() -> void:
	var save := SaveStore.new()
	save.from_dict({"version": SaveStore.VERSION, "checkpoint": -4})
	assert_int(save.checkpoint).is_equal(0)
