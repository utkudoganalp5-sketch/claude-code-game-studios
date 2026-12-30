class_name Pilot
extends Node
## A robot that plays the scene with the same buttons as a player: for watching, for films and as a test.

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


func _run() -> void:
	while _on:
		if story.busy or story.camp.hero.state == Hero3D.State.DEAD:
			_let_go()
			if story.screen.choices[0].visible and story.screen.choices[0].modulate.a > 0.9:
				await _step(2.6)
				if _on and story._open != "":
					story.choose(int(story.data["readings"][story._open]["correct"]))
			await _step()
			continue
		await _act()


## One small decision, from where the hero stands now; so a fall never confuses it.
func _act() -> void:
	var hero := story.camp.hero
	var course := story.camp.course
	var x := hero.position.x
	var y := hero.position.y
	if await story.place.robot(self):
		return
	for foe: Husk3D in story.camp.foes:
		if foe.can_be_hit() and foe.bait == null and absf(foe.position.x - x) < 9.0 and (foe.brain.state != SusuzBrain.State.DORMANT or (story.place_name == "camp" and foe.position.x - x < 3.0 and x < foe.position.x)) and not foe.restless:
			await _fight(foe)
			return
	var id := story.next_reading()
	if id != "" and x > float(story.data["readings"][id]["x"]) - 1.3:
		_move(0.0)
		await _step(0.6)
		if story.near != "":
			await _tap(&"interact")
			await _step(0.3)
		else:
			_move(signf(float(story.data["readings"][id]["x"]) - x) * 0.5)
			await _step(0.2)
		return
	if not _may_go(x):
		_move(0.0)
		await _step()
		return
	var pace := 1.0
	if story.camp.echo.visible and story.camp.echo.leads:
		pace = 0.5
	if story.place_name == "camp" and x > 13.6 and x < 21.0 or (story.place_name == "rest" and x > 13.0 and x < 15.7) or (id != "" and x > float(story.data["readings"][id]["x"]) - 3.0):
		pace = 0.5
	_move(minf(pace, story.place.robot_pace(x)))
	var well := story.place as PlaceWell
	if hero.grounded and course.is_blocked(x + 0.42, y, 1.5, Figure3D.HALF):
		if well and well.stone and well.is_pushing_due(x):
			pass
		elif not course.is_blocked(x + 0.42, y, 0.72, Figure3D.HALF):
			await _step(0.5)
			_move(1.0)
			await _tap(&"roll")
			await _step(0.35)
			return
		else:
			_move(1.0)
			await _tap(&"jump", 0.32)
			await _step(0.15)
			return
	await _step()


## Waits for the light, the gate, the wind and the ones who chase.
func _may_go(x: float) -> bool:
	if story.place is PlaceWell and x > 23.0 and x < 23.7:
		var p := story.place as PlaceWell
		for i: int in 12:
			if absf(x + 0.4 + 3.6 * i * 0.2 - p.cloud_at(i * 0.2)) < 1.95:
				return false
	elif story.place is PlaceRest:
		var p := story.place as PlaceRest
		if x > 11.7 and x < 12.8:
			return p.gate.opened > 0.95 and absf(p.cloud_at(0.8) - 9.5) > 1.9
		if x > 15.6 and x < 30.6:
			return p.howl_at(0.0) > 0.45 and p.strength > 0.35
		if x > 33.0 and x < 36.0 and story.is_read("lure"):
			return p.guards.all(func(g: Husk3D) -> bool: return g.position.x < x - 1.2)
	return true


## Backs into the sun, rolls through the raised arms and strikes; jumps the giant's ridges.
func _fight(foe: Husk3D) -> void:
	var hero := story.camp.hero
	var brain := foe.brain
	var big := foe is Giant3D
	if brain.state == SusuzBrain.State.DORMANT:
		_move(0.0)
		await _tap(&"attack")
		await _step(0.4)
		return
	var gap := foe.position.x - hero.position.x
	var near := absf(gap)
	for ridge: Node in story.camp.here.get_children():
		if ridge is Ridge3D and absf(ridge.position.x - hero.position.x) < 1.35 and hero.grounded and (hero.position.x - ridge.position.x) * ridge._way > 0.0:
			_move(0.0)
			await _tap(&"jump", 0.3)
			return
	if brain.state == SusuzBrain.State.WINDUP and near < (2.5 if big else 1.7):
		if brain.time_in_state > foe.tuning.windup_time - (0.17 if big else 0.22):
			_move(signf(gap))
			await _tap(&"roll")
			_move(0.0)
			await _step(0.36)
			return
		_move(0.0)
	elif brain.state in [SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER, SusuzBrain.State.STRIKE] and foe.is_lit():
		if near < 1.5 + foe.wide * 0.2:
			if signf(gap) != hero.facing:
				_move(signf(gap))
				await _step(0.05)
			_move(0.0)
			await _tap(&"attack")
			await _step(0.3)
			return
		_move(signf(gap))
	elif big and not foe.is_lit():
		_move(signf(_sun_side(foe) - hero.position.x) if absf(_sun_side(foe) - hero.position.x) > 0.25 else 0.0)
	elif not foe.is_lit() and brain.state in [SusuzBrain.State.CHASE, SusuzBrain.State.SEARCH] and near < 3.4:
		_move(-signf(gap) * (1.0 if big else 0.5) if hero.position.x > (story.camp.course.first + 6.0 if big else 14.3) else 0.0)
	elif brain.state == SusuzBrain.State.SEARCH and near > 3.0:
		_move(signf(gap) * 0.5)
	else:
		_move(0.0)
	await _step()


## A spot behind the nearest broad sunlight, so that a tall one following there stands in it.
func _sun_side(foe: Husk3D) -> float:
	var course := story.camp.course
	for i: int in range(2, 40):
		for way: float in [1.0, -1.0]:
			var x := foe.position.x + way * i * 0.25
			var spot := x + way * 1.7
			if spot < -3.0 or spot > 20.0:
				continue
			if [-0.5, 0.0, 0.5].all(func(d: float) -> bool: return course.sun_at(x + d) > 0.5):
				return spot
	return story.camp.hero.position.x
