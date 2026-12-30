class_name Ridge3D
extends Node3D
## A ridge of sand racing along the ground from the giant's blow. Jump it.

const SPEED := 5.6
const FAR := 10.0

var camp: Camp3D
var _way: float
var _gone: float = 0.0
var _part := MeshInstance3D.new()
var _dust: float = 0.0


func _init(of: Camp3D, at: Vector3, way: float) -> void:
	camp = of
	_way = way
	position = Vector3(at.x, 0, 0)
	var hump := SphereMesh.new()
	hump.radius = 0.5
	hump.height = 1.0
	hump.radial_segments = 14
	hump.rings = 7
	_part.mesh = hump
	_part.scale = Vector3(0.75, 0.5, 2.2)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/figure.gdshader")
	m.set_shader_parameter("grain", Camp3D.grain)
	m.set_shader_parameter("sand", Color(1.0, 0.62, 0.26, 1.0))
	_part.material_override = m
	add_child(_part)
	camp.here.add_child(self)


func _physics_process(delta: float) -> void:
	position.x += _way * SPEED * delta
	_gone += SPEED * delta
	_part.scale.y = 0.5 * sin(PI * clampf(_gone / FAR, 0.04, 1.0))
	_dust -= delta
	if _dust <= 0.0:
		_dust = 0.09
		camp.puff(position + Vector3(0, 0.1, 0.5), 1.0)
	var hero := camp.hero
	if absf(hero.position.x - position.x) < 0.42 and hero.position.y < _part.scale.y * 0.75:
		hero.take_hit(position.x - _way * 0.3)
	if _gone > FAR or camp.course.is_blocked(position.x, 0.0, 0.3, 0.1):
		queue_free()
