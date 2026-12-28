@tool
class_name WorldGround
extends StaticBody2D
## Solid ground from a line of points. It closes itself downward and draws a sunlit rim.

const DEPTH := 1500.0
## How deep the painted face reaches, and how wide one picture of it is.
const FACE := 150.0
const FACE_WIDTH := 600.0

@export var surface: PackedVector2Array = PackedVector2Array():
	set(value):
		surface = value
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_node_ready() or surface.size() < 2:
		return
	for child: Node in get_children():
		child.free()
	var outline := surface.duplicate()
	outline.append(Vector2(surface[-1].x, DEPTH))
	outline.append(Vector2(surface[0].x, DEPTH))
	var shape := CollisionPolygon2D.new()
	shape.polygon = outline
	add_child(shape)
	var fill := Polygon2D.new()
	fill.polygon = outline
	fill.color = SilhouetteRig.INK
	add_child(fill)
	add_child(_face())
	for rim: Array in [[7.0, Color(0.62, 0.34, 0.26, 0.5), 3.0], [2.5, Color(1.0, 0.84, 0.6, 0.85), 0.0]]:
		var line := Line2D.new()
		line.points = Transform2D(0.0, Vector2(0, rim[2])) * surface
		line.width = rim[0]
		line.default_color = rim[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(line)


## The sand's painted face, hung from every stretch that is not a wall, with stones and tufts.
func _face() -> MeshInstance2D:
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var order := PackedInt32Array()
	for i: int in surface.size() - 1:
		var a := surface[i]
		var b := surface[i + 1]
		if absf(b.y - a.y) > absf(b.x - a.x):
			continue
		var first := points.size()
		points.append_array([a, b, b + Vector2(0, FACE), a + Vector2(0, FACE)])
		places.append_array([Vector2(a.x / FACE_WIDTH, 0), Vector2(b.x / FACE_WIDTH, 0), Vector2(b.x / FACE_WIDTH, 1), Vector2(a.x / FACE_WIDTH, 1)])
		order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var face := MeshInstance2D.new()
	if points.is_empty():
		return face
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = places
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	face.mesh = mesh
	face.texture = preload("res://assets/art/land/ground.png")
	face.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/ground.gdshader")
	face.material = paint
	return face
