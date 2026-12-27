class_name GustZone
extends Node2D
## A stretch where the wind rises and falls. While it roars nobody hears a step.
## The node is its left end, on the ground.

@export var length: float = 1800.0
@export var calm_time: float = 5.0
@export var blow_time: float = 4.2
@export var rise_time: float = 0.9
## Share of a noise's reach that is left while it blows.
@export var muffle: float = 0.12
## The wind covers steps from this strength on, so a late stop is forgiven.
@export var cover_from: float = 0.3

var strength: float = 0.0
var _time: float = 0.0


func restart() -> void:
	_time = 0.0
	strength = 0.0


func holds(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + length


## What is left of a noise made at a place, 0..1.
func hearing_at(x: float) -> float:
	return muffle if holds(x) and strength > cover_from else 1.0


## The wind at a moment of its cycle: 0 in the calm, 1 at full roar.
func strength_at(time: float) -> float:
	var at := fmod(time, calm_time + blow_time)
	return clampf(minf((at - calm_time) / rise_time, (calm_time + blow_time - at) / rise_time), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	strength = strength_at(_time)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if strength <= 0.0 or camera == null:
		return
	var middle := camera.global_position.x - global_position.x
	if middle < -900.0 or middle > length + 900.0:
		return
	for i: int in 46:
		var deep := 0.5 + 0.5 * sin(i * 12.9)
		var x := middle + 900.0 - fposmod(_time * (900.0 + 700.0 * deep) + i * 397.0, 1800.0)
		if x < 0.0 or x > length:
			continue
		var y := -6.0 - fmod(i * 67.0, 330.0) + sin(_time * 5.0 + i) * 7.0
		draw_line(Vector2(x, y), Vector2(x + 90.0 + 90.0 * deep, y - 3.0), Color(1.0, 0.8, 0.52, strength * (0.16 + 0.3 * deep)), 2.0 + 2.0 * deep)
