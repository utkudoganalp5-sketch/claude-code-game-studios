extends GdUnitTestSuite
## The loose shadow repeats the hero's steps late, and can only be hurt while light holds it.

const STEP := 1.0 / 60.0

var _hero: Player
var _shade: ShadowSelf
var _lit: bool


func before_test() -> void:
	_lit = false
	_hero = auto_free((load("res://src/gameplay/player/player.tscn") as PackedScene).instantiate()) as Player
	add_child(_hero)
	_hero.set_physics_process(false)
	_shade = auto_free(ShadowSelf.new()) as ShadowSelf
	var rig := SilhouetteRig.new()
	rig.name = "Rig"
	_shade.add_child(rig)
	_shade.hero = _hero
	_shade.is_lit = func(_point: Vector2) -> bool: return _lit
	add_child(_shade)
	_shade.set_physics_process(false)


## The hero walks on by so many pixels a step.
func _walk(steps: int, pace: float) -> void:
	for i: int in steps:
		_hero.global_position.x += pace
		_shade._physics_process(STEP)


func test_it_stands_where_the_hero_stood_a_while_ago() -> void:
	_shade.start(ShadowSelf.Mode.FOLLOW)
	_walk(400, 2.0)
	assert_bool(_shade.visible).is_true()
	assert_float(_hero.global_position.x - _shade.global_position.x).is_equal_approx(_shade.follow_delay * 60.0 * 2.0, 6.0)


func test_a_following_shadow_never_hurts() -> void:
	_shade.start(ShadowSelf.Mode.FOLLOW)
	var health := _hero.health
	_walk(400, 0.0)
	assert_int(_hero.health).is_equal(health)


func test_a_hunting_shadow_dissolves_in_light() -> void:
	_shade.start(ShadowSelf.Mode.HUNT)
	_walk(200, 2.0)
	_lit = true
	_walk(2, 2.0)
	assert_int(_shade.mode).is_equal(ShadowSelf.Mode.AWAY)


func test_only_a_blow_in_the_light_counts_and_three_beat_it() -> void:
	var beaten := [false]
	_shade.beaten.connect(func() -> void: beaten[0] = true)
	_shade.start(ShadowSelf.Mode.DUEL)
	_walk(200, 2.0)
	_shade.strike(Vector2.ZERO)
	assert_int(_shade.hits).is_equal(0)
	for blow: int in 3:
		_lit = true
		_walk(3, 2.0)
		assert_float(_shade.held).is_greater(0.0)
		_shade.strike(Vector2.ZERO)
		_lit = false
		_walk(300, 2.0)
	assert_bool(beaten[0]).is_true()
	assert_bool(_shade.visible).is_false()
