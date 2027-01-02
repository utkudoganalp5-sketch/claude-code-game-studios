class_name WindShutter3D
extends Struck3D
## A shutter over a wind shaft. A blow on its wheel opens it, and the wind lifts whoever stands above.
## It falls shut again, unless somebody holds the wheel.

const HALF := 0.72
const LIFT := 5.3

var shaft: float
var ground: float
var openness: float = 0.0
## Who leans on the wheel.
var holder: Echo3D
var _height: float
var _time: float
var _always: bool
var _left: float = 0.0
var _kick: float = 0.0
var _place: PlaceCity
var _wheel: MeshInstance3D
var _leaves: Array[MeshInstance3D] = []
var _air := MeshInstance3D.new()
var _look := ShaderMaterial.new()


func _init(place: PlaceCity, at: float, over: float, height: float, seconds: float, always: bool, from: float) -> void:
	_place = place
	x = at
	shaft = over
	_height = height
	_time = seconds
	_always = always
	var camp := place.camp
	ground = from
	var foot := camp.course.floor_at(at, from + 0.1) if from > -1.0 or at < 4.0 else 0.0
	camp.prop("ShaftFrame").position = Vector3(shaft, ground, 0)
	for way: float in [-1.0, 1.0]:
		var leaf := camp.prop("Leaf")
		leaf.position = Vector3(shaft + way * 0.5, ground + 0.07, 0)
		leaf.rotation.y = 0.0 if way < 0.0 else PI
		_leaves.append(leaf)
	if not always:
		camp.prop("WheelPost").position = Vector3(at, foot, -0.5)
		_wheel = camp.prop("Wheel")
		_wheel.position = Vector3(at, foot + 1.32, -0.34)
		camp.hero.things.append(self)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.9, height + 1.0)
	_air.mesh = sheet
	_look.shader = load("res://src/updraft.gdshader")
	_look.set_shader_parameter("grain", Camp3D.grain)
	_air.material_override = _look
	_air.position = Vector3(shaft, ground + height * 0.5 + 0.5, 0.35)
	camp.here.add_child(_air)
	reset()


func reset() -> void:
	_left = 0.0
	openness = 1.0 if _always else 0.0
	_show()


func struck() -> void:
	_left = _time
	_kick = 1.0
	_place.sounds.cue(&"gate")
	_place.camp.puff(Vector3(shaft, ground, 0.3), 1.0)


func is_held() -> bool:
	return holder != null and holder.is_solid() and absf(holder.position.x - x) < 0.75


func is_open() -> bool:
	return _always or _left > 0.0 or is_held()


## Whether a point is in the rising wind.
func lifts(at: Vector3) -> bool:
	return openness > 0.5 and absf(at.x - shaft) < HALF + 0.1 and at.y > ground - 0.2 and at.y < ground + _height


func tick(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_kick = maxf(0.0, _kick - delta * 2.0)
	openness = move_toward(openness, 1.0 if is_open() else 0.0, delta * 4.0)
	var hero := _place.hero
	if hero.state != Hero3D.State.DEAD and lifts(hero.position):
		hero.velocity.y = move_toward(hero.velocity.y, LIFT, 60.0 * delta)
		hero.grounded = false
	_show()


func _show() -> void:
	for i: int in 2:
		_leaves[i].rotation.z = (-1.35 if i == 0 else 1.35) * openness
	if _wheel:
		_wheel.rotation.z = -(openness * 2.4 + _kick * 0.5)
		(_wheel.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(1.7, 1.55, 1.3) * (1.0 + 1.2 * maxf(_kick, openness * 0.5)))
	_air.visible = openness > 0.02
	_look.set_shader_parameter("open", openness)
