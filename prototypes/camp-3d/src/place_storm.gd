class_name PlaceStorm
extends PlaceCity
## The run: the wind has learned your name. Behind the last gate lies a scrap of red cloth.

const GATE := 70.0
const LEAD := 6.5

var front: StormFront3D
var _slab: MeshInstance3D
var _way: Course.Block
var _crusts: Array[Crust3D] = []
var _shut: bool = false
var _scrap: Scarf
var _fall: float = -1.0


func build() -> void:
	city()
	front = StormFront3D.new(camp)
	camp.here.add_child(front)
	front.caught.connect(func() -> void:
		if not _shut:
			hero.lose())
	for x: float in [37.3, 38.35, 39.65, 40.7]:
		var c := Crust3D.new(camp, sounds, x)
		add_child(c)
		_crusts.append(c)
	camp.rise = 1.0
	camp.ahead = 0.6
	_slab = camp.prop("Gate")
	_slab.position = Vector3(GATE, 2.9, 0)
	_way = camp.course.add(Rect2(GATE - 0.23, 0, 0.46, 9), false)
	echo.appear(GATE - 1.3, -1.0, -0.5)


func enter() -> void:
	story.scene(true)
	camp.shot(Vector3(-1.0, 3.0, 15.0), Vector3(-6.0, 4.0, -2.0), 0.0)
	screen.fade(0.0, 1.0)
	sounds.cue(&"quake")
	camp.shake = 0.5
	front.start(16.0, false)
	create_tween().tween_property(front, "position:x", -12.0, 4.5)
	strength = 0.5
	await say("The wind has learned your name.")
	sounds.cue(&"quake")
	camp.shake = 0.8
	camp.shot(Vector3(-6.4, 1.7, 11.0), Vector3(-8.0, 2.3, 0), 0.9)
	await say("Run.", "", 0.1)
	story.scene(false)
	story.hint("flee")
	front.start(LEAD)


func restore(from: float) -> void:
	super(from)
	for c: Crust3D in _crusts:
		c.reset()
	front.start(LEAD)


func tick(delta: float) -> void:
	var x := hero.position.x
	var gap := x - front.position.x
	strength = move_toward(strength, 0.0 if _shut else clampf(1.25 - gap * 0.07, 0.25, 1.0), delta)
	super(delta)
	if not story.busy or hero.state == Hero3D.State.DEAD:
		front.tick(delta)
	for c: Crust3D in _crusts:
		c.tick(delta)
	if front.running and not _shut:
		camp.shake = maxf(camp.shake, clampf(0.34 - gap * 0.045, 0.05, 0.28))
		if fmod(clock, 0.25) < delta:
			camp.puff(Vector3(x - 1.0, 0, 0.4), 1.0)
	if x > GATE + 1.0 and not _shut:
		_shut = true
		_close()
	if _fall >= 0.0:
		_fall = minf(1.0, _fall + delta * 2.4)
		_slab.position.y = 2.9 * (1.0 - _fall * _fall)
	if _scrap:
		_scrap.step(delta)


func _close() -> void:
	front.running = false
	camp.rise = 0.0
	camp.ahead = 1.5
	_way.solid = true
	_fall = 0.0
	story.scene(true)
	hero.stroll(74.4)
	sounds.cue(&"gate")
	await wait(0.42)
	sounds.cue(&"thud")
	camp.shake = 0.9
	for i: int in 3:
		camp.puff(Vector3(GATE - 0.6 + i * 0.6, 0, 0.7), 1.0)
	echo.vanish()
	create_tween().tween_method(front.thin, 1.0, 0.0, 3.5)
	camp.shot(Vector3(72.6, 1.9, 8.4), Vector3(72.0, 1.7, 0), 1.6)
	await say("Behind you, the storm beat against the gate, and then it was still.", "", 0.8)
	hero.facing = 1.0
	_scrap = Scarf.new()
	_scrap.dye = Color(1.0, 0.06, 0.04)
	_scrap.wide = 1.7
	_scrap.material_override = hero._scarf.material_override
	_scrap.root = hero.position + Vector3(3.2, 4.2, 0.3)
	camp.here.add_child(_scrap)
	create_tween().tween_property(_scrap, "root", hero.position + Vector3(0.52, 0.98, 0.28), 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sounds.cue(&"whisper")
	camp.shot(hero.position + Vector3(0.9, 1.5, 4.2), hero.position + Vector3(0.5, 1.15, 0), 3.0)
	await say("The wind had left one thing behind. A scrap of red cloth.", "", 0.6)
	await say("His scarf... He took off his scarf.", "You", 0.6)
	await say("Eli no longer remembers who gave it to him.", "", 0.9)
	sounds.theme()
	camp.shot(Vector3(79.0, 3.4, 15.0), Vector3(85.0, 9.5, -40.0), 6.0)
	await say("And there, at the end of the road, stood a palace made of mirrors.", "", 1.6)
	camp.shot(Vector3(75.4, 1.5, 4.4), Vector3(74.5, 1.15, 0), 2.4)
	await say("Then I'll go in there and remind you.", "You", 1.0)
	screen.fade(1.0, 2.8)
	await wait(3.0)
	story.finish()
