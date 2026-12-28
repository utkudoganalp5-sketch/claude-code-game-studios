class_name KeepsakeRow
extends Control
## The carved animals found so far, side by side on the pause screen. The missing ones are only
## empty places in the sand: how many there are, never what or where.

const GAP := 58.0

var _found: Array = []


## Shows these ids.
func show_found(ids: Array) -> void:
	_found = ids
	visible = not ids.is_empty()
	queue_redraw()


func _draw() -> void:
	var x := size.x * 0.5 - GAP * (Keepsake.ALL.size() - 1) * 0.5
	for id: String in Keepsake.ALL:
		var at := Vector2(x, size.y - 8.0)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, 17.0, Color(1.0, 0.9, 0.75, 0.13))
		draw_set_transform(Vector2.ZERO)
		if id in _found:
			Keepsake.paint(self, id, at)
		x += GAP
