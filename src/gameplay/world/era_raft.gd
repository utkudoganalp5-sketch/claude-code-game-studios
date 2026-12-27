class_name EraRaft
extends AnimatableBody2D
## A raft in a dry cistern. In the memory the water is back and carries it up.

@export var now_y: float = 620.0
@export var then_y: float = 240.0
@export var speed: float = 190.0
@export var width: float = 256.0
## The cistern's floor.
@export var floor_y: float = 640.0

var _goal: float
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"era")
	sync_to_physics = false
	z_index = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 18)
	shape.shape = box
	shape.position.y = 9.0
	add_child(shape)
	restart()


func restart() -> void:
	_goal = now_y
	position.y = now_y
	reset_physics_interpolation()


func set_era(memory: bool) -> void:
	_goal = then_y if memory else now_y


func _physics_process(delta: float) -> void:
	position.y = move_toward(position.y, _goal, speed * delta)


func _process(delta: float) -> void:
	_clock += delta
	if OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	var half := width * 0.5
	var deep := floor_y - position.y
	if deep > 24.0:
		var line := PackedVector2Array()
		for i: int in 25:
			line.append(Vector2(lerpf(-half - 5.0, half + 5.0, i / 24.0), 13.0 + sin(_clock * 2.2 + i * 0.7) * 2.5))
		var water := line.duplicate()
		water.append(Vector2(half + 5.0, deep))
		water.append(Vector2(-half - 5.0, deep))
		draw_colored_polygon(water, Color(0.13, 0.42, 0.52, 0.8))
		draw_polyline(line, Color(0.75, 0.95, 0.95, 0.9), 2.5, true)
	for i: int in 9:
		draw_rect(Rect2(-half + i * width / 9.0, 0, width / 9.0 - 3.0, 17), SilhouetteRig.INK)
	draw_line(Vector2(-half, 0), Vector2(half, 0), Color(1.0, 0.8, 0.45, 0.9), 2.5)
	for x: float in [-half + 26.0, half - 26.0]:
		draw_line(Vector2(x, -3), Vector2(x, 20), Color("a9743c"), 4.0)
