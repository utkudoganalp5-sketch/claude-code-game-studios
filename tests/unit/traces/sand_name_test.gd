extends GdUnitTestSuite
## The player's name in the sand: written, kept in the save, rubbed out.


func _line() -> SandName:
	var name := SandName.new()
	name.start(Vector2(100, 200))
	for x: int in range(110, 401, 10):
		name.go(Vector2(x, 200))
	return name


func test_a_dot_is_no_name_and_a_line_is() -> void:
	var dot := SandName.new()
	dot.start(Vector2(50, 50))
	assert_bool(dot.is_written()).is_false()
	assert_bool(_line().is_written()).is_true()


func test_the_name_comes_back_from_the_save() -> void:
	var save := SaveStore.new("user://none.json")
	save.written = _line().to_data()
	var other := SaveStore.new("user://none.json")
	other.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_float(SandName.of(other).ink()).is_equal(_line().ink())


func test_a_broken_name_in_the_save_is_left_out() -> void:
	assert_int(SandName.from_data("x").points()).is_equal(0)
	assert_int(SandName.from_data([null, ["a", 2], [5, 5, 9999, -4]]).points()).is_equal(2)


func test_nobody_still_leaves_a_word() -> void:
	assert_bool(SandName.of(SaveStore.new("user://none.json")).is_written()).is_true()


func test_rubbing_the_middle_parts_a_line_and_rubbing_it_all_leaves_nothing() -> void:
	var name := _line()
	name.rub(Vector2(250, 200), 30.0)
	assert_int(name.strokes.size()).is_equal(2)
	name.rub(Vector2(250, 200), 400.0)
	assert_float(name.ink()).is_equal(0.0)


func test_a_fitted_name_stays_in_its_box() -> void:
	var box := Rect2(10, 10, 120, 40)
	for line: PackedVector2Array in SandName.from_data(SandName.NOBODY).fitted(box):
		for point: Vector2 in line:
			assert_bool(box.grow(0.5).has_point(point)).is_true()
