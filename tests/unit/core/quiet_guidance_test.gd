extends GdUnitTestSuite
## Help comes only to whoever needs it. Design: design/gdd/quiet-guidance.md.


func _wait(keeper: HintKeeper, seconds: float, x: float) -> String:
	for i: int in int(seconds * 10.0):
		var said := keeper.tick(0.1, x)
		if said != "":
			return said
	return ""


func test_a_hint_waits_until_the_player_is_stuck() -> void:
	var keeper := HintKeeper.new()
	assert_str(keeper.offer("mirror", 100.0)).is_empty()
	assert_str(_wait(keeper, HintKeeper.PATIENCE - 1.0, 100.0)).is_empty()
	assert_str(_wait(keeper, 2.0, 100.0)).is_equal("mirror")
	assert_str(_wait(keeper, 30.0, 100.0)).is_empty()


func test_who_gets_on_never_sees_the_hint() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("mirror", 100.0)
	for x: int in range(100, 1000, 60):
		assert_str(_wait(keeper, 1.0, x)).is_empty()
	assert_str(_wait(keeper, 30.0, 1000.0)).is_empty()


func test_a_death_brings_the_hint_and_repeats_it() -> void:
	var keeper := HintKeeper.new()
	keeper.offer("slab", 100.0)
	assert_str(keeper.after_death(50.0)).is_equal("slab")
	assert_str(keeper.after_death(50.0)).is_equal("slab")


func test_a_rule_nobody_could_guess_is_said_at_once() -> void:
	assert_str(HintKeeper.new().offer("fight", 0.0)).is_equal("fight")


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
