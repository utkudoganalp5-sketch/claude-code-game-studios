class_name HintKeeper
extends RefCounted
## Decides when a hint is worth saying: only once the player is stuck or has just died. Someone
## who works it out alone never sees it. Design: design/gdd/quiet-guidance.md.
## Usage: keeper.offer("mirror", x); say what keeper.tick(delta, x) returns when it is not "".

## Seconds without getting any further before a hint comes.
const PATIENCE := 9.0
## Rules nobody could guess in time. They are said at once.
const AT_ONCE: Array[String] = ["fight", "unread"]
## How far on the hero must be for a step to count, and for a hint to be left behind.
const STEP := 45.0
const BEHIND := 700.0

var _waiting: String = ""
var _said: String = ""
var _place: float = 0.0
var _far: float = -INF
var _still: float = 0.0


## A hint might be needed from here on. Returns it when it can't wait, else "".
func offer(id: String, x: float) -> String:
	if id in AT_ONCE:
		return id
	_waiting = id
	_said = ""
	_place = x
	_far = x
	_still = 0.0
	return ""


## Counts how long the hero got no further. Returns the hint to say now, or "".
func tick(delta: float, x: float) -> String:
	if x > _far + STEP:
		_far = x
		_still = 0.0
	else:
		_still += delta
	if x > _place + BEHIND:
		_waiting = ""
		_said = ""
	if _waiting == "" or _still < PATIENCE:
		return ""
	return _say()


## The hero died and stands at a checkpoint again. Returns the hint that might have saved them.
func after_death(x: float) -> String:
	_far = x
	_still = 0.0
	return _say() if _waiting != "" else _said


func _say() -> String:
	_said = _waiting
	_waiting = ""
	return _said
