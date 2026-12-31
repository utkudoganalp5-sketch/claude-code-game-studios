class_name SandName
extends RefCounted
## The player's name as their finger wrote it: strokes in the units of the reader's patch.
## Handwriting, so any script will do, and nobody has to say it aloud.
## A copy from the game (src/gameplay/traces/sand_name.gd), without its drawing.

const PATCH := Vector2(760, 400)
## Points closer together than this are one point.
const STEP := 7.0
const MOST_POINTS := 900
## As much ink as this is a name.
const ENOUGH := 90.0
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
