extends GdUnitTestSuite
## The Digger: blind, called by noise, open only while it is out of the sand.

var _tuning: SusuzTuning = preload("res://assets/data/digger_tuning.tres")


func _brain(to: Array[SusuzBrain.State]) -> DiggerBrain:
	var brain := DiggerBrain.new(_tuning)
	for state: SusuzBrain.State in to:
		assert_bool(brain.go(state)).is_true()
	return brain


func test_silence_leaves_it_asleep() -> void:
	var brain := _brain([])
	for i: int in 600:
		brain.tick(0.1, false, 0.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.DORMANT)


func test_it_comes_to_a_noise_and_bursts_out() -> void:
	var brain := _brain([])
	brain.tick(0.1, true, 300.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.SEARCH)
	brain.tick(0.1, false, 5.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.WINDUP)
	assert_bool(brain.is_out()).is_false()
	brain.tick(_tuning.windup_time, false, 5.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.STRIKE)
	assert_bool(brain.is_out()).is_true()


func test_it_gives_up_when_the_steps_stop() -> void:
	var brain := _brain([SusuzBrain.State.SEARCH])
	brain.tick(_tuning.search_time, false, 300.0)
	assert_int(brain.state).is_equal(SusuzBrain.State.DORMANT)


func test_a_blow_reaches_it_only_out_of_the_sand_and_in_the_light() -> void:
	var under := _brain([SusuzBrain.State.SEARCH])
	assert_bool(under.take_hit(true)).is_false()
	var out := _brain([SusuzBrain.State.SEARCH, SusuzBrain.State.CHASE, SusuzBrain.State.WINDUP, SusuzBrain.State.STRIKE, SusuzBrain.State.RECOVER])
	assert_bool(out.take_hit(false)).is_false()
	for i: int in _tuning.health:
		assert_bool(out.take_hit(true)).is_true()
	assert_int(out.state).is_equal(SusuzBrain.State.DISSOLVE)


func test_it_sinks_again() -> void:
	var brain := _brain([SusuzBrain.State.SEARCH, SusuzBrain.State.CHASE, SusuzBrain.State.WINDUP, SusuzBrain.State.STRIKE, SusuzBrain.State.RECOVER])
	brain.tick(_tuning.recover_time, false, 500.0)
	assert_bool(brain.is_out()).is_false()
