extends GdUnitTestSuite
## The wind hides steps only while it roars, only inside its stretch.


func _zone() -> GustZone:
	var zone: GustZone = auto_free(GustZone.new())
	zone.position = Vector2(1000, 0)
	zone.length = 500.0
	add_child(zone)
	return zone


func test_wind_is_still_in_the_calm_and_full_in_the_middle_of_a_blow() -> void:
	var zone := _zone()
	assert_float(zone.strength_at(zone.calm_time * 0.5)).is_equal(0.0)
	assert_float(zone.strength_at(zone.calm_time + zone.blow_time * 0.5)).is_equal(1.0)


func test_blow_muffles_inside_the_zone_only() -> void:
	var zone := _zone()
	zone.strength = 1.0
	assert_float(zone.hearing_at(1200.0)).is_equal(zone.muffle)
	assert_float(zone.hearing_at(900.0)).is_equal(1.0)
	zone.strength = 0.0
	assert_float(zone.hearing_at(1200.0)).is_equal(1.0)
