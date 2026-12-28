class_name ChoiceMark
extends Node2D
## A place to stand for a choice. Its ring fills while the hero stands there; then it is made.

signal chosen

@export var reach: float = 46.0
@export var hold_time: float = 1.5

var hero: Player
var open: bool = false:
	set(value):
		open = value
		visible = open
		held = 0.0
var held: float = 0.0

var _clock: float = 0.0


func _ready() -> void:
	z_index = 3
	open = false


func _physics_process(delta: float) -> void:
	if not open:
		return
	_clock += delta
	var near := absf(hero.global_position.x - global_position.x) < reach and hero.is_on_floor() and absf(hero.velocity.x) < 20.0
	held = held + delta if near else maxf(0.0, held - delta * 2.0)
	if held >= hold_time:
		open = false
		chosen.emit()
	queue_redraw()


func _draw() -> void:
	var tip := Vector2(0, -148 - 5.0 * sin(_clock * 2.4))
	draw_arc(tip, 17.0, 0.0, TAU, 40, Color(1.0, 0.92, 0.7, 0.35), 3.0, true)
	if held > 0.0:
		draw_arc(tip, 17.0, -PI * 0.5, -PI * 0.5 + TAU * held / hold_time, 40, Color(1.0, 0.92, 0.7, 1.0), 5.0, true)
	draw_circle(tip, 5.0, Color(1.0, 0.92, 0.7, 0.9))
