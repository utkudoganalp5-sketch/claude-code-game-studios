extends GdUnitTestSuite
## Tracks read by the order they were made in.


func _ordered() -> Array[TraceData]:
	var found: Array[TraceData] = []
	for n: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % n))
		for entry: Dictionary in data["traces"]:
			var trace := TraceData.from_dict(entry)
			if not trace.order.is_empty():
				found.append(trace)
	return found


func test_only_one_order_is_right() -> void:
	var trace: TraceData = _ordered()[0]
	assert_int(trace.judge([0, 1, 2])).is_equal(trace.correct)
	for given: Array in [[1, 0, 2, 1], [1, 2, 0, 1], [2, 1, 0, 1], [0, 2, 1, 2], [2, 0, 1, 2]]:
		var picked: Array[int] = [given[0], given[1], given[2]]
		assert_int(trace.judge(picked)).is_equal(given[3])


func test_each_can_be_tapped_and_is_answered() -> void:
	assert_int(_ordered().size()).is_equal(5)
	for trace: TraceData in _ordered():
		assert_int(trace.against.size()).is_equal(3)
		for i: int in trace.order.size():
			assert_bool(trace.marks.has(trace.order[i])).override_failure_message(trace.id).is_true()
			for k: int in i:
				assert_float(trace.order[i].distance_to(trace.order[k])).override_failure_message(trace.id).is_greater(60.0)


func test_a_tap_numbers_and_a_second_takes_it_back() -> void:
	var main: Main = auto_free((load("res://src/main.tscn") as PackedScene).instantiate())
	main.save = SaveStore.new("user://order_test.json")
	add_child(main)
	var reader := main._reader
	var trace: TraceData = _ordered()[0]
	reader.open(trace, main.save, [trace.id])
	reader.pick(trace.order[2])
	reader.pick(trace.order[0])
	var two := reader._picked.duplicate()
	reader.pick(trace.order[2])
	var none := reader._picked.duplicate()
	for i: int in 3:
		reader.pick(trace.order[i] + Vector2(12, -9))
	var button := reader._options.get_child(0) as Button
	var ready := not button.disabled
	get_tree().paused = false
	assert_array(two).is_equal([2, 0])
	assert_array(none).is_empty()
	assert_bool(ready).is_true()
	assert_int(trace.judge(reader._picked)).is_equal(trace.correct)
