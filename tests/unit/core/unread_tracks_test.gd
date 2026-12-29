extends GdUnitTestSuite
## After an ending, the game hints at what is left without giving it away.

const ALL: Array = ["give", "stay", "all"]


func _knowing(count: int, endings: Array) -> SaveStore:
	var save := SaveStore.new()
	for chapter: int in range(1, UnreadTracks.CHAPTERS + 1):
		for id: String in UnreadTracks.ids(chapter):
			if save.truths.size() < count:
				save.learn(id)
	save.endings.assign(endings)
	return save


func test_the_story_has_enough_tracks_for_the_third_ending() -> void:
	assert_int(_knowing(99, []).truths.size()).is_greater(ChapterWind.ENOUGH)


func test_the_parting_line_follows_what_is_known() -> void:
	assert_str(UnreadTracks.parting(_knowing(ChapterWind.ENOUGH - 1, ["give"]), ALL)).is_equal(UnreadTracks.MANY)
	assert_str(UnreadTracks.parting(_knowing(ChapterWind.ENOUGH, ["give"]), ALL)).is_equal(UnreadTracks.ONE_SET)
	assert_str(UnreadTracks.parting(_knowing(99, ["all"]), ALL)).is_equal(UnreadTracks.ANOTHER)
	assert_str(UnreadTracks.parting(_knowing(99, ["all", "give", "stay"]), ALL)).is_equal(UnreadTracks.DONE)


func test_an_understood_track_leaves_the_list() -> void:
	var save := _knowing(0, ["stay"])
	var before := UnreadTracks.left_in(save, 4)
	save.learn("queue")
	assert_int(UnreadTracks.left_in(save, 4)).is_equal(before - 1)


func test_the_last_set_counts_once_it_can_be_read() -> void:
	assert_int(UnreadTracks.left_in(_knowing(99, ["stay"]), UnreadTracks.CHAPTERS)).is_equal(1)
	assert_int(UnreadTracks.left_in(_knowing(99, ["all"]), UnreadTracks.CHAPTERS)).is_equal(0)


func test_an_ending_seen_again_becomes_the_latest() -> void:
	var save := _knowing(0, ["give", "stay"])
	save.see_ending("give")
	assert_array(save.endings).contains_exactly(["stay", "give"])
