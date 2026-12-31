class_name PlaceStreet
extends PlaceMemory
## A street of Husks that were neighbours once, and a cistern whose water is only remembered.

const RUNG_AT := 28.6

var raft: Raft3D
var _people: Array[Neighbour] = []
var _quiet: float = 0.0
var _edge: Course.Block ## nobody walks into the cistern while the raft is up


func build() -> void:
	for x: float in [8.6, 14.4, 17.6]:
		var foe := story.meet(camp.add_foe(Vector2(x, 0)))
		_people.append(Neighbour.new(camp, foe, _people.size()))
	raft = Raft3D.new(camp, 32.5, -0.06, 3.2)
	add_child(raft)
	_edge = camp.course.add(Rect2(30.05, 0, 0.2, 9), false)
	remembers()
	moonlight(-5.4, 1.8)
	moonlight(24.4, 1.9)
	moonlight(11.6, 1.5)
	bell(1.2, 7.0)
	bell(11.6, 7.0)
	bell(RUNG_AT, 9.0)


func turned() -> void:
	for one: Neighbour in _people:
		one.turn(memory)
	if raft:
		raft.goal = raft.high if memory else raft.low


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	super(from)
	raft.restart()
	if story.is_read("storm"):
		_send_ringer(true)


func tick(delta: float) -> void:
	super(delta)
	raft.tick(delta, _shown)
	_edge.solid = raft.is_away() and hero.position.x < 30.0
	for one: Neighbour in _people:
		one.tick(delta)
	var x := hero.position.x
	if x > 22.2 and not memory: # behind the fallen stones they lose you
		for foe: Husk3D in camp.foes:
			if foe.can_be_hit() and foe.brain.state != SusuzBrain.State.DORMANT:
				foe.brain.go(SusuzBrain.State.DORMANT)
	if x > -1.6 and story.once("people"):
		_meet_people()
	elif x > 22.6 and hero.grounded and story.once("house"):
		say("This is our house. This is what he gave away.", "You")
	if story.is_read("storm") and echo.visible and absf(echo.position.x - RUNG_AT) < 1.4 and not story.busy:
		var waits := x > 30.6 and x < 34.6 and hero.grounded and hero.position.y < 0.5
		_quiet = _quiet + delta if waits and not memory else 0.0
		if _quiet > 0.9: # the sand Eli rings for whoever stands on the raft
			_quiet = 0.0
			bells[2].ring(1.0)


func _meet_people() -> void:
	story.scene(true)
	camp.shot(Vector3(7.4, 2.0, 8.4), Vector3(8.6, 0.9, 0), 2.0)
	await say("The Husks down here were your neighbors once.")
	turn(true, 0.0)
	sounds.cue(&"bell_small")
	camp.shot(Vector3(8.2, 1.7, 6.0), Vector3(8.8, 1.1, 0), 4.0)
	await say("While the bell is ringing, they remember who they were.")
	turn(false, 0.0)
	await wait(1.0)
	for foe: Husk3D in camp.foes:
		foe.reset()
	story.scene(false)
	story.hint("people")


func _send_ringer(at_once: bool = false) -> void:
	echo.appear(RUNG_AT - 0.9 if at_once else 25.0, 1.0)
	echo.walk_to(RUNG_AT - 0.85, 1.6)


func answered(_id: String) -> void:
	turn(false, 0.0)
	echo.appear(23.6, 1.0)
	camp.shot(Vector3(24.6, 1.6, 7.0), Vector3(24.4, 1.0, 0), 1.4)
	await wait(1.1)
	echo.walk_to(25.4, 2.6)
	await wait(0.9)
	echo.walk_to(23.8, 2.6)
	await say("The wind came up, and Eli couldn't find you.")
	echo.walk_to(25.2, 2.6)
	await say("If you can hear me, follow the bell! Just follow the bell!", "Eli")
	_send_ringer()
	echo.position.x = 25.2
	camp.shot(Vector3(28.4, 1.9, 8.0), Vector3(28.6, 1.3, 0), 2.0)
	await wait(2.6)
	story.scene(false)
	story.hint("raft")


# --- the robot

func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x > -1.0 and x < 3.2 and not memory:
		return await robot_rings(p, bells[0])
	if memory and x > 10.4 and x < 12.2 and _left < 5.4 and _hold > 0.0 and x < bells[1].x:
		return await robot_rings(p, bells[1])
	if x > 28.0 and x < 30.4 and hero.position.y < 0.5 and raft.is_away():
		p._move(0.0)
		await p._step()
		return true
	if x > 31.4 and x < 34.4 and hero.position.y < 3.1:
		p._move(0.0)
		await p._step()
		return true
	return false
