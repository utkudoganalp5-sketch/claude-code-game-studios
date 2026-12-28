class_name MemoryRow
extends Control
## How much of the hero Eli still remembers: one small flame for each trace of the chapter.

const LIT := Color("ffd27a")
const OUT := Color(1.0, 0.9, 0.75, 0.22)

var _count: int = 0
var _total: int = 0
var _fresh: float = 1.0
var _new: bool = false


## Shows so many lit flames. The last one flares up when it is new.
func show_count(count: int, total: int, is_new: bool = false) -> void:
	_count = count
	_total = total
	_new = is_new
	_fresh = 0.0 if is_new else 1.0
	if is_new:
		create_tween().tween_method(_flare, 0.0, 1.0, 1.2).set_delay(TraceReader.NOTE_PAUSE * 3.0 + 0.9)
	queue_redraw()


func _flare(value: float) -> void:
	_fresh = value
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var text := "What Eli remembers of you"
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var x := (size.x - width - 16.0 - _total * 24.0) * 0.5
	draw_string(font, Vector2(x, size.y * 0.5 + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("e8d9c2"))
	for i: int in _total:
		var at := Vector2(x + width + 26.0 + i * 24.0, size.y * 0.5)
		var on := i < _count
		var grown := 1.0
		if _new and i == _count - 1:
			on = _fresh > 0.0
			grown = 1.0 + 0.9 * sin(PI * _fresh)
		if on:
			draw_circle(at, 11.0 * grown, Color(LIT, 0.22))
		var flame := PackedVector2Array([Vector2(0, -9), Vector2(5, -1), Vector2(4, 5), Vector2(0, 7), Vector2(-4, 5), Vector2(-5, -1)])
		draw_colored_polygon(Transform2D(0.0, Vector2.ONE * grown, 0.0, at) * flame, LIT if on else OUT)
