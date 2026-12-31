class_name Raft3D
extends Node3D
## A raft in a dry cistern. In the memory the water is back and carries it up.

const WIDE := 4.3
const SPEED := 1.35

var low: float
var high: float
var goal: float
var _camp: Camp3D
var _part: MeshInstance3D
var _water := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _block: Course.Block
var _clock: float = 0.0


func _init(camp: Camp3D, x: float, from: float, to: float) -> void:
	_camp = camp
	low = from
	high = to
	_part = camp.prop("Raft")
	_part.position = Vector3(x, from, 0)
	_block = camp.course.add(Rect2(x - WIDE * 0.5, from - 0.24, WIDE, 0.24))
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.9, 9.5)
	plane.subdivide_width = 14
	plane.subdivide_depth = 20
	_water.mesh = plane
	_look.shader = load("res://src/water.gdshader")
	_look.set_shader_parameter("grain", Camp3D.grain)
	_water.material_override = _look
	camp.here.add_child(_water)
	restart()


func restart() -> void:
	goal = low
	_lie(low)


func _lie(y: float) -> void:
	_part.position.y = y
	_block.box.position.y = y - 0.24
	_water.position = Vector3(_part.position.x, y - 0.17, -2.2)


func is_away() -> bool:
	return _part.position.y > low + 0.25


func tick(delta: float, shown: float) -> void:
	_clock += delta
	var hero := _camp.hero
	var y := _part.position.y
	var on := hero.grounded and absf(hero.position.x - _part.position.x) < WIDE * 0.5 + 0.1 and absf(hero.position.y - y) < 0.09
	var to := move_toward(y, goal, SPEED * delta)
	_lie(to)
	if on and to != y:
		hero.position.y = maxf(to, _camp.course.floor_at(hero.position.x, to))
	_part.rotation.z = 0.012 * sin(_clock * 1.3) * shown
	_water.visible = shown > 0.0 or y > low
	_look.set_shader_parameter("full", maxf(shown, float(y > low)))
