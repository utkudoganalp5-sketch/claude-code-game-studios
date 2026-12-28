class_name SandName
extends RefCounted
## The player's name as their finger wrote it: strokes in the units of the reader's patch.
## Handwriting, so any script will do, and nobody has to say it aloud.
## Usage: var name := SandName.new(); name.start(at); name.go(at); save.written = name.to_data()

const PATCH := Vector2(760, 400)
## Points closer together than this are one point.
const STEP := 7.0
const MOST_POINTS := 900
## As much ink as this is a name.
const ENOUGH := 90.0
const LIP := Color("ffe0a4")
const HOLLOW := Color("7a4540")
## What stands in the sand when nobody wrote anything: a word that can't be read.
const NOBODY: Array = [
	[250, 226, 256, 174, 280, 220, 288, 172], [312, 176, 308, 224, 342, 226], [362, 226, 380, 172, 400, 226],
	[368, 206, 394, 206], [422, 174, 422, 226], [422, 176, 454, 186, 424, 202, 458, 227],
]

var strokes: Array[PackedVector2Array] = []


## Reads what to_data() made. Anything malformed is left out.
static func from_data(data: Variant) -> SandName:
	var name := SandName.new()
	if data is not Array:
		return name
	for flat: Variant in data:
		if flat is not Array:
			continue
		var stroke := PackedVector2Array()
		for i: int in floori(flat.size() / 2.0):
			if (flat[i * 2] is float or flat[i * 2] is int) and (flat[i * 2 + 1] is float or flat[i * 2 + 1] is int):
				stroke.append(Vector2(flat[i * 2], flat[i * 2 + 1]).clamp(Vector2.ZERO, PATCH))
		if not stroke.is_empty() and name.points() + stroke.size() <= MOST_POINTS:
			name.strokes.append(stroke)
	return name


## The name in the save, or the unreadable word when there is none.
static func of(save: SaveStore) -> SandName:
	return from_data(save.written if not save.written.is_empty() else NOBODY)


func to_data() -> Array:
	return strokes.map(func(stroke: PackedVector2Array) -> Array:
		var flat: Array = []
		for point: Vector2 in stroke:
			flat.append_array([roundi(point.x), roundi(point.y)])
		return flat)


func points() -> int:
	return strokes.reduce(func(sum: int, stroke: PackedVector2Array) -> int: return sum + stroke.size(), 0)


func start(at: Vector2) -> void:
	if points() < MOST_POINTS:
		strokes.append(PackedVector2Array([at.clamp(Vector2.ZERO, PATCH)]))


func go(at: Vector2) -> void:
	at = at.clamp(Vector2.ZERO, PATCH)
	if strokes.is_empty() or points() >= MOST_POINTS or strokes[-1][-1].distance_to(at) < STEP:
		return
	strokes[-1].append(at)


## How long all its lines are together.
func ink() -> float:
	var sum := 0.0
	for stroke: PackedVector2Array in strokes:
		for i: int in range(1, stroke.size()):
			sum += stroke[i].distance_to(stroke[i - 1])
	return sum


func is_written() -> bool:
	return ink() >= ENOUGH


## Smooths the sand round a place. A line rubbed in the middle falls in two.
func rub(at: Vector2, radius: float) -> void:
	var left: Array[PackedVector2Array] = []
	for stroke: PackedVector2Array in strokes:
		var part := PackedVector2Array()
		for point: Vector2 in stroke:
			if point.distance_to(at) > radius:
				part.append(point)
			elif not part.is_empty():
				left.append(part)
				part = PackedVector2Array()
		if not part.is_empty():
			left.append(part)
	strokes = left


## The same name fitted into a box, keeping its proportions. share: how much of it gets written.
func fitted(box: Rect2, share: float = 1.0, shake: float = 0.0) -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	if strokes.is_empty():
		return made
	var bounds := Rect2(strokes[0][0], Vector2.ZERO)
	for stroke: PackedVector2Array in strokes:
		for point: Vector2 in stroke:
			bounds = bounds.expand(point)
	var by := minf(box.size.x / maxf(bounds.size.x, 1.0), box.size.y / maxf(bounds.size.y, 1.0))
	var left := ceili(points() * share)
	for stroke: PackedVector2Array in strokes:
		var line := PackedVector2Array()
		for point: Vector2 in stroke:
			if left <= 0:
				break
			left -= 1
			line.append(box.get_center() + (point - bounds.get_center()) * by + Vector2(sin(left * 1.9), cos(left * 2.7)) * shake)
		if line.size() > 1:
			made.append(line)
	return made


## Draws lines as grooves in the sand. Left of the front the wind has filled them in.
static func paint(on: CanvasItem, lines: Array[PackedVector2Array], width: float, front: float = -INF, soft: float = 1.0, alpha: float = 1.0) -> void:
	for layer: Array in [[Vector2(2.5, 2.0), Color(LIP, 0.8)], [Vector2.ZERO, HOLLOW]]:
		for line: PackedVector2Array in lines:
			for i: int in line.size():
				var there := clampf((line[i].x - front) / soft, 0.0, 1.0) * alpha
				if there <= 0.0:
					continue
				var tint := Color(layer[1], layer[1].a * there)
				on.draw_circle(line[i] + layer[0], width * 0.5, tint)
				if i > 0:
					on.draw_line(line[i - 1] + layer[0], line[i] + layer[0], tint, width)
