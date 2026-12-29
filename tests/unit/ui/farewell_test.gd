extends GdUnitTestSuite
## The farewell: its words are spoken, its strokes fit the sand, and it always lets the player go.


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Farewell.DATA))


func test_what_is_said_has_a_voice() -> void:
	for line: String in [_data()["followed"], _data()["thanks"]]:
		assert_bool(ResourceLoader.exists(SoundBank.voice_path(line))).override_failure_message(line).is_true()


func test_no_stroke_is_left_out() -> void:
	for word: String in ["thanks_strokes", "studio_strokes"]:
		var strokes: Array = _data()[word]
		assert_int(SandName.from_data(strokes).strokes.size()).override_failure_message(word).is_equal(strokes.size())


func test_a_given_shadow_is_missing_from_the_sand() -> void:
	var main: Main = auto_free((load("res://src/main.tscn") as PackedScene).instantiate())
	main.save = SaveStore.new("user://farewell_test.json")
	add_child(main)
	var farewell := main.get_node("%Farewell") as Farewell
	for given: Array in [["give", false, true], ["stay", true, false], ["all", true, true]]:
		farewell._set_shadows(given[0])
		assert_bool((farewell._shadows.get_node(^"Hero") as Node2D).visible).is_equal(given[1])
		assert_bool((farewell._shadows.get_node(^"Eli") as Node2D).visible).is_equal(given[2])


func test_skipping_leads_to_the_last_card() -> void:
	var main: Main = auto_free((load("res://src/main.tscn") as PackedScene).instantiate())
	main.save = SaveStore.new("user://farewell_test.json")
	add_child(main)
	main._on_ended("stay")
	await get_tree().process_frame
	main._farewell.skip()
	for i: int in 60:
		await get_tree().process_frame
	assert_bool(main._farewell.playing).is_false()
	assert_bool(main._end.visible).is_true()
	assert_int(main._world.get_child_count()).is_equal(0)
	DirAccess.remove_absolute(main.save.path)
