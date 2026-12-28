extends GdUnitTestSuite
## Chapter 4: shelter from the great wind, the wind shutters, and the storm that follows.


func test_shelter_lies_on_the_lee_side_only() -> void:
	var wind := auto_free(GreatWind.new()) as GreatWind
	add_child(wind)
	wind.walls = PackedFloat32Array([500.0])
	assert_bool(wind.shelters(420.0)).is_true()
	assert_bool(wind.shelters(560.0)).is_false()
	assert_bool(wind.shelters(500.0 - wind.lee - 1.0)).is_false()


func test_a_shutter_lifts_only_while_open_and_over_its_shaft() -> void:
	var shutter := auto_free(WindShutter.new()) as WindShutter
	add_child(shutter)
	var over := Vector2(shutter.shaft_x, -60.0)
	assert_bool(shutter.lifts(over)).is_false()
	shutter.openness = 1.0
	assert_bool(shutter.lifts(over)).is_true()
	assert_bool(shutter.lifts(Vector2(shutter.shaft_x + shutter.shaft_width, -60.0))).is_false()
	assert_bool(shutter.lifts(Vector2(shutter.shaft_x, -shutter.lift_height - 10.0))).is_false()
