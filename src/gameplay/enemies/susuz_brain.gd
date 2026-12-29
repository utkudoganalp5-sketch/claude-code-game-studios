class_name SusuzBrain
extends RefCounted
## What a Susuz decides, apart from how it moves or looks, so it can be tested alone.
## Usage: brain.tick(delta, heard, distance, lit) each physics step, then read brain.state.

signal changed(from: State, to: State)

enum State { DORMANT, SEARCH, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, DISSOLVE }

## The only moves allowed between states.
const TRANSITIONS: Dictionary = {
	State.DORMANT: [State.SEARCH, State.CHASE, State.STAGGER, State.DISSOLVE],
	State.SEARCH: [State.DORMANT, State.CHASE, State.STAGGER, State.DISSOLVE],
	State.CHASE: [State.SEARCH, State.WINDUP, State.STAGGER, State.DISSOLVE],
	State.WINDUP: [State.STRIKE, State.STAGGER, State.DISSOLVE],
	State.STRIKE: [State.RECOVER, State.STAGGER, State.DISSOLVE],
	State.RECOVER: [State.CHASE, State.SEARCH, State.STAGGER, State.DISSOLVE],
	State.STAGGER: [State.CHASE, State.DISSOLVE],
	State.DISSOLVE: [],
}

var state: State = State.DORMANT
var time_in_state: float = 0.0
var health: int
## Seconds longer it stands open after a blow that was rolled through.
var opening: float = 0.0
var _tuning: SusuzTuning


func _init(tuning: SusuzTuning) -> void:
	_tuning = tuning
	health = tuning.health


## Moves to a state if the table allows it. Returns whether it did.
func go(to: State) -> bool:
	if to not in TRANSITIONS[state]:
		return false
	var from := state
	state = to
	time_in_state = 0.0
	changed.emit(from, to)
	return true


## heard: a noise reached it. distance: to its target, INF with none.
func tick(delta: float, heard: bool, distance: float) -> void:
	time_in_state += delta
	var sees := distance <= _tuning.sight_range
	match state:
		State.DORMANT:
			if heard:
				go(State.SEARCH)
		State.SEARCH:
			if sees:
				go(State.CHASE)
			elif heard:
				time_in_state = 0.0
			elif time_in_state >= _tuning.search_time:
				go(State.DORMANT)
		State.CHASE:
			if distance <= _tuning.strike_range:
				go(State.WINDUP)
			elif distance > _tuning.lose_range:
				go(State.SEARCH)
		State.WINDUP:
			if time_in_state >= _tuning.windup_time:
				go(State.STRIKE)
		State.STRIKE:
			if time_in_state >= _tuning.strike_time:
				go(State.RECOVER)
		State.RECOVER:
			if time_in_state >= _tuning.recover_time + opening:
				opening = 0.0
				go(State.CHASE if distance <= _tuning.lose_range else State.SEARCH)
		State.STAGGER:
			if time_in_state >= _tuning.stagger_time:
				go(State.CHASE)


## True while its own missed blow has thrown it.
func is_off_balance() -> bool:
	return opening > 0.0 and state in [State.STRIKE, State.RECOVER]


## Whether it stands in the way. Someone who rolls gets past once its arm is up, and nobody else does.
func bars_way(rolling: bool) -> bool:
	match state:
		State.SEARCH, State.CHASE:
			return _tuning.bars_way
		State.WINDUP:
			return _tuning.bars_way and not (rolling and is_arm_up())
		State.STRIKE:
			return _tuning.bars_way and not rolling
	return false


## True in the part of the windup that leaves room to roll through.
func is_arm_up() -> bool:
	return state == State.WINDUP and time_in_state >= _tuning.windup_time * _tuning.opens_at


## A staff blow. Only light lets it hurt: returns true when it did.
func take_hit(lit: bool) -> bool:
	if state == State.DISSOLVE:
		return false
	if not lit:
		if state == State.DORMANT or state == State.SEARCH:
			go(State.CHASE)
		return false
	var before := _tuning.health - health
	health -= _tuning.counter_wounds if is_off_balance() else 1
	opening = 0.0
	if health <= 0:
		go(State.DISSOLVE)
	elif state == State.STAGGER:
		time_in_state = 0.0 if _tuning.stagger_every == 1 else time_in_state
	elif (_tuning.health - health) / _tuning.stagger_every > before / _tuning.stagger_every:
		go(State.STAGGER)
	return true
