class_name PushStone
extends CharacterBody2D
## A block the hero shoves along the ground, to stand on. It is heavy: it needs a moment to break
## loose, gathers way, and grinds on a little when let go. It never leaves its stretch.

signal sounded(cue: StringName)

## Half the hero's body, and how near a hand counts as touching.
const HERO_HALF := 14.0
const TOUCH := 7.0

@export var speed: float = 88.0
@export var gravity: float = 1550.0
@export var size: Vector2 = Vector2(92, 92)
## How far it may travel left and right of where it starts.
@export var reach: Vector2 = Vector2(0, 400)
## Seconds of leaning before it breaks loose, and how fast it gathers and loses way.
@export var stick_time: float = 0.16
@export var gather: float = 230.0
@export var slow_down: float = 420.0

## Set by a chapter: nothing can move it now.
var held: bool = false
var _home: Vector2
var _push: float = 0.0
var _leaning: float = 0.0
var _grind: float = 0.0
var _dust: float = 0.0
var _clock: float = 0.0
var _rock: float = 0.0
var _fell: float = 0.0
var _groove: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"pushable")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_home = position


func reset() -> void:
	position = _home
	velocity = Vector2.ZERO
	_leaning = 0.0
	_push = 0.0
	_rock = 0.0
	_groove = Vector2.ZERO
	reset_physics_interpolation()
	queue_redraw()


## Whether somebody standing there, facing way, has their hands on it.
func is_leaned_on(feet: Vector2, way: float) -> bool:
	var gap := (global_position.x - feet.x) * way - size.x * 0.5 - HERO_HALF
	return gap > -8.0 and gap < TOUCH and absf(global_position.y - feet.y) < size.y * 0.5


## Called by the hero each step it leans on the stone; way is -1 or 1.
func shove(way: float) -> void:
	_push = way


func _physics_process(delta: float) -> void:
	_clock += delta
	if held:
		_push = 0.0
	_leaning = _leaning + delta if _push != 0.0 else 0.0
	if _push != 0.0 and _leaning > stick_time:
		# It catches and slips on the sand instead of gliding.
		var slip := 0.84 + 0.16 * sin(_clock * 13.0) * sin(_clock * 5.3)
		velocity.x = move_toward(velocity.x, _push * speed * slip, gather * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, slow_down * delta)
	velocity.y += gravity * delta
	_fell = maxf(_fell, velocity.y)
	var before := position.x
	move_and_slide()
	if is_on_floor():
		if _fell > 220.0:
			sounded.emit(&"quake")
			_raise(0.0, 16)
		_fell = 0.0
	var kept := clampf(position.x, _home.x - reach.x, _home.x + reach.y)
	if kept != position.x:
		position.x = kept
		velocity.x = 0.0
	_push = 0.0
	var moved := position.x - before
	_rock = lerpf(_rock, clampf(moved * 0.006, -0.014, 0.014) + (0.004 * sin(_clock * 21.0) if absf(moved) > 0.3 else 0.0), 1.0 - exp(-delta * 14.0))
	if absf(moved) > 0.25:
		_groove = Vector2(minf(_groove.x, position.x - _home.x), maxf(_groove.y, position.x - _home.x))
		_grind -= delta
		_dust -= delta
		if _grind <= 0.0:
			_grind = 0.42
			sounded.emit(&"stone")
		if _dust <= 0.0:
			_dust = 0.11
			_raise(signf(moved), 3)
	if OnScreen.near(self):
		queue_redraw()


func _raise(way: float, amount: int) -> void:
	DustPuff.make(get_parent(), global_position + Vector2(way * size.x * 0.48, -1.0), amount, Color(SilhouetteRig.rim, 0.4), 8.0 if way != 0.0 else size.x * 0.5)


func _draw() -> void:
	var half := size.x * 0.5
	if _groove != Vector2.ZERO: # the way it was dragged stays in the sand
		var from := _home.x - position.x + _groove.x - half + 6.0
		var to := _home.x - position.x + _groove.y + half - 6.0
		draw_line(Vector2(from, 2.0), Vector2(to, 2.0), Color(0.08, 0.03, 0.08, 0.55), 4.0)
		draw_line(Vector2(from, 5.0), Vector2(to, 5.0), Color(SilhouetteRig.rim, 0.28), 1.5)
	draw_set_transform(Vector2(half * signf(_rock), 0.0) - Vector2(half * signf(_rock), 0.0).rotated(_rock), _rock)
	Stonework.block(self, Rect2(-half, -size.y, size.x, size.y), 0.21)
	Stonework.eye(self, Vector2(0, -size.y * 0.5), 25.0)
	draw_set_transform(Vector2.ZERO)
