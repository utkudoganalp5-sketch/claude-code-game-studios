class_name Collector3D
extends Node3D
## A Collector of the caravan. Nothing kills it. It sees only shadows: whoever stands in the light
## before it has theirs drawn out on its hook. The dark is safety.

signal began(prey: Figure3D)
signal took(prey: Figure3D)

const SIGHT := 8.6
const PACE := 1.45
const TURN := 1.6
const PULL := 1.9
const DECOY := 8.0
const FORGIVE := 0.12

var facing: float = -1.0
var prey: Figure3D
var pulled: float = 0.0
var turning: float = 0.0
var _camp: Camp3D
var _sounds: Sounds
var _home: Vector2 ## walks between these two; the same twice: stands guard
var _first: float
var _lost: float = 0.0
var _clock: float = 0.0
var _body: MeshInstance3D
var _eyes: MeshInstance3D
var _gaze: MeshInstance3D
var _rope: MeshInstance3D
var _yaw: float = 0.0


func _init(camp: Camp3D, sounds: Sounds, home: Vector2, way: float) -> void:
	_camp = camp
	_sounds = sounds
	_home = home
	_first = way
	_body = camp.prop("Collector")
	_eyes = camp.prop("CollectorEyes")
	(_eyes.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(5, 5, 7))
	_gaze = _sheet(Vector2(SIGHT, 3.0), 0.0)
	_rope = _sheet(Vector2(1.0, 0.62), 1.0)
	restart()


func _sheet(size: Vector2, rope: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 24
	plane.center_offset = Vector3(size.x * 0.5, 0, 0)
	part.mesh = plane
	var look := ShaderMaterial.new()
	look.shader = load("res://src/gaze.gdshader")
	look.set_shader_parameter("grain", Camp3D.grain)
	look.set_shader_parameter("rope", rope)
	part.material_override = look
	_camp.here.add_child(part)
	return part


func restart() -> void:
	_let_go()
	facing = _first
	turning = 0.0
	position.x = _home.x if _first > 0.0 else _home.y
	_yaw = 0.0 if _first > 0.0 else PI


func sees(who: Figure3D) -> bool:
	if not who.visible or (who is Hero3D and ((who as Hero3D).state == Hero3D.State.DEAD or not (who as Hero3D).awake)) or (who is Echo3D and not (who as Echo3D).is_solid()):
		return false
	var gap := who.position.x - position.x
	return gap * facing > 0.0 and absf(gap) < SIGHT and absf(who.position.y) < 2.0 and _camp.course.sun_at(who.position.x) > 0.5


## Seconds until it could face the other way.
func turns_in() -> float:
	var left := (_home.y - position.x) if facing > 0.0 else (position.x - _home.x)
	return (TURN - turning if turning > 0.0 else TURN + left / PACE) if _home.x != _home.y else INF


func tick(delta: float) -> void:
	_clock += delta
	if prey:
		_pull(delta)
	else:
		pulled = maxf(0.0, pulled - delta)
		for who: Figure3D in [_camp.echo, _camp.hero]:
			if prey == null and sees(who):
				prey = who
				_lost = 0.0
				pulled = 0.0
				_sounds.cue(&"chain")
				_sounds.cue(&"pull")
				began.emit(who)
		if prey == null and _home.x != _home.y:
			var goal := _home.y if facing > 0.0 else _home.x
			position.x = move_toward(position.x, goal, PACE * delta)
			if is_equal_approx(position.x, goal):
				turning += delta
				if turning > TURN:
					turning = 0.0
					facing = -facing
	_yaw = lerp_angle(_yaw, 0.0 if facing > 0.0 else PI, 1.0 - exp(-delta * 5.0))
	var up := 0.05 * sin(_clock * 1.7)
	for part: MeshInstance3D in [_body, _eyes]:
		part.position = Vector3(position.x, up, -0.75)
		part.rotation = Vector3(0, _yaw, 0.05 * sin(_clock * 1.1) - (0.12 if prey else 0.0))
	_gaze.position = Vector3(position.x, 0.07, -0.1)
	_gaze.rotation.y = 0.0 if facing > 0.0 else PI
	(_gaze.material_override as ShaderMaterial).set_shader_parameter("strong", 1.5 if prey else 0.95)
	_rope.visible = prey != null
	if prey:
		var hook := position.x + facing * 0.7
		var gap := hook - prey.position.x
		_rope.position = Vector3(prey.position.x, 0.08, 0.05)
		_rope.rotation.y = 0.0 if gap > 0.0 else PI
		_rope.scale = Vector3(maxf(0.05, absf(gap) * clampf(pulled * 3.0 + 0.25, 0.0, 1.0)), 1, 1.0 - 0.5 * pulled)


func _pull(delta: float) -> void:
	_lost = 0.0 if sees(prey) else _lost + delta
	if _lost > FORGIVE:
		_let_go()
		return
	pulled += delta / (PULL if prey is Hero3D else DECOY)
	if prey is Hero3D:
		(prey as Hero3D).drag = 0.5
	if pulled >= 1.0:
		var gone := prey
		_let_go()
		took.emit(gone)


func _let_go() -> void:
	if prey is Hero3D:
		(prey as Hero3D).drag = 1.0
	prey = null
	pulled = 0.0
