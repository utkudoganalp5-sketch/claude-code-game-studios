@tool
class_name WorldGround
extends StaticBody2D
## Solid ground from a line of points. It closes itself downward and draws a sunlit rim.

const DEPTH := 1500.0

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
	for rim: Array in [[9.0, Color(0.55, 0.27, 0.2, 0.55), 4.0], [3.0, Color(1.0, 0.76, 0.44, 0.9), 0.0]]:
		var line := Line2D.new()
		line.points = Transform2D(0.0, Vector2(0, rim[2])) * surface
		line.width = rim[0]
		line.default_color = rim[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(line)
