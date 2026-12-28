class_name ScarfScrap
extends Node2D
## A scrap of Eli's red scarf that the wind lets go. Falls in slow swings and lies still.

const RED := Color("e0483a")

@export var fall_time: float = 3.2

var _clock: float = 0.0
var _down: float = 1.0
var _goal := Vector2.ZERO


func fall(to: Vector2) -> void:
	_goal = to
	_down = 0.0
	visible = true
	create_tween().tween_property(self, "_down", 1.0, fall_time)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	global_position = _goal + Vector2(sin(_down * 9.0) * 46.0 * (1.0 - _down) - 60.0 * (1.0 - _down), -240.0 * (1.0 - _down) - 3.0)
	queue_redraw()


func _draw() -> void:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var life := 1.0 - _down * 0.8
	for i: int in 9:
		var y := sin(_clock * 6.0 + i * 0.9) * 6.0 * life
		top.append(Vector2(i * 6.0 - 24.0, y - 5.0))
		low.append(Vector2(i * 6.0 - 24.0, y + 3.0 + (3.0 if i % 3 == 0 and i > 5 else 0.0)))
	low.reverse()
	draw_colored_polygon(top + low, RED)
	draw_polyline(top, RED.lightened(0.3), 1.5)
