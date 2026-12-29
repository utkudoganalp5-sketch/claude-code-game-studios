class_name HintKeeper
extends RefCounted
## Decides when a hint is worth saying: once the player is stuck or has just died, and again for
## as long as that lasts. Someone who works it out alone never hears it.
## Design: design/gdd/quiet-guidance.md.
## Usage: keeper.offer("mirror", x); when keeper.tick(delta, x) returns true, say a hint:
## keeper.current() if there is one, or whatever the place itself has to say.

## Seconds without getting any further before a hint comes: one that was offered, and any other.
const PATIENCE := 9.0
const PATIENCE_PLACE := 14.0
## And before it is said again.
const AGAIN := 16.0
## How often it is said to someone who does nothing at all. They may have put the game down.
const IDLE_TURNS := 2
## Rules nobody could guess in time. They are said at once, the first time they matter.
const AT_ONCE: Array[String] = ["fight", "unread", "quiet", "howl", "sleepers", "lamps", "digger", "roll", "through", "counter"]
## How far on the hero must be for a step to count, and for a hint to be left behind.
const STEP := 45.0
const BEHIND := 700.0

## How often the player was helped at this place.
var turn: int = 0
var _hint: String = ""
var _place: float = 0.0
var _far: float = -INF
var _still: float = 0.0
var _due: float = PATIENCE_PLACE
var _idle: int = 0
var _last_x: float = INF


## A hint might be needed from here on. Returns true when it can't wait.
func offer(id: String, x: float) -> bool:
	_hint = id
	_place = x
	_far = x
	_still = 0.0
	turn = 0
	if id in AT_ONCE:
		_due = AGAIN
		return true
	_due = PATIENCE
	return false


## The hint that was offered here, or "".
func current() -> String:
	return _hint


## This hint has done its work.
func drop(id: String) -> void:
	if _hint == id:
		_hint = ""


## Counts how long the hero got no further. Returns true when it is time to help.
func tick(delta: float, x: float) -> bool:
	if x > _far + STEP:
		_far = x
		_still = 0.0
		_idle = 0
		if turn > 0 or _hint == "":
			_due = PATIENCE_PLACE
			turn = 0
	else:
		_still += delta
	if x > _place + BEHIND:
		_hint = ""
	if absf(x - _last_x) > STEP:
		_last_x = x
		_idle = 0
	if _still < _due or _idle >= IDLE_TURNS:
		return false
	_still = 0.0
	_due = AGAIN
	_idle += 1
	turn += 1
	return true


## The hero died and stands at a checkpoint again: help at once, and then as before.
func after_death(x: float) -> void:
	_far = x
	_still = 0.0
	_due = AGAIN
	_idle = 0
	_last_x = x
