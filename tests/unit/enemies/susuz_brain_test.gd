extends GdUnitTestSuite
## The Susuz's decisions. Design: game-concept.md, Combat.

const STEP := 0.05

var _tuning: SusuzTuning
var _brain: SusuzBrain


func before_test() -> void:
	_tuning = SusuzTuning.new()
	_brain = SusuzBrain.new(_tuning)


func _run(seconds: float, heard: bool, distance: float) -> void:
	for i: int in ceili(seconds / STEP) + 1:
		_brain.tick(STEP, heard, distance)


func test_dormant_quiet_hero_close_by_stays_dormant() -> void:
	_run(5.0, false, 10.0)
	assert_int(_brain.state).is_equal(SusuzBrain.State.DORMANT)


func test_dormant_noise_starts_search() -> void:
	_brain.tick(STEP, true, INF)
	assert_int(_brain.state).is_equal(SusuzBrain.State.SEARCH)


func test_search_nothing_found_goes_dormant_again() -> void:
	_brain.tick(STEP, true, INF)
	_run(_tuning.search_time, false, INF)
	assert_int(_brain.state).is_equal(SusuzBrain.State.DORMANT)


func test_chase_in_reach_strikes_after_windup() -> void:
	_brain.go(SusuzBrain.State.CHASE)
	_brain.tick(STEP, false, _tuning.strike_range)
	assert_int(_brain.state).is_equal(SusuzBrain.State.WINDUP)
	_run(_tuning.windup_time, false, _tuning.strike_range)
	assert_int(_brain.state).is_equal(SusuzBrain.State.STRIKE)


func test_hit_in_dark_never_hurts() -> void:
	for i: int in 10:
		assert_bool(_brain.take_hit(false)).is_false()
	assert_int(_brain.health).is_equal(_tuning.health)


func test_hits_in_light_dissolve_at_zero_health() -> void:
	for i: int in _tuning.health:
		assert_bool(_brain.take_hit(true)).is_true()
	assert_int(_brain.state).is_equal(SusuzBrain.State.DISSOLVE)
	assert_bool(_brain.take_hit(true)).is_false()


func test_dissolved_allows_no_further_move() -> void:
	_brain.go(SusuzBrain.State.DISSOLVE)
	assert_bool(_brain.go(SusuzBrain.State.CHASE)).is_false()


func test_giant_staggers_only_every_third_hit_in_light() -> void:
	var tuning: SusuzTuning = load("res://assets/data/giant_tuning.tres")
	var giant := SusuzBrain.new(tuning)
	giant.go(SusuzBrain.State.CHASE)
	for i: int in tuning.stagger_every - 1:
		assert_bool(giant.take_hit(true)).is_true()
		assert_int(giant.state).is_equal(SusuzBrain.State.CHASE)
	giant.take_hit(true)
	assert_int(giant.state).is_equal(SusuzBrain.State.STAGGER)


func _barring() -> void:
	_tuning.bars_way = true
	_brain.go(SusuzBrain.State.CHASE)


func test_awake_it_bars_the_way_until_its_arm_is_up() -> void:
	assert_bool(_brain.bars_way(true)).is_false()
	_barring()
	assert_bool(_brain.bars_way(true)).is_true()
	_brain.go(SusuzBrain.State.WINDUP)
	assert_bool(_brain.bars_way(true)).is_true()
	_run(_tuning.windup_time * _tuning.opens_at, false, 60.0)
	assert_bool(_brain.is_arm_up()).is_true()
	assert_bool(_brain.bars_way(true)).is_false()
	assert_bool(_brain.bars_way(false)).is_true()


func test_a_blow_rolled_through_makes_the_next_wound_count_twice() -> void:
	_barring()
	_brain.go(SusuzBrain.State.WINDUP)
	_brain.go(SusuzBrain.State.STRIKE)
	_brain.opening = _tuning.off_balance
	assert_bool(_brain.take_hit(false)).is_false()
	assert_bool(_brain.take_hit(true)).is_true()
	assert_int(_brain.health).is_equal(_tuning.health - _tuning.counter_wounds)
	_brain.take_hit(true)
	assert_int(_brain.health).is_equal(_tuning.health - _tuning.counter_wounds - 1)
