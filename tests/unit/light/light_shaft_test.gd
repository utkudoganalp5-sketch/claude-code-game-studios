extends GdUnitTestSuite
## Light decides where sand is solid, so its edges matter.


func _shaft() -> LightShaft:
	var shaft: LightShaft = auto_free(LightShaft.new())
	shaft.width = 200.0
	shaft.slant = 100.0
	add_child(shaft)
	return shaft


func test_contains_follows_the_slant() -> void:
	var shaft := _shaft()
	assert_bool(shaft.contains(Vector2(90, 0))).is_true()
	assert_bool(shaft.contains(Vector2(110, 0))).is_false()
	assert_bool(shaft.contains(Vector2(-150, -700))).is_true()
	assert_bool(shaft.contains(Vector2(90, -700))).is_false()


func test_sweep_goes_out_and_comes_back() -> void:
	var shaft := _shaft()
	shaft.sweep = 400.0
	shaft.sweep_period = 8.0
	assert_float(shaft.offset_at(0.0)).is_equal_approx(0.0, 0.01)
	assert_float(shaft.offset_at(4.0)).is_equal_approx(400.0, 0.01)
	assert_float(shaft.offset_at(8.0)).is_equal_approx(0.0, 0.01)


func test_wrong_reading_leaves_a_hole_in_the_middle_of_the_bridge() -> void:
	var bridge: SandBridge = auto_free(SandBridge.new())
	add_child(bridge)
	bridge.wake(false)
	assert_bool(bridge.is_false_plank(bridge.plank_count() / 2)).is_true()
	assert_bool(bridge.is_false_plank(0)).is_false()
	bridge.wake(true)
	assert_bool(bridge.is_false_plank(bridge.plank_count() / 2)).is_false()
