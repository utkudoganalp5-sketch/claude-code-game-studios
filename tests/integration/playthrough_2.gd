extends "res://tests/integration/playthrough.gd"
## Plays chapter 2 as playthrough.gd plays chapter 1, with the same arguments.

const EDGES: Array[float] = [7740.0, 10894.0, 11022.0, 11167.0, 11312.0, 12582.0]


func _chapter() -> int:
	return 2


func _light_limit() -> float:
	return 13840.0


func _road() -> ChapterRoad:
	return main.chapter as ChapterRoad


## Walks up to a mirror and strikes until it aims where wanted.
func _turn(id: String, want: int) -> void:
	var mirror := _road()._mirrors.get_node(id) as LightMirror
	var gap := mirror.global_position.x - main.chapter.player.global_position.x
	if absf(gap) > 62.0:
		_go(signf(gap))
		await _frames(1)
		return
	_go(signf(gap) * 0.5)
	await _frames(2)
	_go(0.0)
	await _tap(&"attack")
	await _frames(26)
	if mirror.aim == want:
		await _frames(40)
		await _shot("20-mirror-%s" % id)


func _mirror(id: String) -> LightMirror:
	return _road()._mirrors.get_node(id) as LightMirror


func _walk_on() -> void:
	_go(1.0)
	await _frames(1)


func _step() -> void:
	if main.chapter.cutscenes.playing:
		var camera := main.chapter.camera
		if camera.global_position.x > 4030.0 and camera.global_position.x < 4060.0:
			await _shot("21-collector")
		if camera.global_position.x > 5900.0 and camera.global_position.x < 6040.0:
			await _shot("22-market")
		if camera.global_position.x > 13630.0 and camera.global_position.x < 13680.0:
			await _shot("23-weigher")
		if camera.global_position.x > 15600.0:
			await _shot("24-kerem")
		if camera.global_position.x < 15200.0 and camera.global_position.x > 15180.0 and camera.zoom.x > 1.6:
			await _shot("25-whisper")
	if await _common_step():
		return
	var chapter := _road()
	var hero := chapter.player
	var x := hero.global_position.x
	if chapter._boss and x > 13010.0 and x < 14290.0:
		await _weigher()
		return
	if x > 2330.0 and x < 2590.0 and _mirror("Bridge").aim != 1:
		await _turn("Bridge", 1)
		return
	if x > 2560.0 and x < 3130.0:
		if x > 2850.0:
			await _shot("26-bridge")
		await _walk_on()
		return
	if x > 3440.0 and x < 4900.0:
		await _sneak_past()
		return
	if x > 7230.0 and x < 8720.0:
		await _chain(x)
		return
	if x > 9200.0 and x < 10020.0:
		await _decoy(x)
		return
	if x > 11560.0 and x < 12560.0:
		var foe := _foe_near(700.0)
		if foe == null:
			for node: Node in get_nodes_in_group(&"susuz"):
				if (node as Susuz).can_be_hit() and absf((node as Susuz).global_position.x - x) < 330.0:
					foe = node as Susuz
		if foe:
			await _fight(foe)
			return
	await _run_on(x)


func _run_on(x: float) -> void:
	for edge: float in EDGES:
		if x > edge - 26.0 and x < edge + 12.0 and main.chapter.player.is_on_floor():
			await _hop(24, 1.0)
			return
	await _walk_on()


func _sneak_past() -> void:
	var chapter := _road()
	var hero := chapter.player
	var walker := chapter._collectors.get_child(0) as Collector
	var off := hero.global_position.x - walker.global_position.x
	var watched := off * walker.facing > -30.0 and absf(off) < walker.sight + 80.0
	var light_ahead := false
	for step: int in range(0, 90, 15):
		light_ahead = light_ahead or chapter._is_lit(hero.global_position + Vector2(step, -30))
	# In front of it only the dark is safe. Behind it there must be time before it turns.
	var lit_here := chapter._is_lit(hero.global_position + Vector2(0, -30))
	var turns_soon := walker.facing > 0.0 and off < 0.0 and 4800.0 - walker.global_position.x < 260.0
	var close := walker.facing > 0.0 and off < 0.0 and off > -150.0
	await _shot("27-hidden")
	_go(0.0 if not lit_here and ((light_ahead and (watched or turns_soon)) or close) else 1.0)
	await _frames(1)


func _chain(x: float) -> void:
	var chapter := _road()
	var foe := chapter._foes.get_child(0) as Susuz
	var lock := chapter._locks.get_child(0) as LightLock
	var hero := chapter.player
	if _mirror("ChainA").aim != 1:
		await _turn("ChainA", 1)
	elif foe.global_position.x < 9000.0 and foe.can_be_hit():
		if foe.brain.state == SusuzBrain.State.DORMANT and x < 8130.0:
			await _run_on(x)
		else:
			await _fight(foe)
	elif _mirror("ChainB").aim != 1:
		if x > 7962.0 and hero.global_position.y > 400.0:
			_go(-1.0)
			if x < 7990.0 and hero.is_on_floor():
				await _hop(24, -1.0)
			await _frames(1)
		elif x < 7762.0:
			await _run_on(x)
		else:
			await _turn("ChainB", 1)
	elif x > 8630.0 and lock.opened < 0.95:
		await _shot("28-seal")
		_go(0.0)
		await _frames(1)
	else:
		await _run_on(x)


func _decoy(x: float) -> void:
	var guard := _road()._collectors.get_child(1) as Collector
	if x < 9400.0 and guard.prey == null:
		# Without a figure waiting in the light, the trace must be read again.
		var waits_lit := _road()._holder.visible and _road()._holder._goal > 9400.0
		_go(0.0 if waits_lit else signf(9180.0 - x))
		await _frames(1)
		return
	if guard.prey is SandHolder and x > 9650.0:
		await _shot("29-decoy")
	await _walk_on()


func _weigher() -> void:
	var boss := main.chapter._boss
	if reckless and deaths == 0:
		await _fight_giant(boss)
		return
	if _mirror("ArenaA").aim == 0 and _mirror("ArenaB").aim == 0 and boss.brain.state != SusuzBrain.State.WINDUP:
		var hero := main.chapter.player
		var id := "ArenaA" if absf(hero.global_position.x - 13270.0) < absf(hero.global_position.x - 14010.0) else "ArenaB"
		var gap := _mirror(id).global_position.x - hero.global_position.x
		var danger := boss.global_position.x - hero.global_position.x
		for wave: Shockwave in main.chapter._waves.get_children().filter(func(n: Node) -> bool: return n is Shockwave):
			if absf(wave.global_position.x - hero.global_position.x) < 105.0 and hero.is_on_floor():
				await _hop(16, signf(gap) * 0.5)
				return
		if absf(danger) < 150.0 and signf(danger) == signf(gap):
			id = "ArenaB" if id == "ArenaA" else "ArenaA"
		await _turn(id, 1)
		return
	await _fight_giant(boss)
