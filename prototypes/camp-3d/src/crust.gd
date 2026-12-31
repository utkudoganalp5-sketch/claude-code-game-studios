class_name Crust3D
extends Node3D
## Dry crust over nothing: it gives way shortly after a foot lands on it, then forms again.

const WIDE := 1.26
const HOLD := 0.6
const BACK := 2.6

var camp: Camp3D
var sounds: Sounds
## Only what is here can break.
var here: bool = true
var _block: Course.Block
var _part: MeshInstance3D
var _x: float
var _time: float = -1.0 ## below 0: whole


func _init(of: Camp3D, noise: Sounds, x: float) -> void:
	camp = of
	sounds = noise
	_x = x
	_part = camp.prop("Crust")
	_block = camp.course.add(Rect2(x - WIDE * 0.5, -0.22, WIDE, 0.22))
	reset()


func reset() -> void:
	_time = -1.0
	_block.solid = here
	_part.position = Vector3(_x, 0, 0)
	_part.rotation = Vector3.ZERO
	_part.visible = here


func stand(on: bool) -> void:
	here = on
	reset()


func tick(delta: float) -> void:
	if not here:
		return
	var hero := camp.hero
	if _time < 0.0:
		if hero.grounded and absf(hero.position.x - _x) < WIDE * 0.5 + Figure3D.HALF * 0.8 and absf(hero.position.y) < 0.1:
			_time = 0.0
			sounds.cue(&"crumble")
		return
	_time += delta
	if _time < HOLD:
		_part.position = Vector3(_x + 0.015 * sin(_time * 70.0), 0.01 * sin(_time * 53.0), 0)
	elif _block.solid:
		_block.solid = false
		camp.puff(Vector3(_x, -0.1, 0.3), 1.0)
	else:
		var fall := _time - HOLD
		_part.position.y = -7.0 * fall * fall
		_part.rotation.z = fall * 0.5
		_part.visible = fall < 1.0
		if fall > BACK and (absf(hero.position.x - _x) > WIDE or hero.position.y > 0.6):
			reset()
