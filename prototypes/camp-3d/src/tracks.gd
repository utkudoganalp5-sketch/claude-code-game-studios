class_name Tracks3D
extends MultiMeshInstance3D
## The marks of one reading, glowing in the sand.

var _look := ShaderMaterial.new()


func _init(marks: Array, x: float, grain: Texture2D) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.56, 0.56)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = marks.size()
	for i: int in marks.size():
		var m: Array = marks[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(m[2])), Vector3(x + m[0], 0.062 + 0.0004 * i, m[1])))
		multimesh.set_instance_custom_data(i, Color(m[3], m[4], i, fmod(i * 0.37, 1.0)))
	_look.shader = load("res://src/print.gdshader")
	_look.set_shader_parameter("grain", grain)
	material_override = _look
	show_part(99.0, 0.42)


## How many marks are uncovered, and how strongly they shine.
func show_part(front: float, strength: float) -> void:
	_look.set_shader_parameter("front", front)
	_look.set_shader_parameter("strength", strength)


func fade(from: float, to: float, seconds: float) -> void:
	create_tween().tween_method(func(k: float) -> void: _look.set_shader_parameter("strength", k), from, to, seconds)
