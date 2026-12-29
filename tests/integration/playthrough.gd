extends SceneTree
## A robot that plays a chapter from the title to the end card through the input actions a
## player uses. This one plays chapter 1; playthrough_2.gd plays chapter 2. Proves it can be finished. Exit code 0 when it reached the end.
## Run: godot --fixed-fps 60 -s res://tests/integration/playthrough.gd -- [wrong] [shots=<dir>] [from=<checkpoint>] [reckless]
## reckless stands still before the giant until it dies once, to prove the retry.

const LIMIT := 60 * 900
## Where a run needs a jump.
const JUMPS: Array[float] = [1040.0, 2094.0, 2414.0, 3690.0, 4694.0, 4822.0, 4967.0, 5112.0, 7782.0, 10462.0, 12482.0, 14572.0]

var main: Main
var wrong: bool = false
var shots: String = ""
var frames: int = 0
var deaths: int = 0
var from: int = 0
var reckless: bool = false
var _best_x: float = 0.0
var _best_at: int = 0
var _taken: Dictionary[String, bool] = {}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		wrong = wrong or arg == "wrong"
		reckless = reckless or arg == "reckless"
		if arg.begins_with("from="):
			from = int(arg.trim_prefix("from="))
		if arg.begins_with("shots="):
			shots = arg.trim_prefix("shots=")
	# Only shots are drawn, which is far faster. Needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	_play()


func _play() -> void:
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.save.path = "user://robot_%d.json" % OS.get_process_id()
	await _frames(20)
	await _shot("00-title")
	main.save.begin_chapter(_chapter())
	main.save.checkpoint = from
	main.start(false)
	main.chapter.died.connect(func() -> void:
		deaths += 1
		print("died at x=%d" % main.chapter.player.global_position.x))
	main.chapter.checkpoint_reached.connect(func(i: int) -> void: print("checkpoint %d after %.1f s" % [i, frames / 60.0]))
	await _frames(300)
	await _shot("01-opening")
	while not main._end.visible and frames < LIMIT:
		if main.chapter == null: # the farewell is playing
			await _frames(1)
			continue
		await _step()
		if main.chapter == null:
			continue
		var x := main.chapter.player.global_position.x
		if x > _best_x + 5.0:
			_best_x = x
			_best_at = frames
		elif main.chapter.cutscenes.playing:
			_best_at = frames
		elif frames - _best_at > 60 * 100:
			print("STUCK at %s, best x=%d" % [main.chapter.player.global_position, _best_x])
			break
	await _frames(30)
	await _shot("09-end")
	var done := main._end.visible
	print("finished=%s time=%.0fs deaths=%d memory=\"%s\"" % [done, frames / 60.0, deaths, main.get_node("%Memory").text])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save.path))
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


func _chapter() -> int:
	return 1


## Where the ground is lit, to fight in.
func _lights() -> Array[float]:
	var found: Array[float] = []
	for shaft: LightShaft in main.chapter._shafts:
		if shaft is LightMirror:
			if (shaft as LightMirror).shining:
				found.append((shaft as LightMirror).spot().x)
		elif shaft is not LampLight: # a lamp follows whoever carries it
			found.append(shaft.global_position.x)
	return found


func _nearest_light(x: float) -> float:
	var best := INF
	for light: float in _lights():
		best = light if absf(light - x) < absf(best - x) else best
	return best


## Reads, waits out a scene or walks to a trace. True when it did one of these.
func _common_step() -> bool:
	var chapter := main.chapter
	var hero := chapter.player
	var x := hero.global_position.x
	if main._reader.visible:
		await _read()
		return true
	if main._name_sand.is_asking():
		await _scribble()
		return true
	if chapter.cutscenes.playing:
		_go(0.0)
		await _frames(1)
		if main.chapter == null:
			return true
		if main._name_sand.visible:
			await _shot("06-name-%s" % main._name_sand._mode)
		if chapter.camera.global_position.x > 7000.0 and chapter.camera.global_position.x < 7060.0:
			await _shot("05-first-susuz")
		if chapter.camera.global_position.x > 17440.0:
			await _shot("08-caravan")
		if chapter.camera.global_position.x > 17790.0:
			await _shot("08b-kerem")
		if chapter.cutscenes.ghost.visible and chapter.cutscenes.ghost.stride > 0.4:
			await _shot("03-memory")
		if chapter.cutscenes.other.visible and chapter.cutscenes.other.fade > 0.9 and chapter.camera.zoom.x > 1.8:
			await _shot("03b-bargain")
		return true
	for gate: LowGate in get_nodes_in_group(&"low_gate"):
		var ahead := gate.global_position.x - x
		if ahead > 40.0 and ahead < 90.0 and absf(gate.global_position.y - hero.global_position.y) < 30.0 and hero.is_on_floor() and hero.state == Player.State.FREE:
			_go(1.0)
			if ahead > 66.0:
				await _frames(1)
				return true
			await _tap(&"roll")
			await _frames(8)
			await _shot("33-gate-%d" % gate.global_position.x)
			await _frames(22)
			return true
	if chapter._near:
		_go(0.0)
		await _frames(12)
		await _shot("02-spot-%s" % chapter._near.trace_id)
		await _tap(&"interact")
		await _frames(4)
		return true
	return false


func _step() -> void:
	if await _common_step():
		return
	var chapter := main.chapter as ChapterCamp
	var hero := chapter.player
	var x := hero.global_position.x
	if x > 15110.0 and x < 16480.0 and chapter._boss:
		await _fight_giant(chapter._boss)
		return
	var foe := _foe_near(190.0)
	if foe and x < 16500.0:
		await _fight(foe)
		return
	if x > 5470.0 and x < 6020.0 and hero.is_on_floor():
		# On the bridge it keeps to the light, as a player would.
		_go(1.0 if chapter._is_lit(hero.global_position + Vector2(70.0, 6.0)) or x > 5990.0 else 0.0)
		if x > 5700.0:
			await _shot("04-bridge")
		await _frames(1)
		return
	var stone := chapter._stones.get_child(0) as PushStone
	if x > 3200.0 and x < 3700.0 and hero.global_position.y > 440.0 and stone.position.x > 3645.0 and hero.is_on_floor() and stone.position.x - x < 64.0:
		await _shot("10-stone")
		await _hop(26, 1.0)
		return
	if x > 9400.0 and x < 10010.0 and chapter._gate.opened < 0.95:
		_go(0.0 if x > 9950.0 else 1.0)
		if chapter._holder.is_solid():
			await _shot("11-holder")
		await _frames(1)
		return
	if x > 9950.0 and x < 10010.0:
		await _shot("12-gate")
	if x > 10640.0 and x < 12480.0:
		var blowing := chapter._gusts.strength > 0.6
		_go(1.0 if blowing else 0.4)
		if blowing:
			await _shot("13-gust")
		await _frames(1)
		return
	for edge: float in JUMPS:
		if x > edge - 26.0 and x < edge + 12.0 and hero.is_on_floor():
			if edge == 4822.0:
				await _shot("14-slabs")
			await _hop(24, 1.0)
			return
	if x > 8100.0 and x < 8500.0:
		await _shot("15-rest")
	if x > 2700.0 and x < 3000.0:
		await _shot("16-well")
	_go(1.0)
	await _frames(1)


func _hop(frames_held: int, way: float) -> void:
	_go(way)
	Input.action_press(&"jump")
	await _frames(frames_held)
	Input.action_release(&"jump")


## The rising way out stands on the arena's last stretch.
func _light_limit() -> float:
	return 16050.0


func _fight_giant(giant: Susuz) -> void:
	var chapter := main.chapter
	var hero := chapter.player
	var gap := giant.global_position.x - hero.global_position.x
	var way := signf(gap)
	if reckless and deaths == 0 and giant.brain.state != SusuzBrain.State.DORMANT:
		_go(0.0)
		await _frames(1)
		return
	for wave: Shockwave in chapter._waves.get_children().filter(func(n: Node) -> bool: return n is Shockwave):
		var to := wave.global_position.x - hero.global_position.x
		if absf(to) < 105.0 and to * wave.way < 0.0 and hero.is_on_floor():
			await _shot("18-wave")
			await _hop(16, -way * 0.5)
			return
	if giant.brain.state == SusuzBrain.State.WINDUP and absf(gap) < 230.0:
		await _shot("17-giant")
		_go(-way)
		await _frames(1)
		return
	var lit := chapter._is_lit(giant.global_position + Vector2(0, -50))
	if giant.brain.state in [SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER] and lit:
		if absf(gap) > 80.0:
			_go(way)
			await _frames(1)
			return
		_go(way * 0.5)
		await _frames(2)
		_go(0.0)
		await _tap(&"attack")
		await _frames(24)
		return
	# Otherwise it stays just out of reach, on the far side of the nearest light.
	var goal := minf(_nearest_light(hero.global_position.x), _light_limit())
	if absf(gap) < 260.0 and absf(goal - hero.global_position.x) < 60.0:
		_go(-way * 0.4 if giant.brain.state != SusuzBrain.State.CHASE else 0.0)
	else:
		_go(signf(goal - hero.global_position.x) if absf(goal - hero.global_position.x) > 25.0 else 0.0)
	await _frames(1)


func _digger() -> Digger:
	for node: Node in get_nodes_in_group(&"susuz"):
		if node is Digger and (node as Digger).brain.state != SusuzBrain.State.DISSOLVE:
			return node as Digger
	return null


## Calls it into the light with a jump, rolls clear when the sand trembles, and strikes.
func _dig_out(foe: Digger) -> void:
	var hero := main.chapter.player
	var gap := foe.global_position.x - hero.global_position.x
	var way := signf(gap) if gap != 0.0 else 1.0
	if foe.brain.state == SusuzBrain.State.WINDUP and absf(gap) < 100.0:
		await _shot("30-tremble")
		_go(-way)
		await _tap(&"roll")
		await _frames(26)
		return
	if foe.can_be_hit() and main.chapter._is_lit(foe.global_position + Vector2(0, -50)):
		await _shot("31-out")
		if absf(gap) > 78.0:
			_go(way)
			await _frames(2)
			return
		_go(way * 0.5)
		await _frames(2)
		_go(0.0)
		await _tap(&"attack")
		await _frames(24)
		return
	var light := _nearest_light(hero.global_position.x) - hero.global_position.x
	if absf(light) > 30.0:
		_go(signf(light))
		await _frames(2)
	elif not foe.can_be_hit() and foe.brain.state != SusuzBrain.State.WINDUP and hero.is_on_floor():
		await _hop(4, 0.0)
		if absf(gap) > 150.0:
			await _shot("32-ridge")
	else:
		_go(0.0)
		await _frames(2)


func _fight(foe: Susuz) -> void:
	var chapter := main.chapter
	var hero := chapter.player
	var gap := foe.global_position.x - hero.global_position.x
	var way := signf(gap)
	if foe.brain.state == SusuzBrain.State.WINDUP and foe.brain.time_in_state > 0.35:
		# Through it when the light is on its far side, or when it stands in the light already.
		var to_light := signf(_nearest_light(hero.global_position.x) - hero.global_position.x)
		_go(way if to_light == way or chapter._is_lit(foe.global_position + Vector2(0, -50)) else -way)
		await _tap(&"roll")
		await _frames(6)
		await _shot("34-through")
		await _frames(18)
		return
	if not chapter._is_lit(foe.global_position + Vector2(0, -50)):
		var nearest := _nearest_light(hero.global_position.x) - hero.global_position.x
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


## Writes something in the sand with a finger, or wipes all of it away.
func _scribble() -> void:
	var sand := main._name_sand
	var mode: String = sand._mode
	_go(0.0)
	await _frames(45)
	await _shot("06a-name-%s" % mode)
	var corner := sand._patch.global_position
	for y: int in ([120, 200, 280] if mode != "wipe" else range(20, 400, 50)):
		if not sand.is_asking():
			break
		sand._press(5, corner + Vector2(150, y), true)
		for i: int in 24:
			sand._draw_to(Vector2(150 + i * 20, y + (sin(i * 0.9) * 26.0 if mode != "wipe" else 0.0)))
			await _frames(1)
			if not sand.is_asking():
				break
		sand._press(5, corner, false)
	await _shot("06b-name-%s" % mode)
	if mode != "wipe":
		sand._on_done()
	await _frames(30)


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
	for i: int in reader.trace.order.size(): # wrong here is back to front
		reader.pick(reader.trace.order[i if choice == reader.trace.correct else 2 - i])
	await _frames(4)
	await _shot("02c-order-%s" % id)
	reader._answer(choice)
	await _frames(230)
	await _shot("02d-outcome-%s" % id)
	reader._go_on()
	await _frames(40)
	if id == "lure":
		await _shot("07-lure")
