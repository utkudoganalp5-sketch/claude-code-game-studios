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
			if _time >= return_time and not _is_filled():
				reset()
	_time += delta
	queue_redraw()


## Whether the hero is where the crust would form: it never closes around anyone.
func _is_filled() -> bool:
	return hero != null and Rect2(global_position + Vector2(-width * 0.5 - 16.0, -2.0), Vector2(width + 32.0, 104.0)).has_point(hero.global_position)


func _draw() -> void:
	var shake := sin(_time * 70.0) * 2.0 if state == State.SHAKING else 0.0
	var drop := _time * _time * 900.0 if state == State.FALLEN else 0.0
	if drop > 700.0:
		return
	var half := width * 0.5
	var at := Vector2(shake, drop)
	draw_colored_polygon([at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(half - 14, 15), at + Vector2(8, 25), at + Vector2(-half + 20, 13)], Color("241a30"))
	if state == State.SHAKING: # grains run out of the cracks before it goes
		for i: int in 7:
			var fall := fmod(_time * 190.0 + i * 23.0, 70.0)
			draw_circle(Vector2(-half + 12.0 + i * (width - 24.0) / 6.0, 14.0 + fall), 1.6, Color(1.0, 0.8, 0.5, 1.0 - fall / 70.0))
	draw_line(at + Vector2(-half, 1), at + Vector2(half, 1), Color(1.0, 0.76, 0.44, 0.9), 3.0)
	for x: float in [-0.25, 0.1, 0.31]:
		draw_line(at + Vector2(width * x, 1), at + Vector2(width * x + 6, 11), Color(1.0, 0.76, 0.44, 0.55), 2.0)
