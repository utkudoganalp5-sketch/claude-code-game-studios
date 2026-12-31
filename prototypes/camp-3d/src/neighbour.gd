class_name Neighbour
extends RefCounted
## A Husk of the first well, and the person it was. While the bell rings, the person stands there.

const COATS: Array[Vector3] = [Vector3(2.6, 1.5, 0.7), Vector3(0.7, 1.7, 2.1), Vector3(2.3, 0.75, 0.8), Vector3(2.0, 1.9, 1.6)]

var husk: Husk3D
var person: Echo3D
var _camp: Camp3D
var _home: float
var _clock: float = 0.0


func _init(camp: Camp3D, foe: Husk3D, which: int) -> void:
	_camp = camp
	husk = foe
	_home = foe.position.x
	person = camp.add_figure(1.0 if which % 3 else 0.86)
	person.skin.set_shader_parameter("sand", Color(1, 0.7, 0.3, 0))
	person.skin.set_shader_parameter("wear", COATS[which % COATS.size()])
	_clock = which * 1.7


func turn(memory: bool) -> void:
	if husk.brain.state == SusuzBrain.State.DISSOLVE or husk.brain.health <= 0:
		if not memory:
			person.vanish()
			return
	if memory:
		_home = husk.position.x
		husk.visible = false
		person.appear(husk.position.x, -1.0, -0.55)
		person.crouch = 0.0
	elif person.visible:
		person.vanish()
		person.visible = false
		husk.visible = true
		if absf(_camp.hero.position.x - husk.position.x) < 9.0 and husk.brain.state == SusuzBrain.State.DORMANT:
			husk.hear(_camp.hero.position.x, 99.0)


## People do small things: a few steps, a look round, a look at whoever runs by.
func tick(delta: float) -> void:
	if not person.visible or person.is_leaving():
		return
	_clock += delta
	var beat := fmod(_clock, 5.0)
	if beat < delta:
		person.walk_to(_home + (0.9 if fmod(_clock, 10.0) < 5.0 else -0.4), 0.8)
	elif beat > 3.0 and absf(_camp.hero.position.x - person.position.x) < 4.0:
		person.facing = signf(_camp.hero.position.x - person.position.x)
