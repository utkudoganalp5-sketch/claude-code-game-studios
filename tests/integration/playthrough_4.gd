extends "res://tests/integration/playthrough.gd"
## Plays chapter 4 as playthrough.gd plays chapter 1, with the same arguments.

const EDGES: Array[float] = [6692.0, 7122.0, 11512.0, 12632.0, 12850.0, 13055.0, 14692.0, 14965.0]
const STEPS: Array[float] = [1600.0, 12038.0]


func _chapter() -> int:
	return 4


func _x() -> float:
	return main.chapter.player.global_position.x


func _city() -> ChapterCity:
	return main.chapter as ChapterCity


func _to(goal: float, pace: float = 1.0) -> void:
	_go(signf(goal - _x()) * pace if absf(goal - _x()) > 8.0 else 0.0)
	await _frames(1)


func _turn(shutter: WindShutter, from_x: float) -> void:
	if absf(from_x - _x()) > 10.0:
		await _to(from_x, 1.0 if absf(from_x - _x()) > 60.0 else 0.5)
		return
	_go(signf(shutter.global_position.x - _x()) * 0.5)
	await _frames(2)
	_go(0.0)
	await _tap(&"attack")
	await _frames(26)


func _step() -> void:
	var camera := main.chapter.camera
	if main.chapter.cutscenes.playing:
		if camera.global_position.x > 17300.0:
			await _shot("45-palace")
		elif camera.global_position.x > 16620.0 and _city()._scarf.visible and _city()._scarf._down > 0.6:
			await _shot("44-scarf")
	if await _common_step():
		return
	var x := _x()
	var hero := main.chapter.player
	var city := _city()
	if x > 2120.0 and x < 3480.0:
		await _street(x)
	elif x > 4300.0 and x < 5520.0:
		await _shot("41-sleepers")
		await _to(9999.0, 0.4)
	elif x > 5700.0 and x < 6052.0 and hero.global_position.y > 170.0:
		await _ride(city._shutters.get_node("First"), 5782.0)
	elif x > 7270.0 and x < 7800.0:
		await _ride(city._shutters.get_node("Gap"), 7285.0)
	elif x > 9000.0 and x < 9612.0 and hero.global_position.y > 170.0:
		await _shot("42-held")
		await _to(9540.0)
	elif x > 9700.0 and x < 10180.0 and _foe_near(400.0):
		await _fight(_foe_near(400.0))
	else:
		if x > 11800.0 and x < 11830.0:
			await _shot("43-run")
		if x > 14100.0 and x < 14130.0:
			await _shot("43b-run")
		for edge: float in EDGES + STEPS:
			if x > edge - 24.0 and x < edge + 14.0 and hero.is_on_floor():
				await _hop(24, 1.0)
				return
		await _to(99999.0)


## From wall to wall while the wind rests.
func _street(x: float) -> void:
	var wind := _city()._wind
	if wind.shelters(x) and x > 2200.0:
		var left := wind.calm_time - fmod(wind._time, wind.calm_time + wind.blow_time)
		if left < 1.9:
			if wind.strength > 0.8:
				await _shot("40-wind")
			_go(0.0)
			await _frames(2)
			return
	await _to(9999.0)


func _ride(shutter: WindShutter, stand: float) -> void:
	var hero := main.chapter.player
	var middle := shutter.global_position.x + shutter.shaft_x
	if hero.is_on_floor() and not shutter.is_open():
		await _turn(shutter, stand)
		return
	await _shot("40b-%s" % shutter.name)
	await _to(99999.0 if hero.global_position.y < shutter.global_position.y - shutter.lift_height * 0.8 or shutter.name == &"Gap" else middle)
