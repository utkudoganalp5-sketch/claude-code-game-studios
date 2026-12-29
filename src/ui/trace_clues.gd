class_name TraceClues
extends Control
## Pins short notes on an uncovered trace, one after another: what each mark tells.

const SIZE := 25
const NUMBER := 34
const PAD := Vector2(12, 6)
const RING := Color("fff1cf")
const PLATE := Color(0.09, 0.055, 0.13, 0.94)

## Each entry: x, y, text. In patch units.
var clues: Array = []
## How many notes are out, with the part of the next one that is on its way.
var shown: float = 0.0:
	set(value):
		shown = value
		queue_redraw()


## Marks already uncovered, ringed so that none is overlooked. What they say comes later.
var rings: PackedVector2Array = PackedVector2Array():
	set(value):
		rings = value
		_ages.clear()
		queue_redraw()
## Marks numbered by the player, the first one first.
var numbered: PackedVector2Array = PackedVector2Array():
	set(value):
		numbered = value
		queue_redraw()
var _ages: Array[float] = []


func find(mark: Vector2) -> void:
	if not rings.has(mark):
		rings.append(mark)
		_ages.append(0.0)


func _process(delta: float) -> void:
	if _ages.is_empty():
		return
	for i: int in _ages.size():
		_ages[i] += delta
	queue_redraw()


## Clears the notes and lets them come out one by one. Returns how long that takes.
func unfold(notes: Array, pause: float) -> float:
	clues = notes
	shown = 0.0
	var time := pause * clues.size()
	create_tween().tween_property(self, "shown", float(clues.size()), time)
	return time


func _draw() -> void:
	var font := get_theme_default_font()
	var taken: Array[Rect2] = []
	for i: int in _ages.size():
		var come := ease(clampf(_ages[i] / 0.45, 0.0, 1.0), 0.3)
		draw_arc(rings[i], lerpf(58.0, 24.0, come), 0.0, TAU, 32, Color(RING, 0.8 * come * (0.8 + 0.2 * sin(_ages[i] * 3.0))), 3.0, true)
	for i: int in numbered.size():
		var number := str(i + 1)
		var wide := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER)
		draw_circle(numbered[i], 27.0, PLATE)
		draw_arc(numbered[i], 27.0, 0.0, TAU, 40, RING, 3.0, true)
		draw_string(font, numbered[i] + Vector2(-wide.x * 0.5, font.get_ascent(NUMBER) - wide.y * 0.5), number, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER, RING)
	for i: int in clues.size():
		var at := Vector2(clues[i][0], clues[i][1])
		var text: String = clues[i][2]
		var plate := place(at, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE) + PAD * 2.0, taken)
		taken.append(plate)
		var out := clampf(shown - i, 0.0, 1.0)
		if out <= 0.0:
			continue
		var edge := Vector2(clampf(at.x, plate.position.x + 14.0, plate.end.x - 14.0), plate.end.y if plate.end.y < at.y else plate.position.y)
		draw_line(at, edge, Color(RING, out), 2.5, true)
		draw_arc(at, lerpf(46.0, 17.0, ease(out, 0.3)), 0.0, TAU, 32, Color(RING, out), 3.0, true)
		draw_rect(plate, Color(PLATE, PLATE.a * out))
		draw_rect(plate, Color(RING, 0.5 * out), false, 1.5)
		draw_string(font, plate.position + Vector2(PAD.x, PAD.y + font.get_ascent(SIZE)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(RING, out))


## A free spot for a note of that size beside its mark, inside the patch.
func place(at: Vector2, needed: Vector2, taken: Array[Rect2]) -> Rect2:
	var left := clampf(at.x - needed.x * 0.5, 8.0, maxf(8.0, TraceReader.PATCH.x - needed.x - 8.0))
	var best := Rect2(Vector2(left, 8.0), needed)
	for lift: float in [-34.0 - needed.y, 34.0, -78.0 - needed.y, 78.0, -122.0 - needed.y, 122.0, 166.0]:
		var spot := Rect2(Vector2(left, at.y + lift), needed)
		if spot.position.y < 6.0 or spot.end.y > TraceReader.PATCH.y - 6.0:
			continue
		if taken.all(func(other: Rect2) -> bool: return not other.grow(6.0).intersects(spot)):
			return spot
	return best
