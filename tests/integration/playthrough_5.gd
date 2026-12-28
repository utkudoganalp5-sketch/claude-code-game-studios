extends "res://tests/integration/playthrough.gd"
## Plays chapter 5 as playthrough.gd plays chapter 1, with the same arguments.

const HOPS: Array[float] = [1600.0, 5890.0, 6820.0, 7050.0, 7360.0, 7550.0, 11860.0, 12010.0]
const LIGHTS: Array[float] = [10930.0, 11350.0]

var _stood: int = 0
var _side: float = 1.0


func _chapter() -> int:
	return 5


func _x() -> float:
	return main.chapter.player.global_position.x


func _to(goal: float, pace: float = 1.0) -> void:
	_go(signf(goal - _x()) * pace if absf(goal - _x()) > 8.0 else 0.0)
	await _frames(1)


func _step() -> void:
	var palace := main.chapter as ChapterPalace
	if palace.cutscenes.playing:
		if palace.camera.global_position.x > 13220.0:
			await _shot("59-merchant" if palace.cutscenes.other.visible and palace.cutscenes.other.fade > 0.9 else "58-eli")
		elif palace._seen.has("shadow") and not palace._won and palace.camera.global_position.x > 11000.0:
			await _shot("55-meets")
	if await _common_step():
		return
	var x := _x()
	var shade := palace._shade
	if x > 1080.0 and x < 1130.0:
		await _shot("50-eli-in-glass")
	if x > 2380.0 and x < 3540.0 and palace._lock.opened < 0.9:
		await _turn_mirrors(palace)
		return
	for plate: ShadePlate in palace._plates.get_children():
		var at := plate.global_position.x
		if x > at - 200.0 and x < at + 30.0 and _stood < 200:
			if absf(at - x) < 14.0:
				_go(0.0)
				_stood += 1
				if _stood == 199:
					await _shot("52-plate-%s" % plate.name)
				await _frames(1)
			else:
				await _to(at, 1.0 if absf(at - x) > 60.0 else 0.5)
			return
		if x > at + 200.0 and x < at + 230.0:
			_stood = 0
			await _shot("52b-double-%s" % plate.name)
	if x > 7100.0 and x < 7800.0 and shade.visible:
		await _shot("53-hunt")
	if x > 8460.0 and x < 9470.0:
		await _shot("54-lamps")
		await _to(99999.0, 0.4)
		return
	var foe := _foe_near(260.0)
	if foe and x > 9500.0 and x < 10640.0:
		await _fight(foe)
		return
	if palace._duel and not palace._won:
		await _duel_step(palace, shade)
		return
	for edge: float in HOPS:
		if x > edge - 22.0 and x < edge + 14.0 and main.chapter.player.is_on_floor():
			await _hop(24, 1.0)
			return
	await _to(99999.0)


func _turn_mirrors(palace: ChapterPalace) -> void:
	for mirror: LightMirror in palace._mirrors.get_children():
		if mirror.aim == 0:
			if absf(mirror.global_position.x - 50.0 - _x()) > 12.0:
				await _to(mirror.global_position.x - 50.0, 1.0 if absf(mirror.global_position.x - 50.0 - _x()) > 60.0 else 0.5)
				return
			_go(0.4)
			await _frames(2)
			_go(0.0)
			await _tap(&"attack")
			await _frames(40)
			return
	await _shot("51-seal")
	await _to(3500.0)


## Through a light and out on its far side; the shadow follows, and is held there.
func _duel_step(palace: ChapterPalace, shade: ShadowSelf) -> void:
	var x := _x()
	if shade.held > 0.0:
		var gap := shade.global_position.x - x
		await _shot("56-held-%d" % shade.hits)
		if absf(gap) > 62.0:
			_go(signf(gap))
			await _frames(1)
			return
		_go(signf(gap) * 0.5)
		await _frames(2)
		_go(0.0)
		await _tap(&"attack")
		await _frames(20)
		return
	if shade.hits == 3:
		_go(0.0)
		await _frames(1)
		return
	var light: float = LIGHTS[0] if not palace._duel_lights[0].out and shade.hits != 1 else LIGHTS[1]
	var goal := light + _side * 165.0
	if absf(goal - x) < 12.0 and not shade.visible and shade._away <= 0.0 and shade._behind < 60.0:
		_side = -_side # it will begin where the hero stands, so lead it off through the light
	elif absf(goal - x) < 12.0 and shade.visible and absf(shade.global_position.x - x) < 95.0:
		_side = -_side # it came through unheld: back through the light
	await _shot("56b-duel")
	await _to(goal)
