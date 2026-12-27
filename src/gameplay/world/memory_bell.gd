class_name MemoryBell
extends Node2D
## A bell on a wooden frame. A blow of the staff makes the well remember what was here.
## The node stands on the ground under it. Design: design/gdd/game-concept.md, chapter 3.

signal rung(bell: MemoryBell)

const YOKE := Vector2(0, -138)

## Seconds the memory lasts; 0 keeps it until a bell is struck again.
@export var hold: float = 0.0

var _angle: float = 0.0
var _speed: float = 0.0
var _ring: float = 0.0


func _ready() -> void:
	add_to_group(&"struck_by_staff")


## A blow of the staff, or of a sand hand.
func strike(from: Vector2) -> void:
	_speed += 7.0 * (1.0 if from.x <= global_position.x else -1.0)
	_ring = 1.0
	rung.emit(self)


func _physics_process(delta: float) -> void:
	_speed += (-38.0 * _angle - 1.1 * _speed) * delta
	_angle += _speed * delta
	_ring = maxf(0.0, _ring - delta * 0.7)


func _process(_delta: float) -> void:
	if OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	var ink := SilhouetteRig.INK
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon([Vector2(side * 44, 6), Vector2(side * 33, 6), Vector2(side * 27, -150), Vector2(side * 35, -150)], ink)
	draw_colored_polygon([Vector2(-46, -152), Vector2(46, -152), Vector2(38, -164), Vector2(-38, -164)], ink)
	var small := 0.78 if hold > 0.0 else 1.0
	var bronze := Color("a9743c").lerp(Color("ffe9b8"), 0.25 + 0.75 * _ring)
	draw_set_transform(YOKE + Vector2(0, -12), _angle * 0.5, Vector2.ONE * small)
	draw_line(Vector2(0, -2), Vector2(0, 10), ink, 5.0)
	draw_circle(Vector2(-_angle * 16.0, 63), 6.0, ink)
	var body: PackedVector2Array = [Vector2(-7, 8), Vector2(7, 8), Vector2(16, 18), Vector2(19, 38), Vector2(29, 58), Vector2(-29, 58), Vector2(-19, 38), Vector2(-16, 18)]
	draw_colored_polygon(body, bronze)
	body.append(body[0])
	draw_polyline(body, ink, 3.0)
	draw_line(Vector2(-22, 48), Vector2(22, 48), Color(ink, 0.6), 2.5)
	draw_set_transform(Vector2.ZERO)
	if _ring > 0.0:
		for i: int in 3:
			draw_arc(YOKE + Vector2(0, 26), 40.0 + (1.0 - _ring) * 230.0 + i * 24.0, 0, TAU, 48, Color(1.0, 0.86, 0.55, _ring * (0.5 - i * 0.14)), 3.0)
