class_name Pilot
extends Node
## A robot that plays the scene with the same buttons as a player: for watching, for films and as a test.

signal done

var story: Story
var _on: bool = true


func _init(of: Story) -> void:
	story = of


func _ready() -> void:
	_run()


func stop() -> void:
	_on = false
	_let_go()
	queue_free()


func _let_go() -> void:
	for a: StringName in [&"move_left", &"move_right", &"jump", &"attack", &"roll", &"interact"]:
		Input.action_release(a)


func _step(seconds: float = 0.0) -> bool:
	var left := maxi(1, roundi(seconds * 60.0))
	while left > 0 and _on:
		await get_tree().physics_frame
		left -= 1
	return _on


func _tap(what: StringName, held: float = 0.12) -> void:
	Input.action_press(what)
	await _step(held)
	Input.action_release(what)


func _move(axis: float) -> void:
	Input.action_release(&"move_left" if axis >= 0.0 else &"move_right")
	if axis != 0.0:
		Input.action_press(&"move_right" if axis > 0.0 else &"move_left", absf(axis))
	else:
		Input.action_release(&"move_right")


func _to(x: float, axis: float) -> void:
	var hero := story.camp.hero
	var way := signf(x - hero.position.x)
	while _on and (x - hero.position.x) * way > 0.0:
		_move(axis * way)
		await _step()
	_move(0.0)


func _run() -> void:
	var hero := story.camp.hero
	while _on and not hero.awake:
		await _step()
	await _step(0.6)
	await _to(-1.7, 0.5)
	await _step(0.7)
	await _tap(&"interact")
	while _on and not story.choices[0].visible:
		await _step()
	await _step(2.4)
	if _on:
		story.choices[1].pressed.emit()
	while _on and not hero.awake:
		await _step()
	await _step(0.5)
	await _to(4.6, 0.5)
	await _to(11.6, 1.0)
	await _tap(&"jump", 0.25)
	await _to(12.8, 1.0)
	await _step(0.2)
	await _climb(13.9)
	await _to(15.6, 0.5)
	await _step(0.8)
	await _fight()
	await _step(3.0)
	if hero.position.y < 0.5:
		await _to(11.6, 1.0)
		await _tap(&"jump", 0.25)
		await _to(12.8, 1.0)
		await _step(0.2)
		await _climb(13.9)
	await _to(23.6, 1.0)
	await _step(0.9)
	_move(1.0)
	await _tap(&"roll")
	await _to(28.0, 1.0)
	_let_go()
	if _on:
		done.emit()


func _climb(to: float) -> void:
	_move(1.0)
	await _tap(&"jump", 0.3)
	await _to(to, 1.0)


## Wakes the Husk with a blow into the air, backs into the sun, rolls through and strikes.
func _fight() -> void:
	var hero := story.camp.hero
	var husk := story.camp.husk
	await _tap(&"attack")
	var waited := 0.0
	while _on and husk.can_be_hit() and hero.state != Hero3D.State.DEAD and waited < 60.0:
		waited += 1.0 / 60.0
		var gap := husk.position.x - hero.position.x
		var brain := husk.brain
		if brain.state == SusuzBrain.State.WINDUP and absf(gap) < 1.7:
			if brain.time_in_state > 0.40:
				_move(signf(gap))
				await _tap(&"roll")
				_move(0.0)
				await _step(0.34)
				_move(signf(husk.position.x - hero.position.x))
				await _step(0.05)
				_move(0.0)
		elif husk.is_lit() and absf(gap) < 1.5 and brain.state in [SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER]:
			if signf(gap) != hero.facing:
				_move(signf(gap))
				await _step(0.05)
				_move(0.0)
			await _tap(&"attack")
			await _step(0.3)
		elif husk.is_lit() and brain.state in [SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER]:
			_move(signf(gap))
		elif not husk.is_lit() and hero.position.x > 14.3 and gap < 3.0 and gap > 0.0:
			_move(-0.5)
		else:
			_move(0.0)
		await _step()
	_move(0.0)
