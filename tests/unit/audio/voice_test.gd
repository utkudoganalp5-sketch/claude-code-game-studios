extends GdUnitTestSuite
## Every spoken line of the story has its recording, and every trace a right answer.

const CHAPTERS := ["res://assets/data/chapter_1.json", "res://assets/data/chapter_2.json", "res://assets/data/chapter_3.json", "res://assets/data/chapter_4.json", "res://assets/data/chapter_5.json", "res://assets/data/chapter_6.json"]


func _data(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func test_every_line_has_a_voice() -> void:
	var silent: Array[String] = []
	for path: String in CHAPTERS:
		for scene: Array in _data(path)["cutscenes"].values():
			for step: Dictionary in scene:
				if step["do"] == "say" and not ResourceLoader.exists(SoundBank.voice_path(step["text"])):
					silent.append(step["text"])
		for aside: Dictionary in _data(path).get("barks", []):
			if not ResourceLoader.exists(SoundBank.voice_path(aside["text"])):
				silent.append(aside["text"])
	assert_array(silent).is_empty()


func test_every_trace_has_three_answers_and_one_is_right() -> void:
	for path: String in CHAPTERS:
		for trace: Dictionary in _data(path)["traces"]:
			assert_array(trace["options"]).has_size(3)
			assert_int(int(trace["correct"])).is_between(0, 2)


func test_every_trace_explains_itself_whatever_the_answer() -> void:
	for path: String in CHAPTERS:
		for entry: Dictionary in _data(path)["traces"]:
			var trace := TraceData.from_dict(entry)
			assert_str(trace.truth).override_failure_message(trace.id).is_not_empty()
			assert_str(trace.gain).override_failure_message(trace.id).is_not_empty()
			assert_int(trace.clues.size()).is_greater_equal(2)
			for clue: Array in trace.clues:
				assert_bool(Rect2(Vector2.ZERO, TraceReader.PATCH).has_point(Vector2(clue[0], clue[1]))).is_true()
			for i: int in 3:
				if i != trace.correct:
					assert_str(trace.against[i]).override_failure_message(trace.id).is_not_empty()


func test_every_trace_has_its_drawing() -> void:
	var painter := FileAccess.get_file_as_string("res://src/gameplay/traces/trace_painter.gd")
	for path: String in CHAPTERS:
		for entry: Dictionary in _data(path)["traces"]:
			assert_str(painter).contains('"%s":' % entry["id"])


func test_every_chapter_tells_what_to_do() -> void:
	for path: String in CHAPTERS:
		var goals: Array = _data(path)["goals"]
		assert_array(goals).is_not_empty()
		for i: int in range(1, goals.size()):
			assert_float(float(goals[i]["x"])).is_greater(float(goals[i - 1]["x"]))


func test_every_sound_the_bank_names_exists() -> void:
	for cue: StringName in SoundBank.CUES:
		var file := String(cue) if SoundBank.CUES[cue] == 0 else "%s_%d" % [cue, SoundBank.CUES[cue]]
		assert_bool(ResourceLoader.exists(SoundBank.SFX % file)).is_true()
	for cue: StringName in SoundBank.LOOP_NAMES:
		assert_bool(ResourceLoader.exists(SoundBank.LOOPS % cue)).is_true()


func test_every_face_that_speaks_has_its_mouth_shapes() -> void:
	var lips: Dictionary = _data(CloseUp.LIPS)
	for path: String in CHAPTERS:
		for scene: Array in _data(path)["cutscenes"].values():
			for step: Dictionary in scene:
				if step["do"] == "say" and CloseUp.PEOPLE.has(step.get("who", "")):
					assert_array(lips.get(step["text"].md5_text().left(10), [])).override_failure_message(step["text"]).is_not_empty()


func test_moods_in_the_story_are_known() -> void:
	for path: String in CHAPTERS:
		for scene: Array in _data(path)["cutscenes"].values():
			for step: Dictionary in scene:
				if step["do"] == "say" and step.has("mood"):
					assert_bool(CloseUp.MOODS.has(step["mood"])).is_true()
