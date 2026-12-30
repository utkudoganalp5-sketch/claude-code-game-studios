class_name Husk3D
extends Figure3D
## A Husk. SusuzBrain, copied from the game, decides; this moves, strikes and poses.

signal sounded(cue: StringName)
signal gone
signal slipped

## The brain thinks in the 2D game's pixels.
const PIXELS := 62.0
const REACH := 1.65

var tuning := SusuzTuning.new()
var brain := SusuzBrain.new(tuning)
var hero: Hero3D
var start := Vector2.ZERO
## How near its body one can get.
var wide: float = 0.62
var reach: float = REACH
## Never sleeps, keeps to its post.
var restless: bool = false
## A sand figure it runs after, blind to everyone else.
var bait: Echo3D
var pace: float = 1.0
var _heard: bool = false
var _heard_at: float = 0.0
var _hit_done: bool = false
var _hold: float = 0.0
var _jolt: float = 0.0
var _burn: float = 0.0
var _windup: float = 0.0
var _swing: float = 0.0


func tune() -> void:
	tuning.health = 3


func reset() -> void:
	tune()
	brain = SusuzBrain.new(tuning)
	brain.changed.connect(_on_changed)
	position = Vector3(start.x, start.y, 0.0)
	bait = null
	velocity = Vector2.ZERO
	facing = -1.0
	crouch = 1.0
	visible = true
	_heard = false
	_burn = 0.0
	skin.set_shader_parameter("gone", 0.0)


func hear(at: float, reach: float) -> void:
	if absf(at - position.x) < reach:
		_heard = true
		_heard_at = at


func can_be_hit() -> bool:
	return visible and brain.state != SusuzBrain.State.DISSOLVE


func bars_way(feet: float, rolling: bool) -> bool:
	return visible and bait == null and absf(feet - position.y) < 1.7 and brain.bars_way(rolling)


func is_lit() -> bool:
	return course.sun_at(position.x) > 0.5


## A staff blow. Only sunlight lets it wound.
func take_hit(from: float) -> void:
	var hurt := brain.take_hit(is_lit())
	velocity.x = signf(position.x - from) * (3.4 if hurt else 1.0)
	_jolt = 1.0 if hurt else 0.35
	_burn = 1.0 if hurt else _burn
	_hold = 0.075
	_heard_at = from
	sounded.emit(&"burn" if hurt else &"thud")


func play(delta: float) -> void:
	if not visible:
		return
	if _hold > 0.0:
		_hold -= delta
		return
	if bait and _run_after(delta):
		return
	position.z = move_toward(position.z, 0.0, delta)
	var gap := hero.position.x - position.x
	var far := INF if hero.state == Hero3D.State.DEAD or absf(hero.position.y - position.y) > 2.4 else absf(gap) * PIXELS
	if restless and brain.state == SusuzBrain.State.DORMANT:
		_heard_at = start.x
		brain.go(SusuzBrain.State.SEARCH)
	brain.tick(delta, _heard, far)
	_heard = false
	var speed := 0.0
	match brain.state:
		SusuzBrain.State.SEARCH:
			if absf(_heard_at - position.x) > 0.4:
				facing = signf(_heard_at - position.x)
				speed = 1.0
		SusuzBrain.State.CHASE:
			_heard_at = hero.position.x
			facing = signf(gap)
			speed = 2.0 * pace
		SusuzBrain.State.STRIKE:
			_strike(gap)
	if is_lit():
		speed *= 0.55
	var ahead := position.x + facing * 0.45
	if course.floor_at(ahead, position.y) < position.y - 0.1: # never over an edge
		speed = 0.0
		if velocity.x * facing > 0.0:
			velocity.x = 0.0
	velocity.x = move_toward(velocity.x, facing * speed, 15.0 * delta)
	travel(delta)
	_look(delta)


## Runs after the bait. Returns false when there is nothing left to run after.
func _run_after(delta: float) -> bool:
	if not bait.visible or bait.is_leaving():
		bait = null
		restless = false
		_heard_at = position.x
		if brain.state in [SusuzBrain.State.DORMANT, SusuzBrain.State.CHASE]:
			brain.go(SusuzBrain.State.SEARCH)
		return false
	var gap := bait.position.x - position.x
	if brain.state == SusuzBrain.State.DORMANT:
		brain.go(SusuzBrain.State.SEARCH)
	facing = signf(gap)
	velocity.x = move_toward(velocity.x, facing * (2.7 if absf(gap) > 0.9 else 0.0), 15.0 * delta)
	position.z = move_toward(position.z, bait.position.z - 0.2, delta * 1.6)
	travel(delta)
	_look(delta)
	return true


func _strike(gap: float) -> void:
	if _hit_done or absf(hero.position.y - position.y) > 1.3 or gap * facing < -0.25 or absf(gap) > reach:
		return
	if hero.is_rolling_clear():
		_hit_done = true
		brain.opening = tuning.off_balance
		_jolt = 0.8
		velocity.x = facing * 2.4
		slipped.emit()
		return
	_hit_done = hero.take_hit(position.x)


func _on_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	match to:
		SusuzBrain.State.SEARCH:
			if from == SusuzBrain.State.DORMANT:
				sounded.emit(&"wake")
		SusuzBrain.State.WINDUP:
			sounded.emit(&"growl")
		SusuzBrain.State.STRIKE:
			_hit_done = false
			sounded.emit(&"swing")
		SusuzBrain.State.DISSOLVE:
			sounded.emit(&"dissolve")
			gone.emit()


func _look(delta: float) -> void:
	var state := brain.state
	var down := state == SusuzBrain.State.DORMANT
	crouch = move_toward(crouch, 1.0 if down else 0.55 if state in [SusuzBrain.State.STAGGER, SusuzBrain.State.DISSOLVE] else 0.12, delta * (1.2 if down else 2.6))
	_windup = move_toward(_windup, 1.0 if state == SusuzBrain.State.WINDUP else 0.0, delta * (3.4 if state == SusuzBrain.State.WINDUP else 12.0))
	_swing = move_toward(_swing, 1.0 if state == SusuzBrain.State.STRIKE or (state == SusuzBrain.State.RECOVER and brain.time_in_state < 0.35) else 0.0, delta * (9.0 if state == SusuzBrain.State.STRIKE else 3.0))
	_jolt = move_toward(_jolt, 0.0, delta * 2.6)
	lean = -0.42 - 0.5 * crouch + 0.35 * _windup - 0.55 * _swing + 0.6 * _jolt
	var hot := 1.0 if state in [SusuzBrain.State.STAGGER, SusuzBrain.State.DISSOLVE] else 0.35 * float(is_lit()) + 0.3 * (1.0 - brain.health / float(tuning.health))
	_burn = move_toward(_burn, hot, delta * 2.4)
	show_body(delta)
	skin.set_shader_parameter("burn", _burn)
	skin.set_shader_parameter("ember", 0.9 + 0.5 * sin(_clock * 1.6) if down else 1.4)
	if state == SusuzBrain.State.DISSOLVE:
		var share := brain.time_in_state / tuning.dissolve_time
		skin.set_shader_parameter("gone", share)
		_shadow.set_shader_parameter("dark", 0.5 * (1.0 - share) * course.sun_at(position.x))
		visible = share < 1.0


func _torso(tip: float, breath: float, sway: float) -> void:
	_put("chest", tip * 1.25 - 0.03 * breath, -0.18 * sway + 0.5 * _swing - 0.3 * _windup)
	_put("head", tip * 0.35 + 0.06 * sin(_clock * 2.3) * (1.0 - crouch) - 0.35 * crouch, 0.1 * sin(_clock * 1.1))


func _arms(tip: float) -> void:
	for i: int in 2:
		var way := 1.0 if i == 0 else -1.0
		var drift := 0.10 * sin(_clock * 1.5 + i * 1.7) + way * 0.30 * sin(_phase * TAU) * _go
		var arm := 0.42 + drift + 0.25 * crouch
		var fore := 0.72 + drift * 1.4 + 0.2 * crouch
		arm = lerpf(lerpf(arm, 2.7 - 0.2 * i, _windup), 0.95, _swing)
		fore = lerpf(lerpf(fore, 3.3 - 0.2 * i, _windup), 0.75, _swing)
		_put("arm" + FEET[i], arm + tip * 0.1, 0.0, Vector3.ZERO, -0.12 * way)
		_put("fore" + FEET[i], fore, 0.0, Vector3.ZERO, -0.05 * way)
		_put("hand" + FEET[i], fore + 0.35 + 0.5 * _windup)
