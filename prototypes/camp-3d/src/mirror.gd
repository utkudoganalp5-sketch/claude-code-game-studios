class_name Mirror3D
extends Node3D
## A brass mirror on a post. A staff turns it; it throws the moonlight to the next of its spots.

const TURN := 0.45

var x: float
## Which spot it shines on. The first is where it rests.
var aim: int = 0
var power: float = 0.0
var needs_light: bool = false
var _night: PlaceNight
var _aims: Array[Vector2] = [] ## offset from the mirror, half width
var _disc: MeshInstance3D
var _beam: Beam3D
var _now: Vector2
var _from: Vector2
var _turning: float = 1.0
var _ring: float = 0.0


func _init(place: PlaceNight, at: float, aims: Array[Vector2], waits: bool = false) -> void:
	_night = place
	x = at
	_aims = aims
	needs_light = waits
	_now = aims[0]
	var post := place.camp.prop("MirrorPost")
	post.position = Vector3(at, 0, -0.42)
	_disc = place.camp.prop("MirrorDisc")
	_disc.position = Vector3(at, 1.36, -0.42)
	(_disc.material_override as ShaderMaterial).set_shader_parameter("worn", 0.2)
	_beam = Beam3D.new(place.camp, _disc.position, 0.34)
	place.camp.hero.things.append(self)


func struck() -> void:
	turn_to((aim + 1) % _aims.size())
	_ring = 1.0
	_night.camp.puff(_disc.position, 0.3)


func turn_to(which: int) -> void:
	if which == aim:
		return
	aim = which
	_from = _now
	_turning = 0.0
	_night.sounds.cue(&"mirror")


## Its light: middle, half width, strength.
func pool() -> Vector3:
	return Vector3(x + _now.x, _now.y, power)


func tick(delta: float) -> void:
	_turning = minf(1.0, _turning + delta / TURN)
	_ring = move_toward(_ring, 0.0, delta * 1.4)
	if _turning < 1.0:
		_now = _from.lerp(_aims[aim], smoothstep(0.0, 1.0, _turning))
	else:
		_now = _aims[aim]
	var fed := not needs_light or _night.light_on(x, self) > 0.5
	power = move_toward(power, 1.0 if fed else 0.0, delta * 5.0)
	_beam.lie(x + _now.x, _now.y, power, 0.34)
	var way := 1.0 if _now.x >= 0.0 else -1.0
	var low := atan2(1.36, absf(_now.x))
	_disc.rotation = Vector3(0.06 * sin(_ring * 40.0) * _ring, lerpf(-0.5, PI + 0.5, 0.0 if way > 0.0 else 1.0), -low * 0.55)
	(_disc.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3.ONE * (1.3 + 2.4 * power))
