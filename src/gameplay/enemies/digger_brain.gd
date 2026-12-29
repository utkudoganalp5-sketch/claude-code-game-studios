class_name DiggerBrain
extends SusuzBrain
## What a Digger decides. It is blind: it goes where it last heard something, bursts out there, and
## then stands open for a while before it sinks again. It can only be struck while it is out.
## SEARCH and CHASE are under the sand, STRIKE, RECOVER and STAGGER above it.


func is_out() -> bool:
	return state in [State.STRIKE, State.RECOVER, State.STAGGER]


## distance: to where the last noise came from.
func tick(delta: float, heard: bool, distance: float) -> void:
	time_in_state += delta
	match state:
		State.DORMANT:
			if heard:
				go(State.SEARCH)
		State.SEARCH, State.CHASE:
			if distance <= _tuning.strike_range:
				if state == State.SEARCH:
					go(State.CHASE)
				go(State.WINDUP)
			elif state == State.CHASE:
				go(State.SEARCH)
			elif heard:
				time_in_state = 0.0
			elif time_in_state >= _tuning.search_time:
				go(State.DORMANT)
		State.WINDUP:
			if time_in_state >= _tuning.windup_time:
				go(State.STRIKE)
		State.STRIKE:
			if time_in_state >= _tuning.strike_time:
				go(State.RECOVER)
		State.RECOVER:
			if time_in_state >= _tuning.recover_time + opening:
				opening = 0.0
				go(State.SEARCH)
		State.STAGGER:
			if time_in_state >= _tuning.stagger_time:
				go(State.CHASE)


## A blow only reaches it while it is out.
func take_hit(lit: bool) -> bool:
	return is_out() and super(lit)
