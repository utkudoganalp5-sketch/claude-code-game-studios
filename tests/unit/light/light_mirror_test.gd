extends GdUnitTestSuite
## Mirrors throw light where they aim, and one can feed the next.


func _mirror(needs_light: bool = false) -> LightMirror:
	var mirror: LightMirror = auto_free(LightMirror.new())
	mirror.aims = PackedVector2Array([Vector2(-200, 0), Vector2(400, 0)])
	mirror.pools = PackedFloat32Array([160.0, 200.0])
	mirror.needs_light = needs_light
	add_child(mirror)
	return mirror


func _settle(mirror: LightMirror) -> void:
	for i: int in 180:
		mirror._physics_process(1.0 / 60.0)


func test_a_blow_moves_the_light_and_the_last_aim_leads_back() -> void:
	var mirror := _mirror()
	assert_bool(mirror.contains(Vector2(-200, -30))).is_true()
	mirror.strike(Vector2.ZERO)
	_settle(mirror)
	assert_bool(mirror.contains(Vector2(-200, -30))).is_false()
	assert_bool(mirror.contains(Vector2(400, -30))).is_true()
	mirror.strike(Vector2.ZERO)
	assert_int(mirror.aim).is_equal(0)


func test_one_that_needs_light_is_dark_until_a_beam_rests_on_it() -> void:
	var mirror := _mirror(true)
	assert_bool(mirror.contains(Vector2(-200, -30))).is_false()
	mirror.is_lit = func(point: Vector2) -> bool: return point.is_equal_approx(LightMirror.HEAD)
	_settle(mirror)
	assert_bool(mirror.contains(Vector2(-200, -30))).is_true()


func test_restart_brings_back_the_first_aim() -> void:
	var mirror := _mirror()
	mirror.strike(Vector2.ZERO)
	_settle(mirror)
	mirror.restart()
	assert_bool(mirror.contains(Vector2(-200, -30))).is_true()
