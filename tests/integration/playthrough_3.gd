extends "res://tests/integration/playthrough.gd"
## Plays chapter 3 as playthrough.gd plays chapter 1, with the same arguments.

const EDGES: Array[float] = [8700.0, 8920.0, 9130.0]


func _chapter() -> int:
	return 3


func _light_limit() -> float:
	return 12700.0


func _well() -> ChapterWell:
	return main.chapter as ChapterWell


func _x() -> float:
	return main.chapter.player.global_position.x


## Walks up to a bell and strikes it once.
func _ring(id: String) -> void:
	var gap := (_well()._bells.get_node(id) as MemoryBell).global_position.x - _x()
	if absf(gap) > 62.0:
		_go(signf(gap))
		await _frames(1)
		return
	_go(signf(gap) * 0.5)
	await _frames(2)
	_go(0.0)
	await _tap(&"attack")
	await _frames(26)
	await _shot("30-bell-%s" % id)


func _to(goal: float) -> void:
	_go(signf(goal - _x()) if absf(goal - _x()) > 8.0 else 0.0)
	await _frames(1)


func _step() -> void:
	var camera := main.chapter.camera
	if main.chapter.cutscenes.playing:
		var at := camera.global_position.x
		if at > 2070.0 and at < 2090.0:
			await _shot("31-village")
		if at > 4400.0 and at < 4430.0:
			await _shot("32-people")
		if at > 12400.0 and at < 12440.0:
			await _shot("33-echo")
		if at > 14148.0 and at < 14160.0 and camera.zoom.x > 1.75:
			await _shot("34-promise")
		if at > 15350.0:
			await _shot("35-city")
	if await _common_step():
		return
	var chapter := _well()
	var memory := chapter.is_memory()
	var x := _x()
	if x > 1440.0 and x < 1712.0 and not memory:
		await _ring("First")
	elif x > 2790.0 and x < 3180.0 and memory:
		await _ring("Middle")
	elif x > 3225.0 and x < 3500.0 and not memory:
		await _ring("Behind")
	elif x > 4110.0 and x < 4270.0 and not memory:
		await _ring("Street")
	elif x > 4390.0 and x < 5060.0:
		await _shot("36-street")
		await _to(9999.0)
	elif x > 5300.0 and x < 6346.0:
		await _cistern(x)
	elif x > 6900.0 and x < 7660.0:
		await _loft(x, memory)
	elif x > 8080.0 and x < 8240.0 and not memory:
		await _ring("Walk")
	elif x > 8600.0 and x < 8690.0 and memory:
		await _to(8640.0)
	elif x > 9540.0 and x < 9750.0 and not memory:
		await _ring("Sun")
	elif x > 10520.0 and x < 11800.0 and _alive_dark():
		await _fight(_alive_dark())
	elif chapter._boss and x > 11990.0 and x < 13100.0:
		await _echo(x, memory)
	else:
		await _run_on(x)


func _run_on(x: float) -> void:
	if x > 10000.0 and x < 10060.0:
		await _shot("37-sun-bridge")
	for edge: float in EDGES:
		if x > edge - 24.0 and x < edge + 12.0 and main.chapter.player.is_on_floor():
			await _hop(24, 1.0)
			return
	await _to(99999.0)


## The one in the dark beyond the bridge.
func _alive_dark() -> Susuz:
	for node: Node in get_nodes_in_group(&"susuz"):
		var foe := node as Susuz
		if foe != main.chapter._boss and foe.can_be_hit() and foe.global_position.x > 10400.0 and absf(foe.global_position.x - _x()) < 320.0:
			return foe
	return null


func _cistern(x: float) -> void:
	var chapter := _well()
	var raft := chapter._raft
	var helped := chapter._holder.visible and chapter._holder._goal > 5700.0
	if x < 6060.0:
		await _to(6211.0 if helped else 5480.0)
		return
	if raft.position.y < 240.0:
		await _shot("38-raft")
		await _to(9999.0)
		return
	await _to(6211.0)


func _loft(x: float, memory: bool) -> void:
	var stone := _well()._stone
	if stone.position.x < 7570.0:
		if not memory:
			await _ring("Stone")
			return
		await _shot("39-stone")
		await _to(9999.0)
		return
	if memory:
		await _ring("Stone")
		return
	if main.chapter.player.is_on_floor() and x > 7462.0:
		await _hop(24, 1.0)
		return
	await _to(9999.0)


func _echo(x: float, memory: bool) -> void:
	var boss := main.chapter._boss
	if (reckless and deaths == 0) or memory:
		await _fight_giant(boss)
		return
	for wave: Shockwave in main.chapter._waves.get_children().filter(func(n: Node) -> bool: return n is Shockwave):
		if absf(wave.global_position.x - x) < 105.0 and main.chapter.player.is_on_floor():
			await _hop(16, 0.3)
			return
	var id := "ArenaA" if absf(x - 12190.0) < absf(x - 12690.0) else "ArenaB"
	var gap := 12190.0 - x if id == "ArenaA" else 12690.0 - x
	var danger := boss.global_position.x - x
	if absf(danger) < 170.0 and signf(danger) == signf(gap) and absf(gap) > 62.0:
		id = "ArenaB" if id == "ArenaA" else "ArenaA"
	await _ring(id)
