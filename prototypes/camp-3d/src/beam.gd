class_name Beam3D
extends MeshInstance3D
## A visible shaft of moonlight between two spots.

var _look := ShaderMaterial.new()


func _init(camp: Camp3D, from: Vector3, top: float) -> void:
	var quad := QuadMesh.new()
	quad.subdivide_depth = 6
	mesh = quad
	custom_aabb = AABB(Vector3(-60, -2, -20), Vector3(140, 30, 30))
	_look.shader = load("res://src/beam.gdshader")
	_look.set_shader_parameter("grain", Camp3D.grain)
	_look.set_shader_parameter("from", from)
	material_override = _look
	_look.set_shader_parameter("wide", Vector2(top, 1.0))
	camp.here.add_child(self)


func lie(x: float, half: float, power: float, top: float) -> void:
	visible = power > 0.01 and half > 0.1
	_look.set_shader_parameter("to", Vector3(x, 0.0, 0.0))
	_look.set_shader_parameter("wide", Vector2(top, half))
	_look.set_shader_parameter("power", power)
