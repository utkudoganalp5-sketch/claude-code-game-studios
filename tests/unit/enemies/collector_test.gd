extends GdUnitTestSuite
## A Collector sees only what stands in the light before it.

var _lit: bool


func _collector() -> Collector:
	var collector: Collector = auto_free(Collector.new())
	collector.facing = 1.0
	collector.is_lit = func(_point: Vector2) -> bool: return _lit
	add_child(collector)
	return collector


func _target(x: float) -> Node2D:
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	target.global_position = Vector2(x, 0)
	return target


func test_sees_only_the_lit_and_only_ahead() -> void:
	var collector := _collector()
	_lit = false
	assert_bool(collector.sees(_target(200))).is_false()
	_lit = true
	assert_bool(collector.sees(_target(200))).is_true()
	assert_bool(collector.sees(_target(-200))).is_false()
	assert_bool(collector.sees(_target(collector.sight + 10.0))).is_false()


func test_takes_a_shadow_only_after_the_whole_pull() -> void:
	var collector := _collector()
	var taken: Array[Node2D] = []
	collector.took.connect(func(who: Node2D) -> void: taken.append(who))
	collector.targets = [_target(200)]
	_lit = true
	for i: int in int((collector.decoy_time - 0.5) * 60.0):
		collector._physics_process(1.0 / 60.0)
	assert_array(taken).is_empty()
	for i: int in 60:
		collector._physics_process(1.0 / 60.0)
	assert_array(taken).has_size(1)


func test_lets_go_in_the_dark() -> void:
	var collector := _collector()
	collector.targets = [_target(200)]
	_lit = true
	for i: int in 30:
		collector._physics_process(1.0 / 60.0)
	assert_object(collector.prey).is_not_null()
	_lit = false
	for i: int in 30:
		collector._physics_process(1.0 / 60.0)
	assert_object(collector.prey).is_null()
