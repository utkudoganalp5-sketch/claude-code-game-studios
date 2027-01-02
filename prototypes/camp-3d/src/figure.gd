class_name Figure3D
extends Node3D
## A body on the model's bones: planted feet, weight, a flat shadow. Who it is decides the rest.

signal stepped(at: Vector3, left: bool, hard: float)

const BONE := 0.38
const FEET: Array[String] = ["L", "R"]
const HALF := 0.2

@export var walk_speed: float = 1.45
@export var run_speed: float = 3.7
@export var gravity: float = 15.0
@export var turn_speed: float = 11.0

var course: Course
var velocity := Vector2.ZERO
var facing: float = 1.0
var grounded: bool = true
var tall: float = 1.5
## The pose, each 0..1: knees bent, body tucked into a ball, and how far it is hurt back.
var crouch: float = 0.0
var tuck: float = 0.0
var spin: float = 0.0
var lean: float = 0.0
## How far the face turns out of the walking direction, to where it is seen.
var look: float = 0.0
var skin: ShaderMaterial

var _yaw: float = 0.0
var _phase: float = 0.0
var _clock: float = 0.0
var _air: float = 0.0
var _go: float = 0.0
var _run: float = 0.0
var _squash: float = 0.0
var _down: Array[bool] = [true, true]
var _bones: Skeleton3D
var _poses: Dictionary[String, Transform3D] = {}
var _bone: Dictionary[String, int] = {}
var _shadow: ShaderMaterial


## Reads the bones and dresses every part in one material and its shadow on the ground.
func dress(grain: Texture2D) -> void:
	_bones = find_children("*", "Skeleton3D", true, false)[0]
	for i: int in _bones.get_bone_count():
		_bone[_bones.get_bone_name(i)] = i
	skin = ShaderMaterial.new()
	skin.shader = load("res://src/figure.gdshader")
	skin.set_shader_parameter("grain", grain)
	skin.set_shader_parameter("weave", load("res://models/cloth.png"))
	_shadow = ShaderMaterial.new()
	_shadow.shader = load("res://src/shadow.gdshader")
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if part is Scarf:
			continue
		part.material_override = skin
		part.extra_cull_margin = 2.0
		var flat := part.duplicate() as MeshInstance3D
		flat.material_override = _shadow
		flat.extra_cull_margin = 6.0
		if part.name.begins_with("Staff"):
			part.add_child(flat)
			flat.transform = Transform3D.IDENTITY
		else:
			part.add_sibling(flat)


## Falls, walks and stops at stone. Returns whether something stopped it.
func travel(delta: float) -> bool:
	_clock += delta
	var hit := false
	var to := position.x + velocity.x * delta
	if course.is_blocked(to, position.y, tall, HALF):
		velocity.x = 0.0
		hit = true
	else:
		position.x = to
	velocity.y -= gravity * (1.35 if velocity.y < 0.0 else 1.0) * delta
	position.y += velocity.y * delta
	var ground := course.floor_at(position.x, position.y - minf(0.0, velocity.y) * delta)
	var was := grounded
	grounded = position.y <= ground + 0.001 and velocity.y <= 0.0
	if grounded:
		if not was:
			_squash = clampf(-velocity.y / 9.0, 0.0, 1.0)
			landed(-velocity.y)
		position.y = ground
		velocity.y = 0.0
	_slide_out()
	return hit


## A body that comes down half over an edge: a low one it steps onto, from a high one it slips off.
func _slide_out() -> void:
	if not course.is_blocked(position.x, position.y, tall, HALF):
		return
	if velocity.y <= 0.0:
		for i: int in range(1, 13):
			if not course.is_blocked(position.x, position.y + i * 0.02, tall, HALF):
				position.y += minf(i * 0.02, 0.08)
				velocity.y = 0.0
				grounded = true
				return
	for i: int in range(1, 40):
		for way: float in [-1.0, 1.0]:
			if not course.is_blocked(position.x + way * i * 0.02, position.y, tall, HALF):
				position.x += way * minf(i * 0.02, 0.06)
				if velocity.x * way < 0.0:
					velocity.x = 0.0
				return


## Called with the speed of a landing.
func landed(_speed: float) -> void:
	pass


## The rest of the look: turns, poses and lights the body.
func show_body(delta: float) -> void:
	_yaw = move_toward(_yaw, 0.0 if facing > 0.0 else -PI, delta * turn_speed)
	rotation.y = _yaw
	_squash = move_toward(_squash, 0.0, delta * 3.5)
	_air = move_toward(_air, 0.0 if grounded else 1.0, delta * 9.0)
	var speed := absf(velocity.x)
	_go = move_toward(_go, smoothstep(0.0, 0.7, speed) if grounded else 0.0, delta * 8.0)
	_run = smoothstep(walk_speed * 1.1, run_speed * 0.92, speed)
	_pose()
	var ground := course.floor_at(position.x, position.y)
	var sun := course.sun_at(position.x)
	skin.set_shader_parameter("sun", sun)
	_shadow.set_shader_parameter("dark", sun * 0.62)
	_shadow.set_shader_parameter("ground", ground)


func _rest(bone: String) -> Transform3D:
	return _bones.get_bone_global_rest(_bone[bone])


## Turns a bone to an angle in the walking plane, and hangs it on its parent.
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


func _pose() -> void:
	if tuck > 0.5:
		_ball()
		return
	var speed := absf(velocity.x)
	var reach := lerpf(0.70, 0.96, _run)
	var stance := lerpf(0.61, 0.37, _run)
	_phase = fposmod(_phase + signf(velocity.x * facing) * speed * get_physics_process_delta_time() / (reach / stance), 1.0)
	var beat := cos(_phase * TAU * 2.0)
	var breath := sin(_clock * 1.7)
	var still := 1.0 - _go
	var low := crouch * 0.40 + _squash * 0.16
	var bob := lerpf(0.004 * breath - 0.006, lerpf(-0.046 - 0.016 * beat, -0.085 + 0.034 * cos(_phase * TAU * 2.0 - 2.4), _run), _go) - low
	var sway := sin(_phase * TAU) * _go
	var tip := lean - lerpf(0.0, lerpf(0.055, 0.27, _run), _go) - 0.35 * _squash - _air * 0.10 * signf(velocity.x * facing)
	_put("hips", tip * 0.35, 0.10 * sway, Vector3(-0.10 * crouch, bob, 0.0))
	_put("spine", tip * 0.7 - 0.01 * breath * still, 0.02 * sway)
	_torso(tip, breath * still, sway)
	for i: int in 2:
		_leg(i, reach, stance)
	_arms(tip)


func _torso(tip: float, breath: float, sway: float) -> void:
	_put("chest", tip - 0.012 * breath, -lerpf(0.10, 0.2, _run) * sway)
	_put("head", tip * 0.25 - 0.04 + 0.02 * breath, -0.05 * sway - look * cos(_yaw))


func _leg(i: int, reach: float, stance: float) -> void:
	var s := FEET[i]
	var p := fposmod(_phase + 0.5 * i, 1.0)
	var foot := Vector2.ZERO
	var pitch := 0.0
	if p < stance:
		var k := p / stance
		foot.x = reach * (0.5 - k)
		var off := smoothstep(0.62, 1.0, k)
		pitch = lerpf(0.22 * (1.0 - _run), 0.0, smoothstep(0.0, 0.16, k)) - 0.62 * off
		foot.y = 0.16 * sin(0.62 * off)
	else:
		var k := (p - stance) / (1.0 - stance)
		foot.x = reach * (smoothstep(0.0, 1.0, k) - 0.5)
		foot.y = 0.093 * (1.0 - k) * (1.0 - k) + lerpf(0.055, 0.27, _run) * sin(PI * pow(k, lerpf(1.0, 0.75, _run)))
		pitch = lerpf(-0.62 - 0.5 * _run, 0.22 * (1.0 - _run), smoothstep(0.0, 0.85, k))
	var rest := Vector2((0.075 - 0.13 * i) * (1.0 + 1.6 * crouch), 0.0)
	foot = rest.lerp(foot + Vector2(0.03 + 0.05 * _run, 0.0), _go)
	pitch *= _go
	# in the air one knee leads, the other leg trails; both reach down to land
	var rise := clampf(velocity.y / 4.0, -1.0, 1.0)
	var flying := Vector2(0.20, 0.34 + 0.10 * rise) if i == 0 else Vector2(-0.26, 0.14 + 0.10 * rise)
	foot = foot.lerp(flying, _air)
	pitch = lerpf(pitch, -0.35 if i == 0 else -0.8, _air)
	var hip := _poses["hips"] * (_rest("hips").affine_inverse() * _rest("thigh" + s).origin)
	var way := foot + Vector2(0.0, 0.08) - Vector2(hip.x, hip.y)
	var far := clampf(way.length(), 0.3, BONE * 2.0 - 0.004)
	var one := atan2(way.x, -way.y) + acos(far / (2.0 * BONE))
	var knee := Vector2(sin(one), -cos(one)) * BONE
	var two := way.normalized() * far - knee
	_put("thigh" + s, one)
	_put("shin" + s, atan2(two.x, -two.y))
	_put("foot" + s, pitch)
	var down := grounded and (p < stance * 0.7 or _go < 0.3)
	if down and not _down[i]:
		stepped.emit(global_transform * Vector3(foot.x, 0.0, _rest("foot" + s).origin.z), i == 0, _run)
	_down[i] = down


## Arms that swing against the legs.
func _arms(tip: float) -> void:
	for i: int in 2:
		var way := 1.0 if i == 0 else -1.0
		var free := way * sin(_phase * TAU - 0.35) * _go
		_put("arm" + FEET[i], 0.06 - free * lerpf(0.42, 0.85, _run) + tip * 0.3 + 1.1 * _air, 0.0, Vector3.ZERO, -0.07 * way)
		_put("fore" + FEET[i], 0.24 - free * lerpf(0.4, 0.8, _run) + 1.05 * _run + 0.1 * _go + 1.5 * _air, 0.0, Vector3.ZERO, -0.03 * way)
		_put("hand" + FEET[i], 0.3 + 1.0 * _run - free * 0.4)


## Curled up and rolling over the ground.
func _ball() -> void:
	var heart := Vector2(0.10, 0.16).rotated(-spin)
	_put("hips", -spin, 0.0, Vector3(-heart.x, 0.40 - heart.y - _rest("hips").origin.y, 0.0))
	_put("spine", -spin - 0.55)
	_put("chest", -spin - 1.15)
	_put("head", -spin - 1.7)
	for i: int in 2:
		_put("thigh" + FEET[i], 2.15 - spin - 0.25 * i)
		_put("shin" + FEET[i], -0.55 - spin - 0.2 * i)
		_put("foot" + FEET[i], -0.4 - spin)
		_put("arm" + FEET[i], 1.0 - spin)
		_put("fore" + FEET[i], 2.1 - spin)
		_put("hand" + FEET[i], 2.4 - spin)
