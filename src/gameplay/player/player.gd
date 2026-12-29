class_name Player
extends CharacterBody2D
## The hero: runs, jumps, rolls and strikes with a staff. Two blows kill.
## Every number comes from its PlayerTuning. Design: design/gdd/game-concept.md, Combat.

## A foe's blow went through the roll.
signal slipped
## A foe stood in the way.
signal barred
signal noise_made(at: Vector2, radius: float)
signal health_changed(now: int, full: int)
signal died
signal struck(target: Susuz, hurt: bool)
signal sounded(cue: StringName)
## Feet raised dust: at a landing, a roll or a running step.
signal dusted(at: Vector2, amount: int)

enum State { FREE, ROLL, ATTACK, HURT, SCRIPTED, DEAD }

## The only moves allowed between states.
const TRANSITIONS: Dictionary = {
	State.FREE: [State.ROLL, State.ATTACK, State.HURT, State.SCRIPTED, State.DEAD],
	State.ROLL: [State.FREE, State.HURT, State.SCRIPTED, State.DEAD],
	State.ATTACK: [State.FREE, State.ROLL, State.HURT, State.SCRIPTED, State.DEAD],
	State.HURT: [State.FREE, State.SCRIPTED, State.DEAD],
	State.SCRIPTED: [State.FREE],
	State.DEAD: [State.FREE],
}

@export var tuning: PlayerTuning

var state: State = State.FREE
var facing: float = 1.0
var health: int = 2
## Set by the chapter where the hero keeps dying.
var spare_health: int = 0
## In a cutscene: -1..1, the way it walks.
var script_direction: float = 0.0
## 1 moves freely; less while something holds the shadow. Set by a Collector each step.
var drag: float = 1.0
## What the wind adds to its way, in pixels a second. Set by a GreatWind each step.
var wind: float = 0.0

var _time_in_state: float = 0.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _cooldown: float = 0.0
var _safe: float = 0.0
var _unhurt: float = 0.0
var _hit_done: bool = false
var _step_phase: float = 0.0
var _pushing: bool = false
var _last_speed: float = 0.0
var _was_on_floor: bool = true
var _fell: float = 0.0
var _hold: float = 0.0
var _wants_roll: float = 0.0
var _stone: PushStone
var _roll_dust: float = 0.0

var _low: bool = false
var _tall: float = 84.0
var _bumped: float = 0.0
var _headroom := RectangleShape2D.new()

@onready var rig: SilhouetteRig = $Rig
@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	_shape.shape = _shape.shape.duplicate()
	_tall = (_shape.shape as CapsuleShape2D).height
	_headroom.size = Vector2(22.0, _tall - tuning.roll_height - 6.0)
	add_to_group(&"player")
	health = tuning.health


## Moves to a state if the table allows it. Returns whether it did.
func go(to: State) -> bool:
	if to not in TRANSITIONS[state]:
		return false
	state = to
	_time_in_state = 0.0
	return true


## Puts the hero somewhere, whole again.
func revive(at: Vector2) -> void:
	wind = 0.0
	_hold = 0.0
	_wants_roll = 0.0
	_stone = null
	rig.jolt = 0.0
	if state != State.FREE:
		go(State.FREE)
	global_position = at
	velocity = Vector2.ZERO
	_bumped = 0.0
	_stand(true)
	health = full_health()
	_safe = tuning.safe_after_hit
	rig.fade = 1.0
	rig.pose = SilhouetteRig.Pose.STAND
	rig.reset_scarf()
	reset_physics_interpolation()
	health_changed.emit(health, full_health())


## What the hero can take, with what mercy adds.
func full_health() -> int:
	return tuning.health + spare_health


## True in the part of a roll that passes through a blow.
func is_rolling_clear() -> bool:
	return state == State.ROLL and _time_in_state < tuning.roll_safe_time


## True while a blow would do nothing.
func is_safe() -> bool:
	return _safe > 0.0 or state in [State.DEAD, State.SCRIPTED] or is_rolling_clear()


## A blow from a point in the world. Returns whether it landed.
func take_hit(from: Vector2) -> bool:
	if is_safe():
		return false
	health -= 1
	_unhurt = 0.0
	_safe = tuning.safe_after_hit
	health_changed.emit(health, full_health())
	sounded.emit(&"hurt")
	if health <= 0:
		die()
		return true
	go(State.HURT)
	velocity = Vector2(signf(global_position.x - from.x) * 260.0, -210.0)
	rig.jolt = 1.0
	hold(tuning.hold_hurt)
	return true


## Stops the body for an instant, as a blow that meets something does. What is pressed meanwhile counts.
func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func die() -> void:
	if go(State.DEAD):
		sounded.emit(&"death")
		died.emit()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"roll"):
		_wants_roll = tuning.buffer_time
	if _hold > 0.0:
		_hold -= delta
		if Input.is_action_just_pressed(&"jump"):
			_buffer = tuning.buffer_time
		return
	_wants_roll -= delta
	_time_in_state += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_safe = maxf(0.0, _safe - delta)
	_heal(delta)
	_bumped = maxf(0.0, _bumped - delta)
	if state == State.FREE and _low and is_cramped(): # it can only go on as it came
		go(State.ROLL)
	var axis := 0.0
	if state == State.SCRIPTED:
		axis = script_direction
	elif state == State.FREE:
		axis = Input.get_axis(&"move_left", &"move_right")
		_read_actions(delta)
	match state:
		State.ROLL:
			velocity.x = facing * tuning.roll_speed * drag * (1.0 - 0.45 * minf(1.0, _time_in_state / tuning.roll_time))
			_roll_dust -= delta
			if _roll_dust <= 0.0 and is_on_floor():
				_roll_dust = 0.07
				dusted.emit(global_position - Vector2(facing * 14.0, 0), 4)
			if _time_in_state >= tuning.roll_time and not is_cramped():
				go(State.FREE)
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * 0.6 * delta)
			_strike()
			if _wants_roll > 0.0 and _time_in_state > tuning.attack_hit_to:
				_roll()
			elif _time_in_state >= tuning.attack_time:
				go(State.FREE)
		State.HURT:
			if _time_in_state >= tuning.hurt_time:
				go(State.FREE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, tuning.friction * delta)
		_:
			_walk(axis, delta)
	_fall(delta)
	_fell = velocity.y
	_stand(state != State.ROLL and not (_low and is_cramped()))
	_meet_bodies()
	velocity.x += wind
	move_and_slide()
	velocity.x -= wind if not is_on_wall() else 0.0
	_shove(axis)
	_land()
	_pose(delta)


## True where only a rolling body fits.
func is_cramped() -> bool:
	var look := PhysicsShapeQueryParameters2D.new()
	look.shape = _headroom
	look.transform = Transform2D(0.0, global_position + Vector2(0, -_tall + _headroom.size.y * 0.5 + 2.0))
	look.collision_mask = collision_mask
	look.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(look, 1).is_empty()


func _stand(up: bool) -> void:
	if up != _low:
		return
	_low = not up
	var tall := _tall if up else tuning.roll_height
	(_shape.shape as CapsuleShape2D).height = tall
	_shape.position.y = -tall * 0.5


## A foe that stands in the way stops a run, and throws back a roll that came too early.
func _meet_bodies() -> void:
	if velocity.x == 0.0 or state in [State.SCRIPTED, State.DEAD, State.HURT]:
		return
	for node: Node in get_tree().get_nodes_in_group(&"susuz"):
		var foe := node as Susuz
		var gap := foe.global_position.x - global_position.x
		if gap * velocity.x <= 0.0 or absf(gap) > tuning.body_gap or not foe.bars_way(global_position, state == State.ROLL):
			continue
		var way := signf(gap)
		velocity.x = 0.0
		if state == State.ROLL and not is_cramped() and go(State.HURT):
			velocity = Vector2(-way * tuning.bump_speed, -90.0)
			rig.jolt = 0.9
			_bumped = 0.0
		if _bumped <= 0.0:
			_bumped = 0.8
			foe.rig.jolt = maxf(foe.rig.jolt, 0.4)
			sounded.emit(&"thud")
			dusted.emit(global_position + Vector2(way * 16.0, 0), 5)
			barred.emit()
		return


func _heal(delta: float) -> void:
	_unhurt += delta
	if health < full_health() and state != State.DEAD and _unhurt >= tuning.heal_after:
		health += 1
		_unhurt = 0.0
		health_changed.emit(health, full_health())


func _read_actions(delta: float) -> void:
	_buffer = tuning.buffer_time if Input.is_action_just_pressed(&"jump") else maxf(0.0, _buffer - delta)
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		velocity.y = -tuning.jump_velocity
		sounded.emit(&"jump")
	if Input.is_action_just_released(&"jump") and velocity.y < 0.0:
		velocity.y *= tuning.jump_cut
	if _wants_roll > 0.0:
		_roll()
	if state == State.FREE and Input.is_action_just_pressed(&"attack") and go(State.ATTACK):
		_hit_done = false
		velocity.x = facing * tuning.attack_step
		sounded.emit(&"swing")
		noise_made.emit(global_position, tuning.noise_attack)


func _roll() -> void:
	if _cooldown > 0.0 or not is_on_floor():
		return
	var axis := Input.get_axis(&"move_left", &"move_right")
	if go(State.ROLL):
		if absf(axis) > 0.1:
			facing = signf(axis)
		_cooldown = tuning.roll_time + tuning.roll_cooldown
		_wants_roll = 0.0
		sounded.emit(&"roll")
		dusted.emit(global_position, 9)


func _walk(axis: float, delta: float) -> void:
	var amount := absf(axis)
	if state == State.FREE and Input.is_action_pressed(&"sneak"):
		amount = minf(amount, 0.4)
	# A stick pushed half way sneaks; past that it runs.
	var top := 0.0
	if amount > 0.08:
		facing = signf(axis)
		top = tuning.sneak_speed if amount < 0.62 else tuning.run_speed
	top *= drag
	if _stone: # no faster than the stone gives way
		top = minf(top, absf(_stone.velocity.x) + 26.0)
	var grip := 1.0 if is_on_floor() else tuning.air_control
	var rate := tuning.acceleration if top > 0.0 else tuning.friction
	velocity.x = move_toward(velocity.x, signf(axis) * top, rate * grip * delta)


func _fall(delta: float) -> void:
	if is_on_floor():
		_coyote = tuning.coyote_time
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y += tuning.gravity * (tuning.fall_gravity_scale if velocity.y > 0.0 else 1.0) * delta


func _shove(axis: float) -> void:
	var before := _stone
	_stone = null
	if absf(axis) > 0.1 and is_on_floor() and state in [State.FREE, State.SCRIPTED]:
		for node: Node in get_tree().get_nodes_in_group(&"pushable"):
			if (node as PushStone).is_leaned_on(global_position, signf(axis)):
				_stone = node as PushStone
	_pushing = _stone != null
	if _stone == null:
		return
	if before == null and absf(_last_speed) > tuning.sneak_speed * 1.3: # run into, not walked up to
		rig.jolt = 0.6
		sounded.emit(&"thud")
		dusted.emit(global_position + Vector2(facing * 14.0, 0), 5)
	_stone.shove(signf(axis))


func _land() -> void:
	if is_on_floor() and not _was_on_floor:
		sounded.emit(&"land")
		rig.crouch = 0.75
		dusted.emit(global_position, int(clampf(_fell / 42.0, 5.0, 26.0)) if LookSteps.has(10) else 12)
		noise_made.emit(global_position, tuning.noise_land)
	_was_on_floor = is_on_floor()


func _strike() -> void:
	if _hit_done or _time_in_state < tuning.attack_hit_from or _time_in_state > tuning.attack_hit_to:
		return
	for node: Node in get_tree().get_nodes_in_group(&"susuz"):
		var foe := node as Susuz
		var gap := foe.global_position - global_position
		if foe.can_be_hit() and absf(gap.y) < 90.0 and gap.x * facing > -22.0 and absf(gap.x) < tuning.attack_reach:
			_hit_done = true
			var hurt := foe.take_hit(global_position)
			_meet(foe.global_position, hurt)
			struck.emit(foe, hurt)
	if _hit_done:
		return
	for node: Node in get_tree().get_nodes_in_group(&"struck_by_staff"):
		var gap := (node as Node2D).global_position - global_position
		if absf(gap.y) < 90.0 and gap.x * facing > -34.0 and absf(gap.x) < tuning.attack_reach:
			_hit_done = true
			if LookSteps.has(10):
				DustPuff.sparks(get_parent(), global_position + Vector2(facing * minf(absf(gap.x), 60.0), -74.0), facing)
			node.call(&"strike", global_position)
			hold(tuning.hold_hard)
			rig.jolt = 0.8
			return


## The blow meets a body: both stop for an instant, and what it is made of flies off.
func _meet(at: Vector2, hurt: bool) -> void:
	hold(tuning.hold_hit if hurt else tuning.hold_hard)
	rig.jolt = 0.25 if hurt else 0.9
	var from := Vector2(lerpf(global_position.x, at.x, 0.7), global_position.y - 66.0)
	DustPuff.spray(get_parent(), from, facing, 26 if hurt else 12, Color(0.2, 0.11, 0.12)) # dark flakes show by day, sparks by night
	DustPuff.sparks(get_parent(), from, facing)


## How far down the ground is, for the shadow.
func _gap_below() -> float:
	var look := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 260), collision_mask, [get_rid()])
	var found := get_world_2d().direct_space_state.intersect_ray(look)
	return found["position"].y - global_position.y if found else 1000.0


func _pose(delta: float) -> void:
	var speed := absf(velocity.x)
	var running := speed > tuning.sneak_speed * 1.3
	rig.facing = facing
	rig.stride = 0.0 if state == State.ROLL else move_toward(rig.stride, clampf(speed / (tuning.run_speed if running else tuning.sneak_speed * 1.9), 0.0, 1.0), delta * 7.0)
	if is_on_floor():
		rig.advance(delta * speed)
	rig.crouch = move_toward(rig.crouch, 0.0, delta * 3.5)
	rig.airborne = move_toward(rig.airborne, 0.0 if is_on_floor() else 1.0, delta * 9.0)
	rig.over_ground = _gap_below() if not is_on_floor() else 0.0
	rig.rise = clampf(-velocity.y / tuning.jump_velocity, -1.0, 1.0)
	rig.swing = _time_in_state / tuning.attack_time if state == State.ATTACK else -1.0
	var rolled := _time_in_state / tuning.roll_time if state == State.ROLL else 0.0
	if state == State.ROLL and rolled >= 1.0: # still under something: over and over
		rolled = 0.25 + 0.5 * fmod(rolled, 1.0)
	rig.tuck = smoothstep(0.0, 0.2, rolled) * (1.0 - smoothstep(0.78, 1.0, rolled))
	rig.spin = TAU * smoothstep(0.06, 0.92, rolled) if rolled > 0.0 else 0.0 # over the shoulder, slower as it comes up
	if state == State.ROLL:
		rig.crouch = 0.75
	rig.push = move_toward(rig.push, float(_pushing), delta * 7.0)
	rig.lean = -0.35 if state == State.HURT else 0.0 if _pushing else clampf((velocity.x - _last_speed) * facing / 300.0, -0.07, 0.08)
	_last_speed = lerpf(_last_speed, velocity.x, 1.0 - exp(-delta * 9.0))
	if state == State.DEAD:
		rig.fade = maxf(0.0, 1.0 - _time_in_state * 1.4)
	else:
		rig.modulate = Color(1.55, 1.4, 1.3) if _safe > 0.0 and fmod(_safe, 0.2) > 0.1 else Color.WHITE # a flash, never see-through
	if is_on_floor() and state in [State.FREE, State.SCRIPTED] and speed > 30.0:
		var before := _step_phase
		_step_phase = rig.phase
		if floorf(before / PI) != floorf(_step_phase / PI):
			sounded.emit(&"step" if running else &"soft_step")
			if running:
				noise_made.emit(global_position, tuning.noise_run)
				dusted.emit(global_position - Vector2(facing * 12.0, 0), 5 if LookSteps.has(10) else 3)
