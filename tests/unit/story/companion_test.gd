extends GdUnitTestSuite
## Eli's walk behind the hero, his lamp, and the marks where the choice is made.

const PLAYER := preload("res://src/gameplay/player/player.tscn")

var _hero: Player
var _eli: Companion


func before_test() -> void:
	_hero = auto_free(PLAYER.instantiate()) as Player
	_eli = auto_free(Companion.new()) as Companion
	add_child(_hero)
	add_child(_eli)
	_hero.set_physics_process(false)
	_eli.set_physics_process(false)
	_eli.hero = _hero
	_eli.join(Vector2.ZERO)
	_eli.following = true


func _walk(steps: int) -> void:
	for i: int in steps:
		_hero.global_position.x += 4.0
		_eli._physics_process(1.0 / 60.0)


func test_he_follows_and_stops_a_few_steps_behind() -> void:
	_walk(200)
	for i: int in 200:
		_eli._physics_process(1.0 / 60.0)
	var away := _hero.global_position.x - _eli.global_position.x
	assert_float(away).is_between(40.0, _eli.gap)


func test_he_walks_where_the_hero_walked() -> void:
	for i: int in 120: # over a hill
		_hero.global_position = Vector2(i * 4.0, -40.0 * sin(i / 60.0 * PI) if i < 60 else 0.0)
		_eli._physics_process(1.0 / 60.0)
		var x := _eli.global_position.x
		if x > 0.0 and x < 236.0:
			assert_float(_eli.global_position.y).is_equal_approx(-40.0 * sin(x / 240.0 * PI), 0.01)


func test_he_stays_when_told_to() -> void:
	_eli.following = false
	_walk(100)
	assert_float(_eli.global_position.x).is_equal(0.0)


func test_the_lamp_lights_what_is_near_and_only_when_lit() -> void:
	var lamp := auto_free(LampLight.new()) as LampLight
	lamp.width = 300.0
	add_child(lamp)
	assert_bool(lamp.contains(lamp.global_position + Vector2(140, 0))).is_true()
	assert_bool(lamp.contains(lamp.global_position + Vector2(160, 0))).is_false()
	lamp.out = true
	assert_bool(lamp.contains(lamp.global_position)).is_false()


func test_a_choice_is_made_by_staying() -> void:
	var mark := auto_free(ChoiceMark.new()) as ChoiceMark
	add_child(mark)
	mark.set_physics_process(false)
	mark.hero = _hero
	mark.open = true
	var made: Array[bool] = []
	mark.chosen.connect(func() -> void: made.append(true))
	mark.global_position = _hero.global_position + Vector2(400, 0)
	for i: int in 200:
		mark._physics_process(1.0 / 60.0)
	assert_array(made).is_empty()
