extends GdUnitTestSuite
## Stones, gates and crusts keep their word: weight, reach, and nobody caught inside.

const STEP := 1.0 / 60.0


func _stone() -> PushStone:
	var floor_body := StaticBody2D.new()
	var plate := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(4000, 40)
	plate.shape = box
	plate.position.y = 20.0
	floor_body.add_child(plate)
	add_child(auto_free(floor_body))
	var stone: PushStone = auto_free(PushStone.new())
	stone.reach = Vector2(50, 200)
	var shape := CollisionShape2D.new()
	var block := RectangleShape2D.new()
	block.size = stone.size
	shape.shape = block
	shape.position.y = -stone.size.y * 0.5
	stone.add_child(shape)
	add_child(stone)
	return stone


func _lean(stone: PushStone, way: float, steps: int) -> void:
	for i: int in steps:
		stone.shove(way)
		stone._physics_process(STEP)


func test_stone_needs_a_moment_then_gathers_way() -> void:
	var stone := _stone()
	await await_millis(60)
	_lean(stone, 1.0, 6)
	assert_float(absf(stone.velocity.x)).is_less(1.0)
	_lean(stone, 1.0, 12)
	var early := stone.velocity.x
	_lean(stone, 1.0, 40)
	assert_float(stone.velocity.x).is_greater(early)


func test_stone_stops_at_the_end_of_its_reach_and_comes_home() -> void:
	var stone := _stone()
	await await_millis(60)
	_lean(stone, 1.0, 520)
	assert_float(stone.position.x).is_equal_approx(200.0, 0.5)
	_lean(stone, -1.0, 760)
	assert_float(stone.position.x).is_equal_approx(-50.0, 0.5)
	stone.reset()
	assert_float(stone.position.x).is_equal(0.0)


func test_held_stone_does_not_move() -> void:
	var stone := _stone()
	await await_millis(60)
	stone.held = true
	_lean(stone, 1.0, 60)
	assert_float(stone.position.x).is_equal_approx(0.0, 0.1)


func test_only_hands_on_the_stone_count() -> void:
	var stone := _stone()
	assert_bool(stone.is_leaned_on(Vector2(-61, 0), 1.0)).is_true()
	assert_bool(stone.is_leaned_on(Vector2(-61, 0), -1.0)).is_false()
	assert_bool(stone.is_leaned_on(Vector2(-90, 0), 1.0)).is_false()
	assert_bool(stone.is_leaned_on(Vector2(0, -92), 1.0)).is_false()


func test_mirror_finishes_its_turn_before_the_next() -> void:
	var mirror: LightMirror = auto_free(LightMirror.new())
	mirror.aims = PackedVector2Array([Vector2(300, 0), Vector2(-300, 0), Vector2(600, 0)])
	mirror.pools = PackedFloat32Array([200.0, 200.0, 200.0])
	add_child(mirror)
	mirror.strike(Vector2.ZERO)
	mirror.strike(Vector2.ZERO)
	assert_int(mirror.aim).is_equal(1)


func test_every_speaker_finds_a_name_or_none() -> void:
	for chapter: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % chapter))
		for scene: Array in data["cutscenes"].values():
			for step: Dictionary in scene:
				if step["do"] == "say" and step.has("who") and step["who"] not in ["whisper", "narrator"]:
					assert_bool(Hud.SPEAKERS.has(step["who"])).is_true()
