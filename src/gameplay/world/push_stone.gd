class_name PushStone
extends CharacterBody2D
## A block the hero shoves along the ground, to stand on. It never leaves its stretch.

signal sounded(cue: StringName)

@export var speed: float = 78.0
@export var gravity: float = 1550.0
@export var size: Vector2 = Vector2(92, 92)
## How far it may travel left and right of where it starts.
@export var reach: Vector2 = Vector2(0, 400)

## Set by a chapter: nothing can move it now.
var held: bool = false
var _home: Vector2
var _push: float = 0.0
var _grind: float = 0.0


func _ready() -> void:
	_home = position


func reset() -> void:
	position = _home
	velocity = Vector2.ZERO
	reset_physics_interpolation()


## Called by the hero each step it leans on the stone; way is -1 or 1.
func shove(way: float) -> void:
	_push = way


func _physics_process(delta: float) -> void:
	if held:
		_push = 0.0
		return
	velocity.x = _push * speed
	velocity.y += gravity * delta
	var before := position.x
	move_and_slide()
	position.x = clampf(position.x, _home.x - reach.x, _home.x + reach.y)
	_push = 0.0
	if absf(position.x - before) > 0.2:
		_grind -= delta
		if _grind <= 0.0:
			_grind = 0.42
			sounded.emit(&"stone")


func _draw() -> void:
	var half := size.x * 0.5
	draw_colored_polygon([Vector2(-half, 0), Vector2(-half, -size.y + 7), Vector2(-half + 9, -size.y), Vector2(half - 12, -size.y), Vector2(half, -size.y + 9), Vector2(half, 0)], Color("241a30"))
	draw_polyline([Vector2(-half, -size.y + 7), Vector2(-half + 9, -size.y), Vector2(half - 12, -size.y), Vector2(half, -size.y + 9)], Color(1.0, 0.76, 0.44, 0.9), 3.0)
	for ring: float in [26.0, 15.0]: # the same eye is carved on every stone that can move
		draw_arc(Vector2(0, -size.y * 0.5), ring, 0, TAU, 28, Color(1.0, 0.76, 0.44, 0.5), 2.5)
