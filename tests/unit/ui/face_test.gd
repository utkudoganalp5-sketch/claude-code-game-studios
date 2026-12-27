extends GdUnitTestSuite
## The lips follow the cues of a line, and every shape they can ask for exists on every head.


func test_shape_is_the_last_cue_that_began() -> void:
	var cues := [[0.0, "X"], [0.5, "D"], [0.9, "A"]]
	assert_str(SpeakingFace.shape_at(cues, 0.2)).is_equal("X")
	assert_str(SpeakingFace.shape_at(cues, 0.5)).is_equal("D")
	assert_str(SpeakingFace.shape_at(cues, 4.0)).is_equal("A")


func test_mouth_rests_without_cues() -> void:
	assert_str(SpeakingFace.shape_at([], 1.0)).is_equal("X")


func test_every_head_can_make_every_movement() -> void:
	for person: Array in CloseUp.PEOPLE.values():
		var head: Node = auto_free((load(SpeakingFace.HEADS % person[0]) as PackedScene).instantiate())
		var skin := head.find_child("Skin", true, false) as MeshInstance3D
		var able: Array[StringName] = []
		for i: int in skin.get_blend_shape_count():
			able.append(skin.mesh.get_blend_shape_name(i))
		assert_array(able).contains(SpeakingFace.MORPHS)
