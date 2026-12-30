class_name PlaceWeigh
extends PlaceNight
## The court of the Weigher, a brother who does not know you, and the well that has his voice.

const FAR := -16.0
const LOW := 0.5

var weigher: Weigher3D
var gate: SealGate3D
var _met: bool = false
var _won: bool = false
var _train: Array[MeshInstance3D] = []


func build() -> void:
	weigher = story.meet(camp.add_foe(Vector2(12.6, 0), true, Weigher3D.new())) as Weigher3D
	weigher.carry(camp)
	weigher.shook.connect(func(at: Vector3, way: float) -> void:
		camp.shake = 0.5
		if absf(at.x - hero.position.x) < 14.0:
			Ridge3D.new(camp, at, way))
	weigher.gone.connect(_weigher_down)
	weigher.staggered.connect(func() -> void: # it strikes the mirrors dark
		for m: Mirror3D in mirrors:
			m.turn_to(0))
	mirror(1.6, [Vector2(0.3, 0.0), Vector2(3.6, 1.8)])
	mirror(16.6, [Vector2(-0.3, 0.0), Vector2(-3.8, 1.8)])
	moonlight(-7.4, 1.4)
	moonlight(27.6, 1.8)
	moonlight(33.4, 2.0)
	gate = SealGate3D.new(self, -500.0, 23.2)


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	for ridge: Node in camp.here.get_children():
		if ridge is Ridge3D:
			ridge.queue_free()
	if not _won:
		reset_mirrors()
		if _met and from > -4.0:
			weigher.brain.go(SusuzBrain.State.SEARCH)


func tick(delta: float) -> void:
	super(delta)
	gate.tick(delta)
	for part: MeshInstance3D in _train:
		var off: float = part.get_meta("bob")
		part.position.x += 0.28 * delta
		part.position.y = LOW + 0.035 * absf(sin(clock * 2.6 + off))
		part.rotation.z = 0.02 * sin(clock * 2.6 + off)
	var x := hero.position.x
	if not _met and x > -1.6 and hero.grounded:
		_met = true
		_rises()
	camp.rise = 1.0 if _met and not _won else 0.0
	if x > 26.6 and hero.grounded and story.once("caravan"):
		_brother()


func _rises() -> void:
	story.scene(true)
	camp.shot(Vector3(10.0, 2.6, 10.5), Vector3(12.4, 1.8, 0), 1.8)
	await wait(1.2)
	sounds.cue(&"quake")
	camp.shake = 0.8
	weigher.hear(weigher.position.x - 1.0, 99.0)
	camp.shot(Vector3(10.2, 1.2, 7.5), Vector3(12.4, 2.2, 0), 4.0)
	await wait(1.2)
	await say("Another shadow... Oh, this one is heavy. So very heavy.", "The Weigher")
	await say("Your brother's weighed no more than a feather.", "The Weigher")
	story.scene(false)
	story.hint("weigher")


func _weigher_down() -> void:
	_won = true
	await wait(2.2)
	story.scene(true)
	sounds.cue(&"jars")
	camp.shot(Vector3(17.0, 1.9, 6.6), Vector3(17.2, 1.3, 2.0), 1.6)
	for i: int in 6:
		camp.puff(Vector3(16.2 + i * 0.4, 1.2, 1.6), 0.8)
	await say("The jars cracked open.")
	camp.shot(Vector3(19.0, 2.4, 11.0), Vector3(20.5, 2.2, 0), 3.0)
	sounds.cue(&"forget")
	await say("And the shadows went looking for the people they belonged to.")
	gate.for_good = true
	await wait(1.6)
	story.scene(false)
	story.hint("gate_open")


## The caravan again, near enough to call to.
func _brother() -> void:
	story.scene(true)
	sounds.theme()
	hero.stroll(28.4)
	var line: Array[Array] = [["Merchant", 6.8, 1.15], ["Camel", 4.6, 1.0], ["Walker", 2.6, 1.0], ["Camel", -2.2, 1.0], ["Walker", -4.0, 0.95], ["Camel", -6.0, 0.95]]
	for w: Array in line:
		var part := camp.prop(w[0])
		part.position = Vector3(30.0 + w[1], LOW, FAR + 0.5 * sin(w[1] * 2.0))
		part.scale = Vector3.ONE * w[2]
		part.set_meta("bob", w[1])
		_train.append(part)
	echo.appear(30.4, 1.0, FAR)
	echo.become_eli(LOW)
	camp.shot(Vector3(28.8, 2.6, 6.0), Vector3(30.6, 1.0, FAR), 3.2)
	await wait(2.4)
	await say("Eli! Up here! It's me!", "You")
	camp.shot(Vector3(29.6, LOW + 1.5, FAR + 6.0), Vector3(30.9, LOW + 1.05, FAR), 2.6)
	await wait(1.4)
	echo.halt()
	echo.facing = -1.0
	await say("Eli turned his head.")
	camp.shot(Vector3(29.3, LOW + 1.35, FAR + 2.9), Vector3(echo.position.x, LOW + 1.15, FAR), 4.0)
	await say("He looked right at you. And he didn't know who you were.")
	echo.facing = 1.0
	echo.walk_to(80.0, 0.28)
	await wait(1.4)
	sounds.end_theme()
	camp.shot(Vector3(32.0, 1.6, 7.0), Vector3(33.2, 1.1, 1.0), 0.0)
	sounds.cue(&"whisper")
	await say("I'm here, brother. I'm down here. Come and find me.", "A voice")
	await say("And from the bottom of the well... came Eli's voice.")
	echo.become_sand()
	for part: MeshInstance3D in _train:
		part.queue_free()
	_train.clear()
	story.scene(false)


func answered(id: String) -> void:
	if id != "mouth":
		return
	echo.appear(31.6, 1.0)
	camp.shot(Vector3(32.6, 1.7, 6.4), Vector3(32.6, 1.0, 0.4), 1.6)
	await wait(1.0)
	echo.walk_to(33.0, 0.9)
	await say("Nobody pushed him.")
	echo.kneel = true
	await say("He heard someone calling from below.")
	sounds.cue(&"whisper")
	await say("And the voice he heard... was yours.")
	echo.vanish()
	camp.shot(Vector3(33.4, 3.4, 4.2), Vector3(33.4, 0.5, 1.7), 5.0)
	await say("But I never called him. So who did?", "You", 1.4)
	screen.fade(1.0, 2.4)
	await wait(2.6)
	story.finish()


# --- the robot

func robot(p: Pilot) -> bool:
	if not _met or _won or mirrors.any(func(m: Mirror3D) -> bool: return m.aim == 1):
		return false
	var gap := absf(weigher.position.x - hero.position.x)
	if gap < 3.6 and weigher.brain.state in [SusuzBrain.State.WINDUP, SusuzBrain.State.STRIKE]:
		return false
	for ridge: Node in camp.here.get_children():
		if ridge is Ridge3D and absf(ridge.position.x - hero.position.x) < 2.0:
			return false
	var best := mirrors[0]
	for m: Mirror3D in mirrors: # the one that is not behind it
		if absf(m.x - weigher.position.x) > absf(best.x - weigher.position.x):
			best = m
	if (best.x - hero.position.x) * (weigher.position.x - hero.position.x) > 0.0 and absf(best.x - hero.position.x) > absf(weigher.position.x - hero.position.x):
		best = mirrors[0] if best == mirrors[1] else mirrors[1]
	return await robot_turns(p, best, 1)
