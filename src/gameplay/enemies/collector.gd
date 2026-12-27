class_name Collector
extends Node2D
## A Collector of the caravan. It cannot be killed. It sees only shadows: whoever stands in the
## light before it has theirs drawn out on its hook, and dies when it is gone. Dark is safety.
## Design: design/gdd/game-concept.md, Combat.

signal began(target: Node2D)
signal took(target: Node2D)
signal sounded(cue: StringName, at: Vector2)

enum State { WALK, TURN, PULL }

@export var facing: float = -1.0
## How far it walks right of the node and back; 0 stands guard and never turns.
@export var patrol: float = 0.0
@export var pace: float = 92.0
@export var turn_time: float = 1.6
@export var sight: float = 560.0
## Seconds until the hero's shadow is gone, and until a sand figure is.
@export var pull_time: float = 1.9
@export var decoy_time: float = 7.0
## The share of the hero's speed left while it pulls.
@export var grip: float = 0.5
## Seconds a shadow may be out of the light before the hook lets go.
@export var forgive: float = 0.12

## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
var targets: Array[Node2D] = []
var state: State = State.WALK
## 0 untouched, 1 the shadow is gone.
var pulled: float = 0.0
var prey: Node2D

var _home: Vector2
var _first_facing: float
var _time: float = 0.0
var _lost: float = 0.0
var _clock: float = 0.0
var _rig: SilhouetteRig


func _ready() -> void:
	add_to_group(&"struck_by_staff")
	_home = position
	_first_facing = facing
	_rig = SilhouetteRig.new()
	_rig.kind = SilhouetteRig.Kind.COLLECTOR
	_rig.scale = Vector2.ONE * 1.18
	add_child(_rig)


func restart() -> void:
	_let_go()
	position = _home
	facing = _first_facing
	state = State.WALK
	reset_physics_interpolation()


## A blow does nothing but turn it towards whoever struck, unless it is busy.
func strike(from: Vector2) -> void:
	sounded.emit(&"thud", global_position)
	if state != State.PULL and patrol > 0.0:
		facing = signf(from.x - global_position.x)


func sees(target: Node2D) -> bool:
	if not is_instance_valid(target) or not target.visible or (target is Player and (target as Player).state in [Player.State.DEAD, Player.State.SCRIPTED]):
		return false
	var gap := target.global_position - global_position
	return gap.x * facing > 0.0 and absf(gap.x) < sight and absf(gap.y) < 170.0 and is_lit.call(target.global_position + Vector2(0, -30))


func _physics_process(delta: float) -> void:
	_clock += delta
	_time += delta
	var speed := 0.0
	match state:
		State.WALK, State.TURN:
			pulled = maxf(0.0, pulled - delta)
			for target: Node2D in targets:
				if sees(target):
					_begin(target)
					break
			if state == State.WALK and patrol > 0.0:
				var goal := _home.x + (patrol if facing > 0.0 else 0.0)
				speed = pace
				position.x = move_toward(position.x, goal, pace * delta)
				if is_equal_approx(position.x, goal):
					state = State.TURN
					_time = 0.0
			elif state == State.TURN and _time > turn_time:
				facing = -facing
				state = State.WALK
		State.PULL:
			_pull(delta)
	_rig.facing = facing
	_rig.stride = move_toward(_rig.stride, 0.4 if speed > 0.0 else 0.0, delta * 2.0)
	_rig.phase += delta * speed / 22.0
	_rig.windup = move_toward(_rig.windup, 1.0 if state == State.PULL else 0.0, delta * 4.0)


func _begin(target: Node2D) -> void:
	state = State.PULL
	prey = target
	pulled = 0.0
	_lost = 0.0
	sounded.emit(&"pull", global_position)
	sounded.emit(&"chain", global_position)
	began.emit(target)


func _pull(delta: float) -> void:
	_lost = 0.0 if sees(prey) else _lost + delta
	if _lost > forgive or not is_instance_valid(prey):
		_let_go()
		return
	pulled += delta / (pull_time if prey is Player else decoy_time)
	if prey is Player:
		(prey as Player).drag = grip
	if pulled >= 1.0:
		var gone := prey
		_let_go()
		took.emit(gone)


func _let_go() -> void:
	if prey is Player:
		(prey as Player).drag = 1.0
	prey = null
	if state == State.PULL:
		state = State.WALK


func _process(_delta: float) -> void:
	if OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	var violet := Color(0.62, 0.42, 1.0)
	var eye := Vector2(26.0 * facing, -128)
	# What it watches: a faint cone along the ground, brighter while it pulls.
	var strong := 0.2 if state == State.PULL else 0.11
	draw_polygon([eye, Vector2(sight * facing, -150), Vector2(sight * facing, 0)], [Color(violet, strong * 2.2), Color(violet, 0.0), Color(violet, strong * 0.35)])
	if state != State.PULL or prey == null:
		return
	# The shadow itself, dragged along the ground to the hook, with the figure still in it.
	var from := prey.global_position - global_position
	var hook := Vector2(78.0 * facing, -36)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i: int in 17:
		var t := i / 16.0
		var at := from.lerp(hook, t * clampf(pulled * 3.0 + 0.25, 0.0, 1.0))
		at.y += sin(t * PI) * 9.0 + sin(_clock * 9.0 + t * 11.0) * 3.5 * t
		var wide := lerpf(15.0, 4.0, t) * (1.0 - 0.5 * pulled)
		top.append(at + Vector2(0, -wide))
		low.append(at + Vector2(0, wide * 0.4))
	low.reverse()
	draw_colored_polygon(top + low, Color(0.16, 0.07, 0.32, 0.92))
	draw_polyline(top, Color(violet, 0.9), 2.5, true)
	draw_circle(hook, 5.0 + 9.0 * pulled, Color(violet, 0.75))
