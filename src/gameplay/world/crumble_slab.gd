class_name CrumbleSlab
extends StaticBody2D
## A dry crust over nothing. It gives way shortly after a foot lands on it, then forms again.

signal sounded(cue: StringName)

enum State { WHOLE, SHAKING, FALLEN }

@export var width: float = 110.0
@export var hold_time: float = 0.55
@export var return_time: float = 2.6

var state: State = State.WHOLE
var hero: Player
var _time: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 14.0)
	_shape.shape = box
	_shape.position.y = 7.0
	add_child(_shape)


func reset() -> void:
	state = State.WHOLE
	_time = 0.0
	_shape.set_deferred(&"disabled", false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	match state:
		State.WHOLE:
			if hero and hero.is_on_floor() and absf(hero.global_position.x - global_position.x) < width * 0.5 + 8.0 and absf(hero.global_position.y - global_position.y) < 12.0:
				state = State.SHAKING
				_time = 0.0
				sounded.emit(&"crumble")
			return
		State.SHAKING:
			if _time >= hold_time:
				state = State.FALLEN
				_time = 0.0
				_shape.set_deferred(&"disabled", true)
				var grains := SandBurst.make(self, Vector2(0, 8), Vector2(width * 0.45, 6), 40)
				grains.finished.connect(grains.queue_free)
		State.FALLEN:
			if _time >= return_time:
				reset()
	_time += delta
	queue_redraw()


func _draw() -> void:
	var shake := sin(_time * 70.0) * 2.0 if state == State.SHAKING else 0.0
	var drop := _time * _time * 900.0 if state == State.FALLEN else 0.0
	if drop > 700.0:
		return
	var half := width * 0.5
	var at := Vector2(shake, drop)
	draw_colored_polygon([at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(half - 14, 15), at + Vector2(8, 25), at + Vector2(-half + 20, 13)], Color("241a30"))
	draw_line(at + Vector2(-half, 1), at + Vector2(half, 1), Color(1.0, 0.76, 0.44, 0.9), 3.0)
	for x: float in [-0.25, 0.1, 0.31]:
		draw_line(at + Vector2(width * x, 1), at + Vector2(width * x + 6, 11), Color(1.0, 0.76, 0.44, 0.55), 2.0)
