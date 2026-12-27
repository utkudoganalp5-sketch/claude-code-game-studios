class_name TracePainter
extends Node2D
## Draws a trace as it was pressed into packed sand. Rendered once into the reader's viewport.

const GROUND := Color("dba35c")
const LIP := Color("ffe0a4")

var trace_id: String = ""


func _draw() -> void:
	draw_rect(Rect2(0, 0, 760, 400), GROUND)
	match trace_id:
		"bedside": _bedside()
		"bridge": _bridge()
		"lure": _lure()


## A hollow: lit on its far lip, dark inside, less so towards the sun's far wall.
func _press(shape: PackedVector2Array, depth: float) -> void:
	for layer: Array in [[Vector2(3.5, 2.6) * depth, Color(LIP, 0.85)], [Vector2.ZERO, GROUND.lerp(Color("5f3440"), depth)]]:
		draw_colored_polygon(Transform2D(0.0, layer[0]) * shape, layer[1])
	var centre := Vector2.ZERO
	for point: Vector2 in shape:
		centre += point / shape.size()
	var inner := PackedVector2Array()
	for point: Vector2 in shape:
		inner.append(centre + (point - centre) * 0.72 + Vector2(1.6, 1.2) * depth)
	draw_colored_polygon(inner, GROUND.lerp(Color("8a5148"), depth))


func _oval(at: Vector2, radius: Vector2, turn: float = 0.0) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i: int in 18:
		shape.append(at + (Vector2.from_angle(i * TAU / 18.0) * radius).rotated(turn))
	return shape


func _foot(at: Vector2, heading: float, side: float, scale_by: float = 1.0, depth: float = 0.8) -> void:
	var place := Transform2D(heading + PI * 0.5, Vector2(side, 1.0) * scale_by, 0.0, at)
	_press(place * PackedVector2Array([Vector2(-8, 32), Vector2(-9, 16), Vector2(-6, 4), Vector2(-13, -10), Vector2(-11, -23), Vector2(0, -27), Vector2(12, -22), Vector2(14, -9), Vector2(12, 10), Vector2(10, 32), Vector2(5, 40), Vector2(-4, 40)]), depth)
	for toe: Array in [[-10, -32, 5.4], [-1, -36, 4.2], [7, -34, 3.7], [13, -29, 3.3], [17, -22, 2.8]]:
		_press(place * _oval(Vector2(toe[0], toe[1]), Vector2(toe[2], toe[2] * 1.3)), depth)


## A Susuz foot: long, thin and three-clawed.
func _claw(at: Vector2, heading: float, side: float) -> void:
	var place := Transform2D(heading + PI * 0.5, Vector2(side, 1.0) * 1.25, 0.0, at)
	_press(place * PackedVector2Array([Vector2(-3, 38), Vector2(-5, 4), Vector2(-7, -10), Vector2(6, -10), Vector2(4, 6), Vector2(3, 38)]), 0.9)
	for turn: float in [-0.5, 0.0, 0.5]:
		var tip := Vector2(0, -34).rotated(turn)
		_press(place * PackedVector2Array([Vector2(-3.5, -9), tip, Vector2(3.5, -9)]), 0.9)


func _groove(points: PackedVector2Array, width: float, depth: float) -> void:
	draw_polyline(Transform2D(0.0, Vector2(2.5, 2.0)) * points, Color(LIP, 0.8), width)
	draw_polyline(points, GROUND.lerp(Color("6b3c44"), depth), width)


func _steps(from: Vector2, to: Vector2, count: int, wide: float, size: float, depth: float) -> void:
	var heading := (to - from).angle()
	for i: int in count:
		var side := 1.0 if i % 2 else -1.0
		_foot(from.lerp(to, i / float(count - 1)) + Vector2.from_angle(heading + PI * 0.5) * wide * side, heading + side * 0.07, side, size, depth)


func _bedside() -> void:
	draw_set_transform(Vector2(90, 210), -0.05)
	draw_rect(Rect2(-120, -160, 205, 320), Color("2d2748"))
	for y: float in [-130.0, -40.0, 50.0, 130.0]:
		draw_rect(Rect2(-120, y, 205, 13), Color("b8402f"))
	for i: int in 24:
		draw_rect(Rect2(85, -158 + i * 13.4, 14, 4), Color("e8c58a"))
	draw_set_transform(Vector2.ZERO)
	for step: Array in [[256, 118, 3.3, 1], [248, 142, 3.0, 1], [250, 130, 3.15, 1], [262, 264, 3.2, -1], [250, 288, 3.05, -1], [254, 276, 3.12, -1]]:
		_foot(Vector2(step[0], step[1]), step[2], step[3], 0.95, 0.85)
	_steps(Vector2(350, 262), Vector2(700, 118), 6, 17.0, 0.95, 0.8)


func _bridge() -> void:
	for i: int in 6: # planks pressed flat, a foot on each
		var x := 90.0 + i * 118.0
		_press(PackedVector2Array([Vector2(x - 40, 130), Vector2(x + 40, 126), Vector2(x + 42, 278), Vector2(x - 38, 282)]), 0.28)
		_foot(Vector2(x, 188.0 if i % 2 else 218.0), 0.03, 1.0 if i % 2 else -1.0, 0.92, 0.85)
	for y: float in [88.0, 322.0]:
		var rope := PackedVector2Array()
		for i: int in 61:
			rope.append(Vector2(i * 13.0 - 10.0, y + sin(i * 0.23) * 7.0))
		_groove(rope, 8.0, 0.75)
		for i: int in 30:
			draw_line(rope[i * 2] + Vector2(-3, -4), rope[i * 2] + Vector2(4, 4), GROUND.lerp(Color("6b3c44"), 0.4), 2.0)


func _lure() -> void:
	_steps(Vector2(60, 245), Vector2(720, 110), 6, 20.0, 0.95, 1.0) # wide, deep: running
	for i: int in 5:
		_claw(Vector2(130 + i * 118, 312 - i * 24 + (20 if i % 2 else -14)), -0.2, 1.0 if i % 2 else -1.0)
	for i: int in 4:
		_claw(Vector2(90 + i * 125, 125 - i * 14 + (16 if i % 2 else -12)), -0.12, 1.0 if i % 2 else -1.0)
