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


func test_a_save_from_before_chapters_is_chapter_one() -> void:
	var save := SaveStore.new()
	save.from_dict({"version": 2, "checkpoint": 7, "readings": {"well": true}})
	assert_int(save.chapter).is_equal(1)
	assert_int(save.checkpoint).is_equal(7)


func test_the_next_chapter_starts_fresh_and_remembers_readings() -> void:
	var save := SaveStore.new()
	save.checkpoint = 7
	save.readings = {"well": true}
	save.begin_chapter(2)
	assert_int(save.checkpoint).is_equal(0)
	assert_bool(save.has_progress()).is_true()
	assert_dict(save.readings).is_equal({"well": true})


func test_truths_are_learned_once_and_survive_a_save() -> void:
	var store := SaveStore.new("user://unused.json")
	store.learn("doors")
	store.learn("doors")
	var other := SaveStore.new("user://unused.json")
	other.from_dict(store.to_dict())
	assert_array(other.truths).contains_exactly(["doors"])


func test_only_first_right_readings_keep_a_memory() -> void:
	var store := SaveStore.new("user://unused.json")
	store.readings = {"doors": true, "queue": false}
	assert_int(store.kept(["doors", "queue", "name"])).is_equal(1)


func test_keepsakes_and_sound_survive_and_junk_is_dropped() -> void:
	var save := SaveStore.new()
	save.keepsakes = ["fox_big"]
	save.muted = true
	var copy := SaveStore.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_array(copy.keepsakes).is_equal(["fox_big"])
	assert_bool(copy.muted).is_true()
	copy.from_dict({"version": SaveStore.VERSION, "keepsakes": ["dragon", 4], "endings": "x", "muted": "x"})
	assert_array(copy.keepsakes).is_empty()
	assert_array(copy.endings).is_empty()
	assert_bool(copy.muted).is_false()


func test_a_chapter_played_again_can_end_otherwise() -> void:
	var save := SaveStore.new()
	save.readings = {"bridge": false, "name": true}
	save.truths = ["bridge"]
	save.forget(["bridge"])
	assert_dict(save.readings).is_equal({"name": true})
	assert_array(save.truths).is_equal(["bridge"])
