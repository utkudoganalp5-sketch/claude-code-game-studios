class_name TracePainter
extends Node2D
## Draws a trace as it was pressed into packed sand. Rendered once into the reader's viewport.

const GROUND := Color("dba35c")
const LIP := Color("ffe0a4")

var trace_id: String = ""
## The player's name, for the trace in which Eli wrote it.
var written: SandName


func _draw() -> void:
	draw_rect(Rect2(0, 0, 760, 400), GROUND)
	match trace_id:
		"bedside": _bedside()
		"bridge": _bridge()
		"lure": _lure()
		"well": _well()
		"caravan": _caravan()
		"plate": _plate()
		"trail": _trail()
		"ledge": _ledge()
		"scales": _scales()
		"decoy": _decoy()
		"mouth": _mouth()
		"hide": _hide()
		"lesson": _lesson()
		"storm": _storm()
		"fall": _fall()
		"climb": _climb()
		"doors": _doors()
		"queue": _queue()
		"name": _name()
		"roof": _roof()
		"his": _his()
		"shutter": _shutter()
		"gate": _gate()
		"glass": _glass()
		"double": _double()
		"round": _round()
		"between": _between()
		"swept": _swept()
		"beside": _beside()
		"cloak": _cloak()
		"all": _all()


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


## A camel's pad: two broad toes.
func _pad(at: Vector2, heading: float) -> void:
	for side: float in [-1.0, 1.0]:
		_press(_oval(at + Vector2.from_angle(heading + PI * 0.5) * 11.0 * side, Vector2(27, 13), heading), 0.6)


func _well() -> void:
	for i: int in 11: # the well's rim, seen from above
		var angle := -1.25 + i * 0.25
		draw_set_transform(Vector2(-60, 200) + Vector2.from_angle(angle) * 215.0, angle)
		draw_rect(Rect2(-22, -24, 44, 47), Color("5b4a55"))
		draw_rect(Rect2(-22, -24, 44, 5), Color("8d7a7c"))
	draw_set_transform(Vector2.ZERO)
	for y: float in [165.0, 235.0]: # two knees and two hands at the edge
		_press(_oval(Vector2(262, y), Vector2(38, 21), 0.05), 0.85)
		_press(_oval(Vector2(200, y), Vector2(13, 17)), 0.7)
	_press(_oval(Vector2(330, 95), Vector2(36, 24), 0.4), 0.45) # the skin, laid down flat and empty
	_steps(Vector2(385, 235), Vector2(725, 300), 6, 16.0, 0.95, 0.75)


func _caravan() -> void:
	for i: int in 4:
		_pad(Vector2(90 + i * 190, 62 + (i % 2) * 26), 0.03)
		_pad(Vector2(150 + i * 185, 350 - (i % 2) * 24), 0.03)
	for side: float in [-1.0, 1.0]: # Kerem's feet, close together, and two big sandals facing them
		_foot(Vector2(300, 205 + side * 17), 0.0, side, 0.95, 0.95)
		_press(_oval(Vector2(478, 205 + side * 25), Vector2(50, 19), side * 0.06), 0.85)
		_press(_oval(Vector2(452, 205 + side * 25), Vector2(20, 14)), 0.5)
	_press(_oval(Vector2(480, 128), Vector2(9, 9)), 1.0) # a staff
	_press(PackedVector2Array([Vector2(374, 196), Vector2(392, 196), Vector2(392, 188), Vector2(400, 188), Vector2(400, 222), Vector2(392, 222), Vector2(392, 214), Vector2(374, 214)]), 0.9) # a small bottle


func _plate() -> void:
	_steps(Vector2(50, 300), Vector2(330, 215), 5, 16.0, 0.95, 0.75)
	_press(PackedVector2Array([Vector2(385, 95), Vector2(645, 88), Vector2(652, 318), Vector2(380, 324)]), 0.3)
	draw_arc(Vector2(515, 205), 88, 0, TAU, 48, GROUND.lerp(Color("6b3c44"), 0.5), 4.0)
	for turn: float in [-0.09, 0.0, 0.08]: # stood there long, shifting from foot to foot
		_foot(Vector2(512, 182), turn, -1.0, 0.95, 0.95)
		_foot(Vector2(512, 230), turn, 1.0, 0.95, 0.95)


func _trail() -> void:
	_steps(Vector2(735, 96), Vector2(575, 176), 3, 13.0, 0.95, 0.6)
	for side: float in [-1.0, 1.0]: # his knees
		_press(_oval(Vector2(494, 214 + side * 19), Vector2(36, 17), -0.05), 0.75)
	for side: float in [-1.0, 1.0]: # big feet, stepping on the marks of his knees
		_press(_oval(Vector2(428, 214 + side * 32), Vector2(46, 19), 0.1 * side), 0.95)
	for x: float in [404.0, 196.0]: # and the wheels, over everything
		var rut := PackedVector2Array()
		for i: int in 24:
			rut.append(Vector2(x + sin(i * 0.35) * 5.0 - i * 0.6, i * 18.0 - 6.0))
		_groove(rut, 17.0, 0.95)


func _ledge() -> void:
	draw_colored_polygon([Vector2(690, 0), Vector2(760, 0), Vector2(760, 400), Vector2(676, 400), Vector2(700, 300), Vector2(672, 190), Vector2(702, 90)], Color("241a30"))
	for y: float in [70.0, 334.0]:
		var rope := PackedVector2Array()
		for i: int in 55:
			rope.append(Vector2(i * 13.0 - 10.0, y + sin(i * 0.3) * 5.0))
		_groove(rope, 9.0, 0.8)
	for i: int in 3: # knees drawn after hands, right up to the edge
		var x := 110.0 + i * 205.0
		for side: float in [-1.0, 1.0]:
			_press(_oval(Vector2(x + side * 8.0, 205 + side * 40), Vector2(38, 18), 0.03), 0.8)
			_hand(Vector2(x + 82.0 - side * 9.0, 205 + side * 82), side)


func _hand(at: Vector2, side: float) -> void:
	_press(_oval(at, Vector2(15, 14)), 0.75)
	for i: int in 4:
		_press(_oval(at + Vector2.from_angle(-0.5 + i * 0.33) * 27.0, Vector2(9, 4), -0.5 + i * 0.33), 0.7)
	_press(_oval(at + Vector2(4, -20 * side), Vector2(9, 4.5), -side), 0.7)


func _scales() -> void:
	for x: float in [215.0, 545.0]: # where two great pans rested: the left one far deeper
		var deep := 0.95 if x < 300.0 else 0.3
		_press(_oval(Vector2(x, 205), Vector2(118, 112)), deep * 0.55)
		draw_arc(Vector2(x, 205), 104, 0, TAU, 48, GROUND.lerp(Color("6b3c44"), deep), 5.0)
	_press(PackedVector2Array([Vector2(352, 90), Vector2(408, 90), Vector2(408, 330), Vector2(352, 330)]), 0.8)
	for side: float in [-1.0, 1.0]:
		_foot(Vector2(212, 205 + side * 19), 0.0, side, 0.95, 1.0)
	for i: int in 3: # beside the empty pan, the merchant came close to read it
		_press(_oval(Vector2(520 + i * 18, 60 + i * 5), Vector2(38, 14), 0.3), 0.5)


func _decoy() -> void:
	draw_circle(Vector2(385, 205), 118.0, Color(1.0, 0.86, 0.58, 0.35)) # sand the light has bleached
	for turn: float in [-0.12, 0.0, 0.1]:
		_foot(Vector2(385, 181), PI + turn, -1.0, 0.95, 0.95)
		_foot(Vector2(385, 229), PI + turn, 1.0, 0.95, 0.95)
	for i: int in 9: # a long robe swept round him, and never came nearer
		var angle := -2.7 + i * 0.68
		var at := Vector2(385, 205) + Vector2.from_angle(angle) * Vector2(255, 150)
		_press(_oval(at, Vector2(40, 12), angle + PI * 0.5), 0.55)


func _mouth() -> void:
	for i: int in 11:
		var angle := PI - 1.25 + i * 0.25
		draw_set_transform(Vector2(820, 200) + Vector2.from_angle(angle) * 215.0, angle)
		draw_rect(Rect2(-22, -24, 44, 47), Color("5b4a55"))
		draw_rect(Rect2(-22, -24, 5, 47), Color("8d7a7c"))
	draw_set_transform(Vector2.ZERO)
	_steps(Vector2(60, 230), Vector2(420, 205), 5, 16.0, 0.95, 0.7) # calm, even, to the rim
	for y: float in [170.0, 236.0]:
		_press(_oval(Vector2(500, y), Vector2(36, 19), 0.05), 0.8)
	var rope := PackedVector2Array()
	for i: int in 24:
		rope.append(Vector2(470 + i * 9.0, 290.0 - i * 2.4 + sin(i * 0.7) * 5.0))
	_groove(rope, 8.0, 0.9)
	var thread := PackedVector2Array() # a red thread, tied and left
	for i: int in 14:
		thread.append(Vector2(560 + i * 3.4, 120.0 + sin(i * 0.8) * 8.0))
	draw_polyline(thread, Color("e0483a"), 6.0, true)


func _hide() -> void:
	for turn: float in [-0.08, 0.05]: # the big one stood here and counted, face to a post
		for side: float in [-1.0, 1.0]:
			_foot(Vector2(110, 205 + side * 19), PI + turn, side, 0.95, 0.9)
	draw_rect(Rect2(-10, 170, 52, 70), Color("3a2a3a"))
	_steps(Vector2(190, 170), Vector2(400, 80), 5, 9.0, 0.5, 0.65) # small feet, off behind the jar
	_steps(Vector2(440, 90), Vector2(545, 92), 3, 8.0, 0.5, 0.65)
	_press(_oval(Vector2(640, 95), Vector2(56, 52)), 0.8)
	_steps(Vector2(205, 250), Vector2(690, 300), 6, 15.0, 0.92, 0.75) # big ones go looking the wrong way


func _lesson() -> void:
	for i: int in 3: # a row of prints drawn with a stick, each with its sign
		var at := Vector2(210 + i * 175, 125)
		_foot(at, -PI * 0.5, 1.0, 1.0, 0.45 + 0.25 * i)
		_groove([at + Vector2(-46, 62), at + Vector2(46, 62)], 5.0, 0.8)
		for k: int in i + 1:
			_groove([at + Vector2(-20 + k * 20, 72), at + Vector2(-20 + k * 20, 88)], 5.0, 0.8)
	for side: float in [-1.0, 1.0]: # two sat side by side below, one of them small
		_press(_oval(Vector2(250 + side * 22, 318), Vector2(17, 38), 0.05 * side), 0.8)
		_press(_oval(Vector2(478 + side * 14, 326), Vector2(10, 23), 0.05 * side), 0.8)
	_groove([Vector2(330, 268), Vector2(400, 236)], 8.0, 0.9)


func _storm() -> void:
	var way: Array[Vector2] = [Vector2(40, 260), Vector2(255, 125), Vector2(150, 300), Vector2(430, 285), Vector2(330, 110), Vector2(620, 130), Vector2(520, 320)]
	for i: int in way.size() - 1: # to and fro, each turn fainter under the blown sand
		_steps(way[i], way[i + 1], 4, 15.0, 0.92, 0.95 - 0.1 * i)
	for i: int in 9:
		var y := 30.0 + i * 43.0
		draw_polyline(PackedVector2Array([Vector2(300 + i * 13, y), Vector2(460, y - 7), Vector2(640, y + 3), Vector2(770, y - 6)]), Color(GROUND.lerp(LIP, 0.35), 0.75), 12.0)


func _fall() -> void:
	_steps(Vector2(60, 212), Vector2(300, 204), 5, 9.0, 0.5, 0.75) # small feet, up to the boards and no further
	for i: int in 11:
		var angle := i * TAU / 11.0
		draw_set_transform(Vector2(500, 200) + Vector2.from_angle(angle) * 152.0, angle)
		draw_rect(Rect2(-18, -38, 36, 74), Color("5b4a55"))
		draw_rect(Rect2(-18, -38, 5, 74), Color("8d7a7c"))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(500, 200), 134.0, Color("1a1320"))
	for i: int in 5: # the lid, broken inward in the middle
		var y := 112.0 + i * 44.0
		var gap := 28.0 + 26.0 * (2 - absi(i - 2))
		draw_colored_polygon([Vector2(376, y - 17), Vector2(500 - gap, y - 17), Vector2(488 - gap, y + 2), Vector2(506 - gap, y + 17), Vector2(376, y + 17)], Color("8a5f3c"))
		draw_colored_polygon([Vector2(500 + gap, y - 17), Vector2(624, y - 17), Vector2(624, y + 17), Vector2(494 + gap, y + 17), Vector2(512 + gap, y)], Color("8a5f3c"))


func _climb() -> void:
	draw_rect(Rect2(640, 0, 120, 400), Color("4a3b48"))
	for row: int in 9:
		draw_line(Vector2(640, row * 46.0), Vector2(760, row * 46.0), Color("2f2433"), 4.0)
	_press(_oval(Vector2(306, 268), Vector2(74, 38), 0.2), 0.5) # where the small one had lain
	_press(_oval(Vector2(228, 246), Vector2(19, 17)), 0.45)
	_steps(Vector2(606, 92), Vector2(352, 236), 5, 15.0, 0.95, 0.35) # down, and light
	_steps(Vector2(396, 232), Vector2(600, 232), 4, 17.0, 0.95, 1.0) # back, pressed twice as deep
	for i: int in 3:
		_hand(Vector2(672, 95 + i * 100), 1.0 if i % 2 else -1.0)


func _doors() -> void:
	draw_rect(Rect2(420, 40, 190, 330), Color("5b3f36")) # a door, fallen on its face
	for x: float in [458.0, 496.0, 534.0, 572.0]:
		draw_line(Vector2(x, 40), Vector2(x, 370), Color("3a2630"), 4.0)
	draw_rect(Rect2(576, 20, 30, 372), Color("8a6a4c")) # and its bar, on this side
	draw_rect(Rect2(576, 20, 6, 372), Color("c49a6c"))
	for i: int in 3:
		for side: float in [-1.0, 1.0]:
			_hand(Vector2(350 + (i % 2) * 24, 100 + i * 105 + side * 24), side)
			_foot(Vector2(170 - (i % 2) * 50, 100 + i * 105 + side * 18), 0.0, side, 0.9, 0.95)


func _queue() -> void:
	for y: float in [150.0, 260.0]:
		_steps(Vector2(30, y), Vector2(370, y), 6, 12.0, 0.9, 1.0)
		_steps(Vector2(420, y), Vector2(740, y), 5, 12.0, 0.9, 0.22) # the same feet, weighing nothing
	_press(PackedVector2Array([Vector2(378, 60), Vector2(410, 60), Vector2(410, 345), Vector2(378, 345)]), 0.8) # a table's foot
	_press(_oval(Vector2(680, 88), Vector2(62, 26)), 0.85) # somebody seated, in a long robe
	_press(_oval(Vector2(620, 66), Vector2(16, 34), 0.5), 0.6)


## The player's own name, three times; the hand shakes more, and the last one breaks off.
func _name() -> void:
	var name := written if written else SandName.from_data(SandName.NOBODY)
	for row: int in 3:
		var box := Rect2(52, 50 + row * 110, 300, 84)
		for line: PackedVector2Array in name.fitted(box, 0.5 if row == 2 else 1.0, row * 2.2):
			_groove(line, 9.0 - row, 0.95 - row * 0.2)
	_groove([Vector2(240, 330), Vector2(258, 342), Vector2(300, 380)], 6.0, 0.4) # where the finger slid away
	for side: float in [-1.0, 1.0]: # he knelt here a long time
		_press(_oval(Vector2(560, 205 + side * 28), Vector2(56, 21), side * 0.07), 0.95)
		_press(_oval(Vector2(652, 205 + side * 26), Vector2(20, 12)), 0.6)
	_hand(Vector2(446, 268), 1.0)


func _shutter() -> void:
	for side: float in [-1.0, 1.0]: # heels dug in, sand thrown up behind them
		_foot(Vector2(260, 205 + side * 30), 0.0, side, 1.0, 1.0)
		_press(_oval(Vector2(208, 205 + side * 30), Vector2(26, 17)), 0.95)
		_groove([Vector2(192, 205 + side * 30), Vector2(96, 205 + side * 40)], 8.0, 0.35)
	draw_arc(Vector2(420, 205), 78, 0, TAU, 40, Color("6a4a3a"), 15.0) # the wheel, lying where it fell
	draw_arc(Vector2(420, 205), 74, 0, TAU, 40, Color("a87c52"), 3.0)
	for i: int in 4:
		draw_line(Vector2(420, 205), Vector2(420, 205) + Vector2.from_angle(0.4 + i * PI * 0.5) * 74.0, Color("6a4a3a"), 10.0)
	for angle: float in [2.7, 3.6]: # worn bright by two hands
		draw_arc(Vector2(420, 205), 78, angle - 0.17, angle + 0.17, 8, Color("f3cf95"), 15.0)
	for row: int in 3:
		_steps(Vector2(545, 100 + row * 100), Vector2(735, 60 + row * 100), 4, 9.0, [0.8, 0.55, 0.95][row], 0.7)


func _gate() -> void:
	for i: int in 3: # many feet, all through before him
		_steps(Vector2(450, 70 + i * 22), Vector2(745, 74 + i * 24), 5, 9.0, [0.6, 0.85, 0.7][i], 0.35)
	for i: int in 4: # and his: four strides across half the picture, toes deep
		var side := -1.0 if i % 2 else 1.0
		var at := Vector2(60 + i * 125, 268 + side * 20)
		_foot(at, 0.0, side, 0.95, 0.9)
		_press(_oval(at + Vector2(22, 0), Vector2(15, 14)), 1.0)
		_groove([at + Vector2(-40, 0), at + Vector2(-88, side * 5)], 6.0, 0.3)
	for side: float in [-1.0, 1.0]: # then he stood, back against the stone
		_foot(Vector2(600, 262 + side * 24), PI, side, 0.95, 1.0)
	draw_rect(Rect2(636, 170, 40, 200), Color("4a3b48"))
	draw_rect(Rect2(636, 170, 6, 200), Color("8d7a7c"))


func _glass() -> void:
	_steps(Vector2(40, 205), Vector2(330, 205), 5, 13.0, 0.95, 0.8)
	draw_rect(Rect2(520, 10, 26, 380), Color("41506a")) # the foot of the mirror, with the sky in it
	draw_rect(Rect2(520, 10, 9, 380), Color("b9d6ea"))
	draw_rect(Rect2(546, 0, 214, 400), Color(0.36, 0.5, 0.62, 0.28)) # beyond it the sand is untouched
	_hand(Vector2(470, 205), 1.0)
	for side: float in [-1.0, 1.0]:
		_foot(Vector2(395, 205 + side * 24), 0.0, side, 0.95, 1.0)


## The same steps twice; the second ones weigh nothing.
func _double() -> void:
	for i: int in 6:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector2(80 + i * 112, 130 + side * 15)
		var limp := 0.62 if side > 0.0 else 1.0 # one foot is set down with care
		_foot(at, 0.06 * side, side, 0.95, 0.9 * limp)
		if side > 0.0:
			_groove([at + Vector2(-36, 4), at + Vector2(-66, 8)], 5.0, 0.4)
		_foot(at + Vector2(24, 142), 0.06 * side, side, 0.95, 0.24)
		if side > 0.0:
			_groove([at + Vector2(-12, 146), at + Vector2(-42, 150)], 5.0, 0.15)


## A ring trodden deep, a deeper place at every lamp, and drops of oil.
func _round() -> void:
	var ring := PackedVector2Array()
	for i: int in 49:
		ring.append(Vector2(380, 205) + Vector2.from_angle(i * TAU / 48.0) * Vector2(205, 115))
	_groove(ring, 46.0, 0.35)
	_groove(ring, 26.0, 0.6)
	for i: int in 14:
		var angle := i * TAU / 14.0
		var out := Vector2.from_angle(angle)
		_foot(Vector2(380, 205) + out * Vector2(205, 115) * (1.05 if i % 2 else 0.95), (out.orthogonal() * -1.0 * Vector2(205, 115)).angle() + PI, 1.0 if i % 2 else -1.0, 0.62, 0.9)
	for at: Vector2 in [Vector2(150, 205), Vector2(610, 205)]:
		_press(_oval(at, Vector2(20, 20)), 0.9) # the foot of a lamp post
		for side: float in [-1.0, 1.0]: # up on his toes
			_press(_oval(at + Vector2(signf(380.0 - at.x) * 40.0, side * 14.0), Vector2(11, 9)), 1.0)
	for drop: Vector2 in [Vector2(560, 258), Vector2(585, 236), Vector2(535, 282), Vector2(600, 262)]:
		draw_circle(drop, 6.5, Color("4a2c22"))
		draw_circle(drop + Vector2(-2, -2), 2.0, Color("e9b66a"))


func _between() -> void:
	_press(_oval(Vector2(110, 205), Vector2(56, 108)), 0.75) # the hem of a robe, swung round
	_groove([Vector2(152, 118), Vector2(170, 205), Vector2(150, 294)], 7.0, 0.7)
	for side: float in [-1.0, 1.0]: # feet planted wide, turned to the robe
		_foot(Vector2(355, 205 + side * 62), PI + side * 0.28, side, 1.1, 1.0)
		_press(_oval(Vector2(398, 205 + side * 66), Vector2(18, 14)), 0.9)
	# a child, drawn with a finger behind him
	draw_arc(Vector2(598, 132), 27, 0, TAU, 28, GROUND.lerp(Color("6b3c44"), 0.8), 6.0)
	_groove([Vector2(598, 160), Vector2(598, 236)], 6.0, 0.8)
	_groove([Vector2(560, 186), Vector2(598, 178), Vector2(638, 188)], 6.0, 0.8)
	_groove([Vector2(572, 290), Vector2(598, 236), Vector2(626, 290)], 6.0, 0.8)
	_groove([Vector2(584, 158), Vector2(568, 170), Vector2(552, 160)], 5.0, 0.6) # with a scarf


func _swept() -> void:
	_steps(Vector2(60, 205), Vector2(700, 205), 9, 19.0, 0.95, 0.6)
	for row: int in 3: # strokes of a broom over his steps, one beside the other
		var at := Vector2(212 + row * 128, 60)
		for i: int in 14:
			var bristle := PackedVector2Array()
			for k: int in 9:
				var down := k / 8.0
				bristle.append(at + Vector2(i * 9.0 + sin(down * PI) * 34.0, down * 285.0 + (i % 3) * 5.0))
			_groove(bristle, 4.6, 0.42 - 0.02 * (i % 4))
	_foot(Vector2(560, 205), -0.15, 1.0, 1.1, 1.0) # on top of them: one more


## Big feet on the windy side, small ones in their lee; the wind has rippled the sand up to them.
func _beside() -> void:
	for i: int in 5:
		var y := 34.0 + i * 15.0
		var line: Array[Vector2] = []
		for k: int in 16:
			line.append(Vector2(30 + k * 47, y + sin(k * 0.9 + i) * 4.0))
		_groove(line, 3.0, 0.3)
	for i: int in 6:
		var side := -1.0 if i % 2 else 1.0
		_foot(Vector2(84 + i * 114, 155 + side * 15), 0.04 * side, side, 1.22, 1.0)
	for i: int in 9:
		var side := -1.0 if i % 2 else 1.0
		_foot(Vector2(62 + i * 78, 285 + side * 10), 0.04 * side, side, 0.7, 0.7)


## A cold fire, a hollow wrapped in cloth, and a seat scraped by someone who shook all night.
func _cloak() -> void:
	_press(_oval(Vector2(372, 205), Vector2(46, 40)), 1.0)
	for i: int in 7:
		_press(_oval(Vector2(372, 205) + Vector2.from_angle(i * TAU / 7.0) * Vector2(66, 58), Vector2(13, 10), i), 0.5)
	# The cloak, spread out over the edge of the ashes, and somebody small in its folds.
	_press(PackedVector2Array([Vector2(70, 92), Vector2(292, 74), Vector2(322, 178), Vector2(314, 330), Vector2(92, 346), Vector2(58, 220)]), 0.3)
	_press(_oval(Vector2(180, 205), Vector2(58, 92), 0.12), 0.6)
	for i: int in 7: # its fringe
		_groove([Vector2(312, 176 + i * 23), Vector2(332, 180 + i * 23)], 4.0, 0.5)
	_steps(Vector2(300, 306), Vector2(520, 262), 4, 15.0, 1.05, 0.95) # off its hem, to the cold side
	_press(_oval(Vector2(622, 205), Vector2(42, 56)), 0.8)
	for side: float in [-1.0, 1.0]:
		for i: int in 4: # heels that would not keep still
			_groove([Vector2(560 + i * 5, 205 + side * (24 + i * 4)), Vector2(578 + i * 5, 205 + side * (22 + i * 4))], 3.0, 0.4)


## All of his tracks at once: by the bed, at the well, before the name, on the windy side.
func _all() -> void:
	for side: float in [-1.0, 1.0]:
		_press(_oval(Vector2(110, 120 + side * 24), Vector2(26, 15)), 0.9)
	draw_arc(Vector2(300, 300), 48, 0, TAU, 36, GROUND.lerp(Color("5f3440"), 0.7), 9.0)
	for i: int in 3:
		_groove([Vector2(420 + i * 40, 78), Vector2(432 + i * 40, 112), Vector2(446 + i * 40, 80)], 6.0, 0.75)
	var way: Array[Vector2] = [Vector2(60, 200), Vector2(150, 205), Vector2(225, 250), Vector2(235, 330), Vector2(370, 340), Vector2(400, 230), Vector2(400, 150), Vector2(560, 150), Vector2(600, 210), Vector2(690, 270)]
	for i: int in way.size() - 1:
		for k: int in 2:
			var turn := (way[i + 1] - way[i]).angle()
			var side := -1.0 if k else 1.0
			_foot(way[i].lerp(way[i + 1], 0.25 + k * 0.5) + Vector2(0, side * 9).rotated(turn), turn, side, 0.8, 1.0)


## A line of steps whose left foot is drawn after the right one.
func _limp(from: Vector2, to: Vector2, count: int, depth: float) -> void:
	var heading := (to - from).angle()
	for i: int in count:
		var side := 1.0 if i % 2 else -1.0
		var at := from.lerp(to, i / float(count - 1)) + Vector2.from_angle(heading + PI * 0.5) * 17.0 * side
		_foot(at, heading, side, 1.05, depth)
		if side < 0.0:
			_groove([at - Vector2.from_angle(heading) * 34.0, at - Vector2.from_angle(heading) * 82.0], 8.0, depth * 0.6)


## Up with a weight on his back, and down again without a shadow: hers run after his.
func _roof() -> void:
	_limp(Vector2(705, 102), Vector2(462, 196), 4, 1.0)
	_press(_oval(Vector2(410, 226), Vector2(74, 34), -0.12), 0.55) # she lay here, over his last step
	_press(_oval(Vector2(482, 212), Vector2(17, 15)), 0.5)
	_limp(Vector2(352, 176), Vector2(60, 132), 4, 0.24)
	_steps(Vector2(372, 240), Vector2(110, 318), 6, 9.0, 0.55, 0.85)


## The merchant's own: light as nothing, always turning to look behind, and one empty jar.
func _his() -> void:
	_limp(Vector2(60, 205), Vector2(270, 175), 4, 0.42)
	for side: float in [-1.0, 1.0]:
		_foot(Vector2(338, 135 + side * 20), PI - 0.2, side, 1.05, 0.5)
	_limp(Vector2(390, 200), Vector2(560, 270), 3, 0.42)
	for side: float in [-1.0, 1.0]:
		_foot(Vector2(640, 175 + side * 20), PI + 0.15, side, 1.05, 0.5)
	_press(_oval(Vector2(610, 268), Vector2(40, 36)), 0.8) # a jar's foot
	_press(_oval(Vector2(610, 268), Vector2(26, 23)), 0.3)
	for i: int in 4: # the hem of his robe
		_groove([Vector2(90 + i * 60, 262 - i * 9), Vector2(130 + i * 60, 268 - i * 9)], 5.0, 0.3)
