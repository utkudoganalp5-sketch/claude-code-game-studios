class_name ShadowSelf
extends Node2D
## The hero's own shadow, come loose. It does what the hero did, a while later: useful while it
## follows, deadly once it hunts, and in the duel only weak while light holds it.
## Design: design/gdd/game-concept.md, chapter 5.

signal struck(left: int)
signal beaten
## Light took hold of it in the duel.
signal caught
## A blow went through it, out of the light.
signal shrugged
signal sounded(cue: StringName)

enum Mode { AWAY, FOLLOW, HUNT, DUEL }

## Steps of the past that are kept, at 60 a second.
const KEPT := 480
const RATE := 60.0
## The size of the ring that shows how long it is held.
const RING := 68.0

## Seconds behind the hero, while it follows and while it hunts.
@export var follow_delay: float = 3.0
@export var hunt_delay: float = 1.7
## And in the duel, before the first, the second and the third blow.
@export var duel_delays: PackedFloat32Array = PackedFloat32Array([1.8, 1.65, 1.5])
## How near it hurts.
@export var touch: float = 32.0
@export var stun_time: float = 2.6
## What a player who keeps losing is given on top: seconds held, and seconds behind.
@export var gentle_stun: float = 1.2
@export var gentle_delay: float = 0.5
## How long light cannot hold it again after it let go.
@export var stun_rest: float = 1.6
@export var away_time: float = 1.5
## How much faster than the hero it makes up for lost time.
@export var catch_up: float = 1.5

var hero: Player
## 0 as designed, 1 as gentle as it gets.
var gentle: float = 0.0
## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
var mode: Mode = Mode.AWAY
var held: float = 0.0 ## seconds the light still holds it
var hits: int = 0
var _trail: Array[Array] = []
var _behind: float = 0.0 ## how many steps of the trail lie before it
var _rest: float = 0.0
var _away: float = 0.0

@onready var rig: SilhouetteRig = $Rig


func _ready() -> void:
	add_to_group(&"struck_by_staff")
	rig.casts = false
	leave()


## Out of the world, and out of reach.
func leave() -> void:
	mode = Mode.AWAY
	visible = false
	_trail.clear()


func start(as_what: Mode) -> void:
	mode = as_what
	hits = 0
	_hide_for(0.0)


## Steps lost: it begins again where the hero stands now, that much later.
func _hide_for(seconds: float) -> void:
	_trail.clear()
	_behind = 0.0
	_away = seconds
	held = 0.0
	_rest = 0.0
	visible = false
	queue_redraw()


func delay() -> float:
	match mode:
		Mode.FOLLOW:
			return follow_delay
		Mode.DUEL:
			return duel_delays[mini(hits, duel_delays.size() - 1)] + gentle_delay * gentle
	return hunt_delay


## True when it stands on something with its weight.
func is_solid() -> bool:
	return visible and mode == Mode.FOLLOW and rig.airborne < 0.1


## A blow of the staff. It only feels one while the light holds it.
func strike(_from: Vector2) -> void:
	if mode != Mode.DUEL or not visible:
		return
	if held <= 0.0:
		sounded.emit(&"thud")
		shrugged.emit()
		return
	hits += 1
	sounded.emit(&"burn")
	SandBurst.make(get_parent(), position + Vector2(0, -45), Vector2(16, 42), 60)
	if hits >= duel_delays.size():
		leave()
		beaten.emit()
		return
	_hide_for(away_time)
	struck.emit(duel_delays.size() - hits)


func _physics_process(delta: float) -> void:
	if mode == Mode.AWAY:
		return
	if _away > 0.0:
		_away -= delta
		return
	_trail.append([hero.global_position, hero.rig.snapshot()])
	_behind += 1.0
	if _trail.size() > KEPT:
		_trail.pop_front()
	_rest = maxf(0.0, _rest - delta)
	if held > 0.0:
		held -= delta
		_rest = stun_rest
		rig.glow = 1.0
		queue_redraw()
		return
	var wanted := delay() * RATE
	if _behind < wanted and not visible:
		return
	if not visible:
		visible = true
		rig.fade = 0.0
		sounded.emit(&"whisper")
	if _behind > wanted:
		_behind = maxf(wanted, _behind - (catch_up if _behind > wanted + 2.0 else 1.0))
	var now: Array = _trail[clampi(_trail.size() - 1 - int(_behind), 0, _trail.size() - 1)]
	var jumped := global_position.distance_to(now[0]) > 90.0
	global_position = now[0]
	rig.take(now[1])
	rig.fade = move_toward(rig.fade, 0.9, delta * 2.0)
	if jumped:
		reset_physics_interpolation()
		rig.reset_scarf()
	if mode == Mode.FOLLOW:
		return
	if is_lit.call(global_position + Vector2(0, -50)):
		if mode == Mode.HUNT:
			SandBurst.make(get_parent(), position + Vector2(0, -45), Vector2(16, 42), 70)
			sounded.emit(&"wrong")
			leave()
			return
		if _rest <= 0.0:
			held = stun_time + gentle_stun * gentle
			sounded.emit(&"chain")
			caught.emit()
			return
	if global_position.distance_to(hero.global_position) < touch and hero.take_hit(global_position):
		_hide_for(1.0)


## A ring that runs out while the light holds it: now is the time to strike.
func _draw() -> void:
	if mode != Mode.DUEL or held <= 0.0:
		return
	var left := clampf(held / (stun_time + gentle_stun * gentle), 0.0, 1.0)
	var middle := Vector2(0, -48)
	draw_arc(middle, RING, 0.0, TAU, 48, Color(1.0, 0.86, 0.5, 0.22), 9.0, true)
	draw_arc(middle, RING, -PI * 0.5, -PI * 0.5 + TAU * left, 48, Color(1.0, 0.9, 0.62, 0.95), 6.0, true)
