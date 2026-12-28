extends GdUnitTestSuite
## Each step of the picture can be switched off, and the game ships with all of them.


func after_test() -> void:
	LookSteps.step = LookSteps.ALL


func test_every_step_is_on_by_default() -> void:
	assert_int(LookSteps.step).is_equal(LookSteps.ALL)


func test_a_step_is_on_only_up_to_the_setting() -> void:
	LookSteps.step = 5
	assert_bool(LookSteps.has(5)).is_true()
	assert_bool(LookSteps.has(6)).is_false()
