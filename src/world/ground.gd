@tool
class_name WorldGround
extends StaticBody2D
## Solid ground from a line of points. It closes itself downward, and draws an uneven sandy top,
## rock walls, a sunlit rim and the small things that lie about.

enum Litter { DESERT, CITY, PALACE }

const DEPTH := 1500.0
## How deep the painted face reaches, and how wide one picture of it is.
const FACE := 225.0
const FACE_WIDTH := 600.0
## How far down a wall is painted, and how far into the rock.
const WALL := 640.0
const WALL_IN := 170.0
## The drawn sand rises up to this much over the solid line, so feet sink in and never hover.
const SWELL := 5.0
const SWELL_EVERY := 22.0
## Which of the twelve pictures of litter.png lie where; more often means likelier.
const LYING: Array[Array] = [
	[0, 1, 1, 2, 2, 3, 3, 4, 6, 7, 7], [0, 1, 2, 2, 5, 5, 9, 9, 10, 4, 7], [8, 11, 11, 11, 2, 1, 5],
]
const KINDS_LYING := 12.0

## What lies about; the chapter sets it before its ground is built.
static var litter: Litter = Litter.DESERT

@export var surface: PackedVector2Array = PackedVector2Array():
	set(value):
		surface = value
		_build()


func _ready() -> void:
	add_to_group(&"ground")
	_build()


## The level stretch under a point: its left and right end in the world, or nothing.
func stretch_at(at: Vector2) -> Vector2:
	for i: int in surface.size() - 1:
		var a := global_position + surface[i]
		var b := global_position + surface[i + 1]
		if at.x >= a.x and at.x <= b.x and absf(b.y - a.y) < absf(b.x - a.x) * 0.3 and absf(lerpf(a.y, b.y, (at.x - a.x) / maxf(1.0, b.x - a.x)) - at.y) < 14.0:
			return Vector2(a.x, b.x)
	return Vector2.ZERO


## How far the drawn sand stands over the solid line here.
static func swell(x: float) -> float:
	if not LookSteps.has(1):
		return 0.0
	return SWELL * clampf(0.42 + 0.34 * sin(x * 0.021) + 0.2 * sin(x * 0.057 + 1.3) + 0.12 * sin(x * 0.13 + 4.0), 0.0, 1.0)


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
	var top := _uneven()
	outline = top.duplicate()
	outline.append(Vector2(surface[-1].x, DEPTH))
	outline.append(Vector2(surface[0].x, DEPTH))
	var fill := Polygon2D.new()
	fill.polygon = outline
	fill.color = SilhouetteRig.INK
	add_child(fill)
	add_child(_face())
	for rim: Array in [[7.0, Color(0.62, 0.34, 0.26, 0.5), 3.0], [2.5, Color(1.0, 0.84, 0.6, 0.85), 0.0]]:
		var line := Line2D.new()
		line.points = Transform2D(0.0, Vector2(0, rim[2])) * top
		line.width = rim[0]
		line.default_color = rim[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(line)
	if LookSteps.has(3) and global_position.y < 1500.0:
		add_child(_lying())


func _is_wall(a: Vector2, b: Vector2) -> bool:
	return absf(b.y - a.y) > absf(b.x - a.x)


## The surface with the sand's own small rise and fall, which dies out at every edge.
func _uneven() -> PackedVector2Array:
	var line := PackedVector2Array()
	for i: int in surface.size() - 1:
		var a := surface[i]
		var b := surface[i + 1]
		line.append(a)
		if _is_wall(a, b) or not LookSteps.has(1):
			continue
		var parts := int((b.x - a.x) / SWELL_EVERY)
		for k: int in range(1, parts):
			var at := a.lerp(b, k / float(parts))
			at.y -= swell(global_position.x + at.x) * smoothstep(0.0, 26.0, minf(at.x - a.x, b.x - at.x))
			line.append(at)
	line.append(surface[-1])
	return line


## The painted face: rock down every wall, sand along every stretch, dark where the two meet.
func _face() -> MeshInstance2D:
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	var ends := surface.duplicate()
	ends.insert(0, surface[0] + Vector2(0, WALL))
	ends.append(surface[-1] + Vector2(0, WALL))
	if LookSteps.has(4): # walls first, so the sand lies over them
		for i: int in ends.size() - 1:
			var a := ends[i]
			var b := ends[i + 1]
			if not _is_wall(a, b):
				continue
			var into := WALL_IN if b.y < a.y else -WALL_IN # the rock lies right of a rise, left of a drop
			var tint := Color(1.0 if into > 0.0 else 0.5, 0, 0)
			var high := a if a.y < b.y else b
			var low := b if a.y < b.y else a
			low.y = minf(low.y + FACE * 0.75, high.y + WALL)
			_quad(points, places, tints, order, [high, low, low + Vector2(into, 0), high + Vector2(into, 0)],
				[Vector2(high.y / FACE_WIDTH, 0), Vector2(low.y / FACE_WIDTH, 0), Vector2(low.y / FACE_WIDTH, 1), Vector2(high.y / FACE_WIDTH, 1)], tint, Color(tint, 0.0))
	var line := _uneven()
	for i: int in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		if _is_wall(a, b):
			continue
		_quad(points, places, tints, order, [a, b, b + Vector2(0, FACE), a + Vector2(0, FACE)],
			[Vector2(a.x / FACE_WIDTH, 0), Vector2(b.x / FACE_WIDTH, 0), Vector2(b.x / FACE_WIDTH, 1), Vector2(a.x / FACE_WIDTH, 1)], Color(0, 0, 0))
	var face := MeshInstance2D.new()
	if points.is_empty():
		return face
	face.mesh = _mesh(points, places, tints, order)
	face.texture = preload("res://assets/art/land/ground.png")
	face.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/ground.gdshader")
	paint.set_shader_parameter(&"relief", preload("res://assets/art/land/ground_n.png"))
	face.material = paint
	return face


func _quad(points: PackedVector2Array, places: PackedVector2Array, tints: PackedColorArray, order: PackedInt32Array, corners: PackedVector2Array, spots: PackedVector2Array, tint: Color, foot: Color = Color.TRANSPARENT) -> void:
	# foot: the colour at the second and third corner, if it is another one
	var first := points.size()
	points.append_array(corners)
	places.append_array(spots)
	for i: int in 4:
		tints.append(foot if foot != Color.TRANSPARENT and i in [1, 2] else tint)
	order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


func _mesh(points: PackedVector2Array, places: PackedVector2Array, tints: PackedColorArray, order: PackedInt32Array) -> ArrayMesh:
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = places
	parts[Mesh.ARRAY_COLOR] = tints
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


## Stones, tufts and shards by the hundred, all in one mesh. They are low, and stop nobody.
func _lying() -> MeshInstance2D:
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = int(global_position.x + surface[0].x * 7.0) + 5
	var kinds: Array = LYING[litter]
	for i: int in surface.size() - 1:
		var a := surface[i]
		var b := surface[i + 1]
		if _is_wall(a, b):
			continue
		var x := a.x + dice.randf_range(20.0, 90.0)
		while x < b.x - 24.0:
			# Things lie in little heaps, with bare sand between.
			for k: int in dice.randi_range(1, 4):
				var what: int = kinds[dice.randi() % kinds.size()]
				var size := dice.randf_range(13.0, 25.0) * (1.55 if dice.randf() < 0.16 else 1.0)
				var at := x + k * dice.randf_range(12.0, 26.0)
				if at > b.x - 16.0:
					break
				var foot := lerpf(a.y, b.y, (at - a.x) / (b.x - a.x)) - swell(global_position.x + at) + 2.5
				var from := what / KINDS_LYING
				var to := (what + 1) / KINDS_LYING
				if dice.randf() < 0.5:
					var swap := from
					from = to
					to = swap
				_quad(points, places, tints, order, [Vector2(at - size * 0.5, foot - size), Vector2(at + size * 0.5, foot - size), Vector2(at + size * 0.5, foot), Vector2(at - size * 0.5, foot)],
					[Vector2(from, 0), Vector2(to, 0), Vector2(to, 0.5), Vector2(from, 0.5)], Color(0, 0, 0))
			x += dice.randf_range(70.0, 260.0)
	var lying := MeshInstance2D.new()
	if points.is_empty():
		return lying
	lying.mesh = _mesh(points, places, tints, order)
	lying.texture = preload("res://assets/art/land/litter.png")
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/prop.gdshader")
	lying.material = paint
	return lying
