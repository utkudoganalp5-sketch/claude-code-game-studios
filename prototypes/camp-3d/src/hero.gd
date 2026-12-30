class_name Hero3D
extends Node3D
## Walks the model: feet are planted where they land, the rest of the body follows from them.

signal stepped(at: Vector3, left: bool, hard: float)

const BONE := 0.38
const WALK := 1.15
const RUN := 3.5
const FEET: Array[String] = ["L", "R"]
var want: float = 0.0 ## -1..1, the stick
var velocity: float = 0.0
var facing: float = 1.0
var _yaw := 0.0
var _phase := 0.0
var _clock := 0.0
var _down: Array[bool] = [true, true]
var _bones: Skeleton3D
var _staff: Node3D
var _scarf := Scarf.new()
var _poses: Dictionary[String, Transform3D] = {}
var _bone: Dictionary[String, int] = {}


func _ready() -> void:
	_bones = find_children("*", "Skeleton3D", true, false)[0]
	for i: int in _bones.get_bone_count():
		_bone[_bones.get_bone_name(i)] = i
	_staff = find_child("Staff*", true, false)
	_staff.top_level = true
	add_child(_scarf)
	_scarf.material_override = (load("res://src/camp.gd") as GDScript).call("painted", 0.85, 0.0)


func _physics_process(delta: float) -> void:
	_clock += delta
	var goal := want * (WALK if absf(want) < 0.6 else RUN)
	velocity = move_toward(velocity, goal, delta * (5.0 if goal != 0.0 else 7.0))
	if absf(velocity) > 0.05:
		facing = signf(velocity)
	global_position.x = clampf(global_position.x + velocity * delta, -11.0, 12.0)
	_yaw = move_toward(_yaw, 0.0 if facing > 0.0 else -PI, delta * 9.0)
	rotation.y = _yaw
	_pose(delta)
	var neck := _bones.global_transform * (_poses["chest"] * (_rest("chest").affine_inverse() * Vector3(-0.09, 1.37, 0.0)))
	_scarf.root = neck
	_scarf.side = global_basis.z
	_scarf.drag = Vector3(-velocity * 1.1, 0, 0)
	_scarf.step(delta)


func _rest(bone: String) -> Transform3D:
	return _bones.get_bone_global_rest(_bone[bone])


## Turns a bone by an angle in the walking plane, and hangs it on its parent.
func _put(bone: String, angle: float, twist: float = 0.0, lift: Vector3 = Vector3.ZERO, out: float = 0.0) -> void:
	var rest := _rest(bone)
	var up := _bones.get_bone_parent(_bone[bone])
	var at := rest.origin + lift
	if up >= 0:
		var parent := _bones.get_bone_name(up)
		at = _poses[parent] * (_rest(parent).affine_inverse() * rest.origin) + lift
	var turn := Basis(Vector3.UP, twist) * Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, out)
	_poses[bone] = Transform3D(turn * rest.basis, at)
	_bones.set_bone_global_pose(_bone[bone], _poses[bone])


func _pose(delta: float) -> void:
	var speed := absf(velocity)
	var go := smoothstep(0.0, 0.7, speed)
	var run := smoothstep(WALK * 1.1, RUN * 0.92, speed)
	var reach := lerpf(0.64, 0.92, run)
	var stance := lerpf(0.61, 0.37, run)
	_phase = fposmod(_phase + speed * delta / (reach / stance), 1.0)
	var beat := cos(_phase * TAU * 2.0)
	var breath := sin(_clock * 1.7)
	var bob := lerpf(0.004 * breath - 0.006, lerpf(-0.046 - 0.016 * beat, -0.085 + 0.034 * cos(_phase * TAU * 2.0 - 2.4), run), go)
	var sway := sin(_phase * TAU) * go
	var lean := -lerpf(0.0, lerpf(0.055, 0.27, run), go)
	_put("hips", lean * 0.35, 0.10 * sway, Vector3(0.0, bob, 0.0))
	_put("spine", lean * 0.7 - 0.01 * breath * (1.0 - go), 0.02 * sway)
	_put("chest", lean - 0.012 * breath * (1.0 - go), -lerpf(0.10, 0.2, run) * sway)
	_put("head", lean * 0.25 - 0.04 + 0.02 * breath * (1.0 - go), -0.05 * sway)
	for i: int in 2:
		var s := FEET[i]
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var foot := Vector2(0.0, 0.0)
		var pitch := 0.0
		if p < stance:
			var k := p / stance
			foot.x = reach * (0.5 - k)
			var off := smoothstep(0.62, 1.0, k)
			pitch = lerpf(0.22 * (1.0 - run), 0.0, smoothstep(0.0, 0.16, k)) - 0.62 * off
			foot.y = 0.16 * sin(0.62 * off)
		else:
			var k := (p - stance) / (1.0 - stance)
			foot.x = reach * (smoothstep(0.0, 1.0, k) - 0.5)
			foot.y = 0.093 * (1.0 - k) * (1.0 - k) + lerpf(0.055, 0.27, run) * sin(PI * pow(k, lerpf(1.0, 0.75, run)))
			pitch = lerpf(-0.62 - 0.5 * run, 0.22 * (1.0 - run), smoothstep(0.0, 0.85, k))
		foot = Vector2(0.075 - 0.13 * i, 0.0).lerp(foot + Vector2(0.03 + 0.05 * run, 0.0), go)
		pitch *= go
		var hip := _poses["hips"] * (_rest("hips").affine_inverse() * _rest("thigh" + s).origin)
		var way := foot + Vector2(0.0, 0.08) - Vector2(hip.x, hip.y)
		var far := clampf(way.length(), 0.3, BONE * 2.0 - 0.004)
		var one := atan2(way.x, -way.y) + acos(far / (2.0 * BONE))
		var knee := Vector2(sin(one), -cos(one)) * BONE
		var two := way.normalized() * far - knee
		_put("thigh" + s, one)
		_put("shin" + s, atan2(two.x, -two.y))
		_put("foot" + s, pitch)
		var down := p < stance * 0.7 or go < 0.3
		if down and not _down[i]:
			stepped.emit(global_transform * Vector3(foot.x, 0.0, _rest("foot" + s).origin.z), i == 0, run)
		_down[i] = down
	# the left arm swings against its leg; the right one carries the staff
	var free := sin(_phase * TAU - 0.35) * go
	_put("armL", 0.06 - free * lerpf(0.42, 0.85, run) + lean * 0.3, 0.0, Vector3.ZERO, -0.07)
	_put("foreL", 0.24 - free * lerpf(0.4, 0.8, run) + 1.05 * run + 0.1 * go, 0.0, Vector3.ZERO, -0.03)
	_put("handL", 0.3 + 1.0 * run - free * 0.4)
	var held := sin(_phase * TAU + PI * 0.9) * go
	_put("armR", 0.18 - held * lerpf(0.16, 0.5, run), 0.0, Vector3.ZERO, 0.10)
	_put("foreR", 1.02 - held * lerpf(0.2, 0.5, run) + 0.15 * run, 0.0, Vector3.ZERO, 0.04)
	_put("handR", 1.2)
	var grip := _bones.global_transform * (_poses["handR"] * (_rest("handR").affine_inverse() * (_rest("handR").origin + Vector3(0.03, -0.05, 0.0))))
	var tilt := lerpf(0.05, lerpf(-0.10 + 0.10 * held, -0.95, run), go)
	_staff.global_transform = Transform3D(global_basis * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -0.05), grip)
