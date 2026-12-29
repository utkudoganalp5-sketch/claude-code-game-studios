extends GdUnitTestSuite
## Help comes only to whoever needs it. Design: design/gdd/quiet-guidance.md.


## How often help comes within so many seconds.
func _helps(keeper: HintKeeper, seconds: float, x: float, sway: float = 0.0) -> int:
	var times := 0
	for i: int in int(seconds * 10.0):
		if keeper.tick(0.1, x - (sway if i % 40 < 20 else 0.0)):
			times += 1
	return times


func test_a_hint_waits_until_the_player_is_stuck() -> void:
	var keeper := HintKeeper.new()
	assert_bool(keeper.offer("mirror", 100.0)).is_false()
	assert_int(_helps(keeper, HintKeeper.PATIENCE - 1.0, 100.0)).is_equal(0)
	assert_int(_helps(keeper, 2.0, 100.0)).is_equal(1)
	assert_str(keeper.current()).is_equal("mirror")


func test_a_hint_is_said_again_for_as_long_as_the_player_struggles() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("shadow", 500.0)
	assert_int(_helps(keeper, 60.0, 500.0, 200.0)).is_between(3, 5)


func test_nobody_is_nagged_who_put_the_game_down() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("mirror", 100.0)
	assert_int(_helps(keeper, 200.0, 100.0)).is_equal(HintKeeper.IDLE_TURNS)


func test_who_gets_on_never_hears_a_hint() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("mirror", 100.0)
	for x: int in range(100, 1000, 60):
		assert_int(_helps(keeper, 1.0, x)).is_equal(0)
	assert_str(keeper.current()).is_empty()


func test_a_place_without_an_offered_hint_helps_too() -> void:
	var keeper := HintKeeper.new()
	assert_int(_helps(keeper, HintKeeper.PATIENCE_PLACE + 1.0, 100.0)).is_equal(1)
	assert_str(keeper.current()).is_empty()


func test_after_a_death_help_goes_on() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("slab", 100.0)
	keeper.after_death(50.0)
	assert_str(keeper.current()).is_equal("slab")
	assert_int(_helps(keeper, HintKeeper.AGAIN + 1.0, 50.0)).is_equal(1)


func test_a_rule_nobody_could_guess_is_said_at_once() -> void:
	for id: String in ["fight", "quiet", "sleepers", "through", "roll"]:
		assert_bool(HintKeeper.new().offer(id, 0.0)).override_failure_message(id).is_true()


func test_every_chapter_knows_what_helps_where() -> void:
	for n: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % n))
		assert_int((data["guide"] as Array).size()).is_greater(5)
		var last := -INF
		for entry: Dictionary in data["guide"]:
			assert_float(entry["x"]).is_greater(last)
			last = entry["x"]
			assert_bool(entry["hint"] == "" or data["hints"].get(entry["hint"], "") != "").is_true()


func test_every_hint_is_spoken() -> void:
	for n: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % n))
		for id: String in data["hints"]:
			if data["hints"][id] != "" and id != "move": # that one is about the screen, not the story
				assert_bool(ResourceLoader.exists(SoundBank.voice_path(data["hints"][id]))).override_failure_message(id).is_true()


func test_mercy_starts_after_a_few_deaths_and_leaves_the_file_alone() -> void:
	var mercy := Mercy.new()
	var tuning := SusuzTuning.new()
	var before := tuning.windup_time
	for i: int in Mercy.FROM:
		mercy.note(3)
	assert_object(mercy.soften(tuning, 3)).is_same(tuning)
	for i: int in Mercy.FULL:
		mercy.note(3)
	assert_float(mercy.ease_at(3)).is_equal(1.0)
	assert_int(mercy.spare_health(3)).is_equal(1)
	assert_float(mercy.soften(tuning, 3).windup_time).is_greater(before)
	assert_float(tuning.windup_time).is_equal(before)


func test_mercy_is_forgotten_at_the_next_checkpoint() -> void:
	var mercy := Mercy.new()
	for i: int in 9:
		mercy.note(3)
	assert_float(mercy.ease_at(4)).is_equal(0.0)
	mercy.note(4)
	assert_float(mercy.ease_at(4)).is_equal(0.0)


func test_a_blow_rolled_through_leaves_the_foe_open_longer() -> void:
	var tuning := SusuzTuning.new()
	var brain := SusuzBrain.new(tuning)
	brain.state = SusuzBrain.State.RECOVER
	brain.opening = tuning.off_balance
	brain.tick(tuning.recover_time + 0.1, false, 50.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.RECOVER)
	brain.tick(tuning.off_balance, false, 50.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.CHASE)
	assert_float(brain.opening).is_equal(0.0)


func test_every_carved_animal_lies_in_exactly_one_chapter() -> void:
	var seen: Array[String] = []
	for n: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % n))
		for entry: Dictionary in data["keepsakes"]:
			seen.append(entry["id"])
			assert_float(absf(Keepsake.outline(entry["id"])[2].x)).is_greater(5.0)
			assert_int(Geometry2D.triangulate_polygon(Keepsake.outline(entry["id"])).size()).is_greater(0)
	seen.sort()
	var all := Keepsake.ALL.duplicate()
	all.sort()
	assert_array(seen).is_equal(all)
