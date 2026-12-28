extends GdUnitTestSuite
## The maker's panel: it names every checkpoint there is, and the players' game knows nothing of it.


func test_every_checkpoint_has_a_name() -> void:
	assert_int(StudioPanel.PLACES.size()).is_equal(Main.CHAPTERS.size())
	for i: int in Main.CHAPTERS.size():
		var scene: Node = auto_free(Main.CHAPTERS[i].instantiate())
		assert_int(StudioPanel.PLACES[i].size()).override_failure_message("chapter %d" % (i + 1)).is_equal(scene.get_node("Checkpoints").get_child_count())


func test_a_jump_to_the_scales_knows_enough_for_the_last_tracks() -> void:
	var save := SaveStore.new("user://studio_test.json")
	StudioPanel.prepare(save, 6, 6, true)
	assert_int(save.truths.size()).is_greater_equal(ChapterWind.ENOUGH)
	StudioPanel.prepare(save, 6, 6, false)
	assert_int(save.truths.size()).is_equal(0)
	DirAccess.remove_absolute(save.path)


func test_a_jump_leaves_the_tracks_ahead_unread() -> void:
	var save := SaveStore.new("user://studio_test.json")
	StudioPanel.prepare(save, 4, 5, true)
	assert_bool(save.readings.has("queue")).is_true()
	assert_bool(save.readings.has("name")).is_false()
	DirAccess.remove_absolute(save.path)


func test_the_players_export_leaves_the_studio_out() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	assert_str(presets.get_value("preset.0", "exclude_filter")).contains("src/studio/*")
	assert_str(presets.get_value("preset.0", "custom_features", "")).is_empty()
