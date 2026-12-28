extends GdUnitTestSuite
## The steps that put actors, music and the evening into a scene.

const PLAYER := preload("res://src/gameplay/player/player.tscn")

var _scene: CutscenePlayer
var _hero: Player


func before_test() -> void:
	var stage := auto_free(Node2D.new()) as Node2D
	add_child(stage)
	_hero = PLAYER.instantiate()
	stage.add_child(_hero)
	_scene = CutscenePlayer.new()
	_scene.player = _hero
	_scene.ghost = SilhouetteRig.new()
	_scene.other = SilhouetteRig.new()
	_scene.camera = FollowCamera.new()
	for node: Node in [_scene.ghost, _scene.other, _scene.camera, _scene]:
		stage.add_child(node)


func test_an_actor_is_made_once_and_stands_where_told() -> void:
	await _scene._run({"do": "actor", "id": "eli", "x": 400.0, "facing": -1.0})
	var eli := _scene.cast["eli"]
	assert_float(eli.global_position.x).is_equal(400.0)
	assert_float(eli.facing).is_equal(-1.0)
	assert_int(eli.kind).is_equal(SilhouetteRig.Kind.KEREM)
	await _scene._run({"do": "actor", "id": "eli", "x": 500.0})
	assert_object(_scene.cast["eli"]).is_same(eli)
	assert_float(eli.global_position.x).is_equal(500.0)


func test_a_chapters_own_figure_plays_its_part() -> void:
	var own := auto_free(SilhouetteRig.new()) as SilhouetteRig
	add_child(own)
	_scene.cast["eli"] = own
	await _scene._run({"do": "actor", "id": "eli", "x": 120.0})
	assert_float(own.global_position.x).is_equal(120.0)


func test_music_of_a_scene_stays_until_it_is_ended() -> void:
	await _scene._run({"do": "music", "name": "theme"})
	assert_str(String(_scene.score)).is_equal("theme")
	await _scene._run({"do": "music", "name": "none"})
	assert_bool(_scene.score.is_empty()).is_true()


func test_the_sky_is_held_for_the_scene() -> void:
	assert_float(_scene.mood_held).is_less(0.0)
	await _scene._run({"do": "sky", "mood": 0.4})
	assert_float(_scene.mood_held).is_equal_approx(0.4, 0.001)


func test_the_hero_can_be_put_somewhere_else() -> void:
	await _scene._run({"do": "place", "x": 900.0, "facing": -1.0})
	assert_float(_hero.global_position.x).is_equal(900.0)


func test_every_step_of_the_story_is_known() -> void:
	var known: Array[String] = []
	var source := FileAccess.get_file_as_string("res://src/gameplay/story/cutscene_player.gd")
	for hit: RegExMatch in RegEx.create_from_string('(?m)^\\t\\t"([a-z_", ]+)":$').search_all(source):
		for id: String in hit.get_string(1).split('", "'):
			known.append(id)
	for number: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % number))
		for scene: String in data["cutscenes"]:
			for step: Dictionary in data["cutscenes"][scene]:
				assert_array(known).override_failure_message("%s in %s" % [step["do"], scene]).contains([step["do"]])


func test_every_sound_and_tune_a_scene_calls_for_exists() -> void:
	for number: int in range(1, 7):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_%d.json" % number))
		for scene: String in data["cutscenes"]:
			for step: Dictionary in data["cutscenes"][scene]:
				if step["do"] == "cue":
					assert_bool(step.has("name")).override_failure_message(scene).is_true()
				if step["do"] == "music" and step["name"] != "none":
					assert_bool(StringName(step["name"]) in SoundBank.LOOP_NAMES).is_true()
