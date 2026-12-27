class_name Shockwave
extends Node2D
## A ridge of sand running along the ground from a giant's fist. Jump over it.

@export var speed: float = 390.0
@export var travel: float = 620.0
@export var height: float = 34.0

var way: float = 1.0
var hero: Player
var _gone: float = 0.0


func _physics_process(delta: float) -> void:
	global_position.x += way * speed * delta
	_gone += speed * delta
	if _gone >= travel:
		queue_free()
		return
	var gap := hero.global_position - global_position
	if absf(gap.x) < 24.0 and gap.y > -height and gap.y < 30.0:
		hero.take_hit(global_position - Vector2(way * 30.0, 0))
	queue_redraw()


func _draw() -> void:
	var left := 1.0 - _gone / travel
	var tall := height * (0.6 + 0.7 * left)
	draw_colored_polygon([Vector2(-46 * way, 4), Vector2(-14 * way, -tall * 0.7), Vector2(9 * way, -tall), Vector2(20 * way, -tall * 0.5), Vector2(25 * way, 4)], Color("241a30"))
	draw_polyline([Vector2(-46 * way, 2), Vector2(-14 * way, -tall * 0.7), Vector2(9 * way, -tall), Vector2(20 * way, -tall * 0.5)], Color(1.0, 0.8, 0.5, 0.95), 3.5)
