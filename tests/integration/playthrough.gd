extends SceneTree
## A robot that plays chapter 1 from the title to the end card through the input actions a
## player uses. Proves it can be finished. Exit code 0 when it reached the end.
## Run: godot --fixed-fps 60 -s res://tests/integration/playthrough.gd -- [wrong] [shots=<dir>]

const LIMIT := 60 * 420

var main: Main
var wrong: bool = false
var shots: String = ""
var frames: int = 0
var deaths: int = 0
var _taken: Dictionary[String, bool] = {}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		wrong = wrong or arg == "wrong"
		if arg.begins_with("shots="):
			shots = arg.trim_prefix("shots=")
	# Only shots are drawn, which is far faster. Needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	_play()


func _play() -> void:
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.save.path = "user://robot_save.json"
	await _frames(20)
	await _shot("00-title")
	main.start(true)
	main.chapter.died.connect(func() -> void:
		deaths += 1
		print("died at x=%d" % main.chapter.player.global_position.x))
	main.chapter.checkpoint_reached.connect(func(i: int) -> void: print("checkpoint %d after %.1f s" % [i, frames / 60.0]))
	await _frames(240)
	await _shot("01-opening")
	while not main._end.visible and frames < LIMIT:
		await _step()
	await _frames(30)
	await _shot("09-end")
	var done := main._end.visible
	print("finished=%s time=%.0fs deaths=%d memory=\"%s\"" % [done, frames / 60.0, deaths, main.get_node("%Memory").text])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://robot_save.json"))
	quit(0 if done else 1)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame
		frames += 1


func _shot(id: String) -> void:
	if shots.is_empty() or _taken.has(id):
		return
	_taken[id] = true
	RenderingServer.render_loop_enabled = true
	await _frames(5)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, id])
	RenderingServer.render_loop_enabled = false


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)


func _go(way: float) -> void:
	Input.action_press(&"move_right", way) if way > 0.0 else Input.action_release(&"move_right")
	Input.action_press(&"move_left", -way) if way < 0.0 else Input.action_release(&"move_left")


func _foe_near(reach: float) -> Susuz:
	var best: Susuz = null
	for node: Node in get_nodes_in_group(&"susuz"):
		var foe := node as Susuz
		var gap := absf(foe.global_position.x - main.chapter.player.global_position.x)
		if foe.can_be_hit() and foe.brain.state != SusuzBrain.State.DORMANT and gap < reach:
			reach = gap
			best = foe
	return best


func _step() -> void:
	var chapter := main.chapter
	var hero := chapter.player
	var x := hero.global_position.x
	if main._reader.visible:
		await _read()
		return
	if chapter.cutscenes.playing:
		_go(0.0)
		await _frames(1)
		if chapter.camera.global_position.x > 3400.0 and chapter.camera.global_position.x < 3500.0:
			await _shot("05-first-susuz")
		if chapter.camera.global_position.x > 6540.0:
			await _shot("08-caravan")
		if chapter.camera.global_position.x > 6890.0:
			await _shot("08b-kerem")
		if chapter.cutscenes.ghost.visible and chapter.cutscenes.ghost.stride > 0.4:
			await _shot("03-memory")
		return
	if chapter._near:
		_go(0.0)
		await _frames(12)
		await _shot("02-spot-%s" % chapter._near.trace_id)
		await _tap(&"interact")
		await _frames(4)
		return
	var foe := _foe_near(190.0)
	if foe:
		await _fight(foe)
		return
	if x > 1870.0 and x < 2420.0 and hero.is_on_floor():
		# On the bridge it keeps to the light, as a player would.
		var ahead := chapter._is_lit(hero.global_position + Vector2(70.0, 6.0))
		_go(1.0 if ahead or x > 2390.0 else 0.0)
		if x > 2100.0:
			await _shot("04-bridge")
		await _frames(1)
		return
	if (x > 995.0 and x < 1050.0 or x > 5520.0 and x < 5580.0) and hero.is_on_floor():
		_go(1.0)
		Input.action_press(&"jump")
		await _frames(24)
		Input.action_release(&"jump")
		return
	# Past sleepers on soft feet; past the first by running, to wake it into the light.
	_go(1.0)
	await _frames(1)


func _fight(foe: Susuz) -> void:
	var chapter := main.chapter
	var hero := chapter.player
	var gap := foe.global_position.x - hero.global_position.x
	var way := signf(gap)
	if foe.brain.state == SusuzBrain.State.WINDUP and foe.brain.time_in_state > 0.35:
		_go(-way)
		await _tap(&"roll")
		await _frames(24)
		return
	if not chapter._is_lit(foe.global_position + Vector2(0, -50)):
		var nearest := INF
		for shaft: LightShaft in chapter._shafts:
			var off := shaft.global_position.x - hero.global_position.x
			nearest = off if absf(off) < absf(nearest) else nearest
		_go(signf(nearest) if absf(nearest) > 20.0 else 0.0)
		await _frames(2)
		return
	await _shot("06-fight")
	if absf(gap) > 78.0:
		_go(way * 0.5)
		await _frames(2)
		return
	_go(way * 0.5)
	await _frames(2)
	_go(0.0)
	await _tap(&"attack")
	await _frames(6)
	await _shot("06b-strike")
	await _frames(20)


func _read() -> void:
	_go(0.0)
	var reader := main._reader
	var id := reader.trace.id
	for y: int in range(40, 400, 62):
		for x: int in range(0, 720, 60):
			reader.sweep(Vector2(x, y), Vector2(x + 60, y))
		await _frames(2)
		if y == 164:
			await _shot("02b-half-%s" % id)
	await _frames(30)
	await _shot("02c-read-%s" % id)
	assert(reader.is_known())
	var choice := reader.trace.correct
	if wrong and not main.save.readings.has(id):
		choice = (choice + 1) % 3
	reader._answer(choice)
	await _frames(40)
	if id == "lure":
		await _shot("07-lure")
