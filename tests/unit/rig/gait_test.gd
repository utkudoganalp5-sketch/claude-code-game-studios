extends GdUnitTestSuite
## The walk: a planted foot stays where it is while the body passes over it.


func _rig(stride: float) -> SilhouetteRig:
	var rig := auto_free(SilhouetteRig.new()) as SilhouetteRig
	add_child(rig)
	rig.stride = stride
	return rig


func test_a_planted_foot_does_not_slide() -> void:
	for stride: float in [0.4, 1.0]:
		var rig := _rig(stride)
		var body := 0.0
		var first := INF
		rig.phase = 0.0
		while rig.phase / TAU < 0.2:
			var foot := rig.step_at(rig.phase / TAU)
			if first == INF:
				first = body + foot.x * rig.height_scale()
			assert_float(body + foot.x * rig.height_scale()).is_equal_approx(first, 1.0)
			rig.advance(2.0)
			body += 2.0


func test_a_foot_lifts_only_when_it_swings() -> void:
	var rig := _rig(1.0)
	assert_float(rig.step_at(0.1).y).is_equal(0.0)
	assert_float(rig.step_at(0.75).y).is_less(-8.0)


func test_the_step_closes_without_a_jump() -> void:
	var rig := _rig(0.7)
	assert_float(rig.step_at(0.9999).x).is_equal_approx(rig.step_at(0.0).x, 1.5)


func test_the_planted_leg_is_almost_straight_and_never_overstretched() -> void:
	for stride: float in [0.45, 0.53, 0.8, 1.0]:
		var rig := _rig(stride)
		var longest := 0.0
		for i: int in 60:
			rig.phase = TAU * i / 60.0
			var ankle := rig._ankle(rig._foot(0), SilhouetteRig.SOLE)
			if i / 60.0 < rig._duty():
				var leg := Vector2(2.0, -rig.hip_height(0.0)).distance_to(ankle)
				longest = maxf(longest, leg)
				assert_float(leg).is_less(SilhouetteRig.BONE * 2.0 + 1.5) # a hair more only lifts the heel
				assert_float(leg).is_greater(SilhouetteRig.STRETCH * 0.84)
		assert_float(longest).is_greater(SilhouetteRig.STRETCH * 0.97)


func test_the_hips_never_jump() -> void:
	for stride: float in [0.45, 0.53, 0.8, 1.0]:
		var rig := _rig(stride)
		rig.phase = 0.0
		var before := rig.hip_height(0.0)
		for i: int in 60:
			rig.phase = TAU * (i + 1) / 60.0
			assert_float(absf(rig.hip_height(0.0) - before)).is_less(1.0)
			before = rig.hip_height(0.0)
