class_name HintIcon
extends Control
## The little picture beside a hint: the button it speaks of, or the sun, the wind, a quiet step.

var _what: String = ""


func show_icon(what: String) -> void:
	_what = what
	queue_redraw()


func _draw() -> void:
	var at := size * 0.5
	var ink := Color(1.0, 0.86, 0.62)
	draw_circle(at, 22.0, Color(1.0, 0.72, 0.36, 0.13))
	draw_arc(at, 22.0, 0, TAU, 40, Color(ink, 0.55), 1.6, true)
	match _what:
		"jump", "attack", "roll", "interact":
			TouchControls.draw_icon(self, StringName(_what), at, ink, 0.72)
		"move":
			draw_circle(at, 7.0, ink)
			for way: float in [-1.0, 1.0]:
				draw_polyline([at + Vector2(12 * way, -5), at + Vector2(17 * way, 0), at + Vector2(12 * way, 5)], ink, 2.4, true)
		"sun":
			draw_circle(at, 6.0, ink)
			for i: int in 8:
				var ray := Vector2.from_angle(i * TAU / 8.0)
				draw_line(at + ray * 9.5, at + ray * 14.5, ink, 2.2, true)
		"wind":
			for i: int in 3:
				var y := -7.0 + i * 7.0
				draw_line(at + Vector2(-13, y), at + Vector2(5 + 3 * (i % 2), y), ink, 2.4, true)
				draw_arc(at + Vector2(5 + 3 * (i % 2), y - 3.0), 3.0, -2.4, PI * 0.5, 10, ink, 2.2, true)
		"bell":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -12), at + Vector2(3, -12), at + Vector2(7, -6), at + Vector2(8, 4), at + Vector2(12, 9), at + Vector2(-12, 9), at + Vector2(-8, 4), at + Vector2(-7, -6)]), ink)
			draw_circle(at + Vector2(0, 12), 2.8, ink)
		"quiet":
			for i: int in 3:
				draw_arc(at + Vector2(-7, 0), 5.0 + i * 5.0, -0.8, 0.8, 12, Color(ink, 1.0 - i * 0.28), 2.4, true)
			draw_line(at + Vector2(-13, 13), at + Vector2(13, -13), ink, 2.6, true)
