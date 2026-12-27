extends GdUnitTestSuite
## Sweeping sand off a trace, and the data of the chapter's traces.


func test_sweep_uncovers_the_path_only() -> void:
	var mask := SandMask.new(Vector2(200, 100), 4.0)
	mask.sweep(Vector2(20, 50), Vector2(120, 50), 20.0)
	assert_bool(mask.is_bare(Vector2(70, 50))).is_true()
	assert_bool(mask.is_bare(Vector2(180, 50))).is_false()
	assert_float(mask.bare_share([Vector2(70, 50), Vector2(180, 50)])).is_equal(0.5)


func test_cover_lays_sand_back() -> void:
	var mask := SandMask.new(Vector2(200, 100), 4.0)
	mask.sweep(Vector2(50, 50), Vector2(50, 50), 20.0)
	mask.cover(Vector2(50, 50), 20.0)
	assert_bool(mask.is_bare(Vector2(50, 50))).is_false()


func test_sweep_outside_the_patch_is_harmless() -> void:
	var mask := SandMask.new(Vector2(200, 100), 4.0)
	mask.sweep(Vector2(-90, -90), Vector2(400, 300), 30.0)
	assert_bool(mask.is_bare(Vector2(-5, 5))).is_false()


func test_chapter_traces_are_readable_and_have_a_true_answer() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_1.json"))
	for entry: Dictionary in data["traces"]:
		var trace := TraceData.from_dict(entry)
		assert_int(trace.options.size()).is_equal(3)
		assert_int(trace.correct).is_between(0, 2)
		for mark: Vector2 in trace.marks:
			assert_bool(Rect2(Vector2.ZERO, TraceReader.PATCH).has_point(mark)).is_true()
