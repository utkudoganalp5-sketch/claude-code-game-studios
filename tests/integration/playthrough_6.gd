extends "res://tests/integration/playthrough.gd"
## Plays chapter 6 to its end. Arguments as in playthrough.gd, and end=give|stay|all for the
## ending it walks into (all reads the last tracks; the robot starts with every truth).

const GAPS: Array[float] = [7760.0]

var _wish: String = "give"


func _chapter() -> int:
	return 6


func _light_limit() -> float:
	return 9150.0


func _play() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("end="):
			_wish = arg.trim_prefix("end=")
	super()


func _step() -> void:
	if await _common_step():
		return
	var chapter := main.chapter as ChapterWind
	var hero := chapter.player
	var x := hero.global_position.x
	if _wish == "all" and main.save.truths.size() < ChapterWind.ENOUGH:
		for i: int in ChapterWind.ENOUGH:
			main.save.truths.append("read_%d" % i)
	if chapter._choosing:
		await _choose(chapter, x)
		return
	if chapter._boss and x > 8090.0:
		await _fight_giant(chapter._boss)
		return
	var foe := _foe_near(190.0)
	if foe:
		await _fight(foe)
		return
	var wind := chapter._wind
	if wind.holds(x + 40.0) and wind.global_position.x + wind.length > x:
		if x < wind.global_position.x + 4.0 and wind.strength > 0.05:
			_go(0.0)
			await _frames(1)
			return
		# Runs in the calm, stands behind a wall when it blows.
		var held := wind.shelters(x)
		_go(0.0 if held and (wind.strength > 0.05 or _calm_left(wind) < 1.7) else 1.0)
		if held:
			await _shot("61-shelter")
		await _frames(1)
		return
	if x > 2140.0 and x < 2820.0:
		_go(0.8)
		if x > 2450.0:
			await _shot("60-lamp-bridge")
		await _frames(1)
		return
	if x > 4000.0 and x < 4780.0:
		_go(0.4)
		await _frames(1)
		return
	for edge: float in [1640.0, 4980.0, 7640.0] + GAPS:
		if x > edge - 34.0 and x < edge + 12.0 and hero.is_on_floor():
			await _hop(24, 1.0)
			return
	_go(1.0)
	await _frames(1)


## Seconds until the wind rises again, near enough.
func _calm_left(wind: GreatWind) -> float:
	var at := fmod(wind._time, wind.calm_time + wind.blow_time)
	return maxf(0.0, wind.calm_time - at)


func _choose(chapter: ChapterWind, x: float) -> void:
	await _shot("65-choice")
	var goal := chapter._give.global_position.x
	if _wish == "stay":
		goal = chapter._stay.global_position.x
	elif _wish == "all":
		goal = (chapter._spots["his" if chapter._spots["all"].done else "all"] as Node2D).global_position.x
	_go(signf(goal - x) * 0.6 if absf(goal - x) > 12.0 else 0.0)
	await _frames(1)
