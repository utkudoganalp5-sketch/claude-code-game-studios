class_name Padlock
extends RefCounted
## A small padlock, drawn on whatever is closed.

const INK := Color("ffeccc")


## Draws one centred on a point.
static func paint(on: CanvasItem, at: Vector2) -> void:
	on.draw_arc(at + Vector2(0, -4), 7.0, PI, TAU, 16, INK, 3.0, true)
	on.draw_rect(Rect2(at + Vector2(-10, -4), Vector2(20, 16)), INK)
	on.draw_circle(at + Vector2(0, 3), 2.6, Color(0.09, 0.07, 0.15))
	on.draw_line(at + Vector2(0, 3), at + Vector2(0, 8), Color(0.09, 0.07, 0.15), 2.0)
