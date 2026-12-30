class_name SandBridge3D
extends MultiMeshInstance3D
## The bridge Eli crossed, woken from his tracks. Each plank holds only while the sun is on it.

const PLANK := 0.4
const LINGER := 0.6

var camp: Camp3D
var awake: bool = false
var _from: float
var _hold := PackedFloat32Array()
var _blocks: Array[Course.Block] = []


func _init(of: Camp3D, from: float, to: float) -> void:
	camp = of
	_from = from
	var count := int((to - from) / PLANK)
	var plank := camp.prop("Plank")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plank.mesh
	multimesh.instance_count = count
	plank.free()
	custom_aabb = AABB(Vector3(from, -1, -1), Vector3(to - from, 2, 2))
	var look := camp.dress_in("plank")
	material_override = look
	for i: int in count:
		_hold.append(0.0)
		var at := _place(i)
		_blocks.append(camp.course.add(Rect2(at.x - PLANK * 0.5, at.y - 0.12, PLANK, 0.12), false))
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 3.7)), Vector3(at.x, at.y, 0)))
	camp.here.add_child(self)
	sleep()


func _place(i: int) -> Vector2:
	var t := (i + 0.5) / multimesh.instance_count
	return Vector2(_from + (i + 0.5) * PLANK, -0.04 - 0.16 * sin(t * PI))


func sleep() -> void:
	awake = false
	visible = false
	for b: Course.Block in _blocks:
		b.solid = false


func wake() -> void:
	awake = true
	visible = true


func tick(delta: float) -> void:
	if not awake:
		return
	for i: int in _hold.size():
		var lit := camp.course.open_at(_blocks[i].box.get_center().x) > 0.5
		_hold[i] = minf(LINGER, _hold[i] + delta * 1.4) if lit else maxf(0.0, _hold[i] - delta)
		_blocks[i].solid = _hold[i] > 0.12
		multimesh.set_instance_custom_data(i, Color(_hold[i] / LINGER, fmod(i * 0.371, 1.0), 0, 0))
