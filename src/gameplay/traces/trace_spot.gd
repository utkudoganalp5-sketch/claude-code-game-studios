class_name TraceSpot
extends Area2D
## A place in the sand that holds a trace. It glints until it is read.

signal reached(spot: TraceSpot)
signal left(spot: TraceSpot)

@export var trace_id: String = ""

var done: bool = false:
	set(value):
		done = value
		queue_redraw()

var _clock: float = 0.0


func _ready() -> void:
	z_index = 2
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player and not done:
			reached.emit(self))
	body_exited.connect(func(body: Node2D) -> void:
		if body is Player:
			left.emit(self))


func _process(delta: float) -> void:
	_clock += delta
	if not done and OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	if done:
		return
	var pulse := 0.5 + 0.5 * sin(_clock * 2.6)
	for i: int in 4:
		draw_set_transform(Vector2(-42 + i * 27, 3 + (i % 2) * 3), 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 9.0, Color(1.0, 0.86, 0.55, 0.55 + 0.4 * pulse))
	draw_set_transform(Vector2.ZERO)
	for i: int in 5: # grains rising from it
		var rise := fmod(_clock * 22.0 + i * 13.0, 64.0)
		draw_circle(Vector2(-34 + i * 17 + sin(_clock + i) * 5.0, -rise), 2.0, Color(1.0, 0.86, 0.55, 0.85 * (1.0 - rise / 64.0)))
	var tip := Vector2(0, -122 - pulse * 7.0)
	draw_colored_polygon([tip + Vector2(0, 11), tip + Vector2(-7, 0), tip + Vector2(0, -11), tip + Vector2(7, 0)], Color(1.0, 0.92, 0.7, 0.95))
