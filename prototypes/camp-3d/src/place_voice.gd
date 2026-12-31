class_name PlaceVoice
extends PlaceMemory
## The voice Eli sold, the wall he climbed for you, and the city at the bottom of the well.

var voice: Voice3D
var _met: bool = false
var _won: bool = false
var _heap: MeshInstance3D
var _shut: Course.Block


func build() -> void:
	voice = story.meet(camp.add_foe(Vector2(12.0, 0), true, Voice3D.new())) as Voice3D
	voice.shook.connect(func(at: Vector3, way: float) -> void:
		camp.shake = 0.5
		if absf(at.x - hero.position.x) < 14.0:
			Ridge3D.new(camp, at, way))
	voice.steadied.connect(func() -> void: # it throws the light off
		if memory:
			turn(false, 0.0))
	voice.gone.connect(_silent)
	_heap = camp.prop("Heap")
	_heap.position = Vector3(23.4, 0, 0)
	_shut = camp.course.add(Rect2(22.5, 0, 1.8, 9))
	remembers()
	small_one()
	moonlight(-6.6, 1.8)
	moonlight(27.6, 2.2)
	moonlight(35.0, 1.8)
	bell(1.6, 9.0)
	bell(18.4, 9.0)


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	super(from)
	for ridge: Node in camp.here.get_children():
		if ridge is Ridge3D:
			ridge.queue_free()
	if _met and not _won and from > -4.0:
		voice.brain.go(SusuzBrain.State.SEARCH)


func tick(delta: float) -> void:
	super(delta)
	var x := hero.position.x
	if not _met and x > -1.8 and hero.grounded:
		_met = true
		_calls()
	if _met and not _won and story.busy: # it waits until it has been heard
		voice.hear(voice.position.x, 99.0)
	camp.rise = 1.0 if _met and not _won else 0.0
	if _won and _heap.position.y > -3.6:
		_heap.position.y -= delta * 1.5
		if _heap.position.y < -1.7:
			_shut.solid = false
	if x > 32.6 and hero.grounded and story.is_read("climb") and story.once("promise"):
		_promise()


func _calls() -> void:
	story.scene(true)
	voice.tuning.sight_range = 0.0
	camp.shot(Vector3(9.6, 2.4, 10.5), Vector3(11.8, 1.9, 0), 1.8)
	await wait(0.8)
	sounds.cue(&"whisper")
	camp.shot(Vector3(9.8, 1.3, 7.5), Vector3(11.8, 2.3, 0), 5.0)
	await say("I'm right here, little brother. Come closer. Come a little closer.", "Eli's voice")
	sounds.cue(&"wake")
	await say("That wasn't Eli. That was the voice he sold.")
	voice.tuning.sight_range = 1500.0
	story.scene(false)
	story.hint("voice")


func _silent() -> void:
	_won = true
	await wait(2.4)
	story.scene(true)
	turn(false, 0.0)
	camp.shot(Vector3(19.0, 2.2, 10.0), Vector3(22.4, 1.4, 0), 2.0)
	await say("The Echo fell silent. And the voice went looking for its owner.")
	sounds.cue(&"stone")
	for i: int in 5:
		camp.puff(Vector3(22.6 + i * 0.4, 0.6, 0.6), 1.0)
	await wait(1.2)
	story.scene(false)
	story.hint("heap_gone")


func answered(_id: String) -> void:
	echo.appear(27.2, 1.0, 0.0, true)
	camp.shot(Vector3(28.2, 2.2, 7.6), Vector3(28.1, 1.5, 0), 1.5)
	await wait(1.4)
	echo.walk_to(29.2, 0.7)
	await say("Eli climbed down all alone. And he carried you out on his back.")
	echo.vanish()
	camp.shot(Vector3(28.4, 1.5, 6.0), Vector3(28.2, 5.0, -2.0), 4.0)
	await say("He came down into the dark for me. All by himself.", "You")
	story.scene(false)


## The first memory he sold.
func _promise() -> void:
	story.scene(true, true)
	hero.stroll(33.4)
	await wait(0.8)
	sounds.cue(&"bell")
	turn(true, 0.0)
	var child := pair(35.6, 36.5)
	echo.kneel = true
	camp.shot(Vector3(36.0, 1.45, 5.8), Vector3(36.0, 0.8, 0), 2.6)
	await wait(1.8)
	await say("Wherever you go, I will find your tracks before the wind does. I promise you.", "Eli")
	camp.shot(Vector3(36.0, 1.1, 3.7), Vector3(36.0, 0.75, 0), 5.0)
	await say("This was the first memory Eli sold to the caravan.")
	echo.vanish()
	child.vanish()
	turn(false, 0.0)
	await wait(1.2)
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.4)
	await say("Now it's my turn, Eli. I'm going to find you.", "You")
	sounds.theme()
	camp.shot(Vector3(37.0, 3.6, 13.0), Vector3(38.6, 4.2, -30.0), 5.0)
	await say("At the bottom of the well, there was a door. And behind it, an entire city, asleep.", "", 1.6)
	screen.fade(1.0, 2.6)
	await wait(2.8)
	story.finish()


# --- the robot

func robot(p: Pilot) -> bool:
	if not _met or _won or memory:
		return false
	var x := hero.position.x
	var gap := absf(voice.position.x - x)
	if gap < 3.6 and voice.brain.state in [SusuzBrain.State.WINDUP, SusuzBrain.State.STRIKE]:
		return false
	for ridge: Node in camp.here.get_children():
		if ridge is Ridge3D and absf(ridge.position.x - x) < 2.0:
			return false
	var best := bells[0] if absf(bells[0].x - voice.position.x) > absf(bells[1].x - voice.position.x) else bells[1]
	if (best.x - x) * (voice.position.x - x) > 0.0 and absf(best.x - x) > gap:
		best = bells[0] if best == bells[1] else bells[1]
	return await robot_rings(p, best)
