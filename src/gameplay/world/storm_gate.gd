class_name StormGate
extends Node2D
## The city's last gate: a slab hanging in an arch, held up until the hero is through.
## The node stands on the threshold.

const TALL := 210.0

@export var fall_time: float = 0.45

var _drop: float = 0.0
var _body: StaticBody2D
var _shape: CollisionShape2D


func _ready() -> void:
	_body = StaticBody2D.new()
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(44, 500)
	_shape.shape = box
	_shape.position = Vector2(0, -250)
	_body.add_child(_shape)
	add_child(_body)
	open()


func open() -> void:
	_drop = 0.0
	_shape.set_deferred(&"disabled", true)
	queue_redraw()


func shut() -> void:
	_shape.set_deferred(&"disabled", false)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_method(_fall, 0.0, 1.0, fall_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _fall(value: float) -> void:
	_drop = value
	queue_redraw()


func _draw() -> void:
	var ink := SilhouetteRig.INK
	var lip := Color(1.0, 0.8, 0.5, 0.65)
	var foot := lerpf(-TALL, 0.0, _drop)
	draw_rect(Rect2(-22, foot - 250.0, 44, 250), Color("3a2836"))
	for i: int in 5:
		draw_line(Vector2(-22, foot - 24.0 - i * 48.0), Vector2(22, foot - 24.0 - i * 48.0), Color(lip, 0.28), 3.0)
	draw_line(Vector2(-22, foot), Vector2(22, foot), lip, 4.0)
	for x: float in [-78.0, 32.0]:
		draw_rect(Rect2(x, -560, 46, 566), ink)
		draw_line(Vector2(x, -560), Vector2(x, 0), Color(lip, 0.35), 2.5)
	draw_colored_polygon([Vector2(-150, -540), Vector2(150, -540), Vector2(124, -640), Vector2(0, -690), Vector2(-124, -640)], ink)
	draw_arc(Vector2(0, -596), 30.0, 0, TAU, 28, lip, 3.0)
