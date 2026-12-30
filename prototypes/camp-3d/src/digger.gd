class_name Digger3D
extends Node3D
## Something under the sand. It sees nothing, but it hears running, landing and blows, and comes there.

const FAST := 5.2
const SLOW := 0.7
const NEAR := 0.95

var home: Vector2
var angry: bool = false
var _camp: Camp3D
var _sounds: Sounds
var _mound: MeshInstance3D
var _goal: float
var _calm: float = 0.0
var _up: float = 0.0
var _clock: float = 0.0
var _rumble: float = 0.0


func _init(camp: Camp3D, sounds: Sounds, between: Vector2) -> void:
	_camp = camp
	_sounds = sounds
	home = between
	_mound = camp.prop("Mound")
	camp.hero.noise_made.connect(hear)
	restart()


func _exit_tree() -> void:
	if _camp.hero.noise_made.is_connected(hear):
		_camp.hero.noise_made.disconnect(hear)


func restart() -> void:
	angry = false
	position.x = home.y - 2.0
	_goal = home.x + 2.0
	_up = 0.0


func hear(at: float, reach: float) -> void:
	if at < home.x or at > home.y or absf(at - position.x) > reach * 2.2:
		return
	_goal = at
	_calm = 0.0
	if not angry:
		angry = true
		_sounds.cue(&"quake")


func tick(delta: float) -> void:
	_clock += delta
	_calm += delta
	if angry and _calm > 2.4:
		angry = false
	if not angry and absf(_goal - position.x) < 0.2:
		_goal = home.x + 2.0 if _goal > (home.x + home.y) * 0.5 else home.y - 2.0
	var before := position.x
	position.x = move_toward(position.x, _goal, (FAST if angry else SLOW) * delta)
	var hero := _camp.hero
	var gap := absf(hero.position.x - position.x)
	if angry:
		_rumble -= delta
		if _rumble < 0.0:
			_rumble = 0.16
			_camp.puff(Vector3(position.x, 0, 0.3), 0.8)
			_camp.shake = maxf(_camp.shake, 0.12)
		if gap < NEAR and hero.position.y < 0.5 and hero.awake and hero.state != Hero3D.State.DEAD and _calm < 1.2:
			_bite()
	_up = move_toward(_up, 1.0 if angry else 0.45, delta * 3.0)
	_mound.position = Vector3(position.x, -0.26 + 0.34 * _up + 0.02 * sin(_clock * 18.0) * _up, 0.0)
	_mound.rotation.y = 0.0 if position.x >= before else PI
	(_mound.material_override as ShaderMaterial).set_shader_parameter("reach", 0.6)


func _bite() -> void:
	_sounds.cue(&"growl")
	_camp.shake = 0.7
	for i: int in 3:
		_camp.puff(_camp.hero.position + Vector3(0.3 * (i - 1), 0.1 * i, 0.2), 1.0)
	_camp.hero.lose()
	angry = false
