class_name Scarf
extends MeshInstance3D
## The scarf's tail: a ribbon of points that hang on the neck and fly in the wind.

const COUNT := 15
const LINK := 0.066
var root: Vector3
var side: Vector3 = Vector3.BACK
var drag: Vector3
var wide: float = 1.0
var dye := Color(0.02, 0.46, 0.34)
var _at := PackedVector3Array()
var _old := PackedVector3Array()
var _mesh := ImmediateMesh.new()
var _clock := 0.0


func _ready() -> void:
	mesh = _mesh
	top_level = true
	global_transform = Transform3D.IDENTITY # its points are places in the world
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


func step(delta: float) -> void:
	_clock += delta
	if _at.is_empty():
		for i: int in COUNT:
			_at.append(root + Vector3(-LINK * i, -0.02 * i, 0.0))
		_old = _at.duplicate()
	var wind := Vector3(-3.4 - 1.6 * sin(_clock * 0.8), 0.4, 0.0) + drag
	for i: int in range(1, COUNT):
		var flow := Vector3(0.0, 2.6 * sin(_clock * 5.2 - i * 0.62), 2.4 * sin(_clock * 3.7 - i * 0.5 + 1.0)) * (0.35 + i * 0.09)
		var speed := (_at[i] - _old[i]) * 0.955
		_old[i] = _at[i]
		_at[i] += speed + (Vector3(0, -3.6, 0) + wind * 1.7 + flow * wind.length() * 0.33) * delta * delta
	for turn: int in 10:
		_at[0] = root
		for i: int in range(1, COUNT):
			var gap := _at[i] - _at[i - 1]
			var fix := gap * (1.0 - LINK / maxf(gap.length(), 0.001))
			if i > 1:
				_at[i - 1] += fix * 0.5
				_at[i] -= fix * 0.5
			else:
				_at[i] -= fix
	_draw()


func _draw() -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material_override)
	for i: int in COUNT:
		var along := (_at[mini(i + 1, COUNT - 1)] - _at[maxi(i - 1, 0)]).normalized()
		var across := (side + Vector3(0, 0.55 * sin(_clock * 2.4 - i * 0.45), 0)).slide(along).normalized()
		var half := across * wide * lerpf(0.045, 0.075, i / float(COUNT))
		_mesh.surface_set_color(dye * (0.75 + 0.35 * sin(i * 1.1) * 0.5))
		_mesh.surface_set_normal(along.cross(across))
		_mesh.surface_add_vertex(_at[i] - half)
		_mesh.surface_set_color(dye)
		_mesh.surface_set_normal(along.cross(across))
		_mesh.surface_add_vertex(_at[i] + half)
	_mesh.surface_end()
