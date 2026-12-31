class_name PushStone3D
extends Node3D
## A heavy block the hero shoves along the ground, to climb on.

const SIDE := 0.95
const TOP := 1.35

var camp: Camp3D
var sounds: Sounds
var speed: float = 0.0
## Sunk in the sand: it does not move.
var held: bool = false
var _home: float
var _span: Vector2
var _block: Course.Block
var _look: ShaderMaterial
var _dark: ShaderMaterial
var _lean: float = 0.0
var _grind: float = 0.0
var _part: MeshInstance3D


func _init(of: Camp3D, noise: Sounds, x: float, span: Vector2) -> void:
	camp = of
	sounds = noise
	_home = x
	_span = span
	_part = camp.prop("PushStone")
	_look = _part.material_override
	_dark = camp.shade(_part, 0.0)
	_block = camp.course.add(Rect2(0, 0, SIDE, SIDE))
	reset()


func reset() -> void:
	speed = 0.0
	_move_to(_home)


func _move_to(x: float) -> void:
	_part.position = Vector3(x, 0.0, 0.0)
	_block.box.position = Vector2(x - SIDE * 0.5, 0.0)
	var sun := camp.course.sun_at(x)
	_look.set_shader_parameter("reach", sun)
	_dark.set_shader_parameter("dark", 0.6 * sun)


func tick(delta: float) -> void:
	var hero := camp.hero
	var axis := Input.get_axis(&"move_left", &"move_right") if hero.awake else 0.0
	var gap := (_part.position.x - hero.position.x) * signf(axis) - SIDE * 0.5 - Figure3D.HALF
	var leaning := not held and absf(axis) > 0.1 and hero.grounded and hero.state == Hero3D.State.FREE and hero.position.y < 0.2 and gap > -0.12 and gap < 0.09
	_lean = _lean + delta if leaning else 0.0
	speed = move_toward(speed, signf(axis) * TOP if _lean > 0.16 else 0.0, delta * (3.7 if _lean > 0.16 else 7.0))
	hero.stone = self if leaning else null
	var x := clampf(_part.position.x + speed * delta, _span.x, _span.y)
	if is_equal_approx(x, _part.position.x):
		speed = 0.0
		return
	_grind -= delta
	if _grind <= 0.0:
		_grind = 0.42
		sounds.cue(&"stone")
		camp.puff(Vector3(x + signf(speed) * 0.5, 0, 0.4), 0.8)
	_move_to(x)
	_part.rotation.z = -0.012 * signf(speed) * absf(sin(x * 9.0))


func is_short() -> bool:
	return _part.position.x < _span.y - 0.05
