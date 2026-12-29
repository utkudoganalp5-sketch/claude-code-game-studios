class_name Digger
extends Susuz
## A Susuz that dug for water until the sand closed over it. Blind, it follows steps from below: a
## ridge that runs through the sand, trembles, and bursts. Whoever walks softly is not there.
## It aims where a runner will be, so a change of pace is what saves him. DiggerBrain decides.
## Design: design/gdd/game-concept.md, Combat.

## How far the figure sinks below the sand, and how much of it stays there when it is out.
const SUNK := 128.0
const WAIST := 34.0
## Longest time between two steps of a run, in seconds.
const STEP := 0.45
## Behind the ground, so that the sand hides what is still in it.
const UNDER := -1

## The ridge: how high it stands, how wide, and how long its tail of broken sand is.
@export var ridge_height: float = 24.0
@export var ridge_width: float = 74.0
@export var tail_length: float = 170.0
@export var sand := Color(0.62, 0.44, 0.34)

var _clock: float = 0.0
var _ridge: float = 0.0
var _puff: float = 0.0
var _seen_at: float = NAN
var _seen_time: float = 0.0
## How fast whoever it hears moves, from one step to the next.
var _pace: float = 0.0
var _tail: float = 0.0


func _ready() -> void:
	super()
	rig.pose = SilhouetteRig.Pose.STAND
	rig.crouch = 0.0
	rig.casts = false
	rig.z_index = UNDER
	rig.position.y = SUNK
	rig.visible = false
	_heard_at = global_position.x


func _make_brain() -> SusuzBrain:
	return DiggerBrain.new(tuning)


func can_be_hit() -> bool:
	return (brain as DiggerBrain).is_out()


## It is under the sand, not in the way.
func bars_way(_feet: Vector2, _rolling: bool) -> bool:
	return false


func hear(at: Vector2, radius: float) -> void:
	if absf(at.y - global_position.y) > 60.0: # steps on a roof or a ledge don't reach the sand
		return
	super(at, radius)
	if not _heard or brain.state == SusuzBrain.State.WINDUP:
		return
	if not is_nan(_seen_at) and _clock - _seen_time > 0.05:
		_pace = (at.x - _seen_at) / (_clock - _seen_time) if _clock - _seen_time < 0.8 else 0.0
	if is_nan(_seen_at) or _clock - _seen_time > 0.05:
		_seen_at = at.x
		_seen_time = _clock
	_heard_at = at.x
	_aim()


## Where a runner will be when it comes up. A step that never comes leaves it with the last one.
func _aim() -> void:
	if not is_nan(_seen_at) and _clock - _seen_time < STEP:
		_heard_at = _seen_at + clampf(_pace, -260.0, 260.0) * (_clock - _seen_time + tuning.windup_time)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _hold > 0.0:
		_hold -= delta
		return
	if brain.state == SusuzBrain.State.SEARCH:
		_aim()
	brain.tick(delta, _heard, absf(_heard_at - global_position.x))
	_heard = false
	var speed := 0.0
	if brain.state == SusuzBrain.State.SEARCH:
		facing = signf(_heard_at - global_position.x)
		speed = tuning.search_speed
	elif brain.state == SusuzBrain.State.STRIKE:
		_strike(_nearest_target())
	if is_on_floor() and speed > 0.0 and not _floor_ahead():
		speed = 0.0
	velocity.x = move_toward(velocity.x, facing * speed, 1400.0 * delta)
	velocity.y += tuning.gravity * delta
	move_and_slide()
	_pose(delta, is_lit.call(global_position + Vector2(0, -50)))
	_stir(delta)


## The blow comes from below, to both sides.
func _strike(target: Node2D) -> void:
	if target:
		facing = signf(target.global_position.x - global_position.x) if target.global_position.x != global_position.x else facing
	super(target)


func _on_brain_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	super(from, to)
	match to:
		SusuzBrain.State.STRIKE:
			sounded.emit(&"crumble", global_position)
			var grains := SandBurst.make(self, Vector2(0, -20), Vector2(34, 20), 70)
			grains.finished.connect(grains.queue_free)
		SusuzBrain.State.WINDUP:
			velocity.x = 0.0
		SusuzBrain.State.SEARCH, SusuzBrain.State.CHASE:
			if from in [SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER]:
				_heard_at = global_position.x + facing * 400.0 # it digs away first
				_pace = 0.0
				_seen_at = NAN
				sounded.emit(&"crumble", global_position)


func _pose(delta: float, lit: bool) -> void:
	super(delta, lit)
	var out := can_be_hit() or brain.state == SusuzBrain.State.DISSOLVE
	rig.crouch = 0.35 if brain.state == SusuzBrain.State.STAGGER else 0.0
	rig.stride = 0.0
	rig.position.y = move_toward(rig.position.y, WAIST if out else SUNK, delta * (900.0 if out else 230.0))
	rig.visible = rig.position.y < SUNK - 1.0 and rig.fade > 0.0


func _stir(delta: float) -> void:
	var moving := clampf(absf(velocity.x) / tuning.search_speed, 0.0, 1.0)
	var high := 0.0
	match brain.state:
		SusuzBrain.State.DORMANT:
			high = 0.22
		SusuzBrain.State.SEARCH, SusuzBrain.State.CHASE:
			high = 0.8
		SusuzBrain.State.WINDUP:
			high = 1.0 + 0.5 * brain.time_in_state / tuning.windup_time
		SusuzBrain.State.STRIKE, SusuzBrain.State.RECOVER, SusuzBrain.State.STAGGER:
			high = 0.55
	_ridge = move_toward(_ridge, high, delta * 4.0)
	_tail = move_toward(_tail, moving, delta * 2.5)
	_puff -= delta * (moving + (1.6 if brain.state == SusuzBrain.State.WINDUP else 0.0))
	if _puff <= 0.0:
		_puff = 0.13
		if _ridge > 0.6:
			DustPuff.make(self, global_position, 3, Color(sand.lightened(0.25), 0.5), 16.0)
	queue_redraw()


func _draw() -> void:
	if _ridge <= 0.02:
		return
	var shake := brain.state == SusuzBrain.State.WINDUP
	var top := PackedVector2Array()
	for i: int in 17: # a heap over it, rough where the crust breaks
		var t := i / 8.0 - 1.0
		var rough := sin(i * 2.7 + floorf(_clock * (30.0 if shake else 9.0)) * 1.3) * 2.6 * _ridge
		top.append(Vector2(t * ridge_width * 0.5, 2.0 - pow(cos(t * PI * 0.5), 1.5) * ridge_height * _ridge + rough * (1.0 - absf(t))))
	draw_colored_polygon(top + PackedVector2Array([Vector2(ridge_width * 0.5, 6), Vector2(-ridge_width * 0.5, 6)]), sand)
	draw_polyline(top, SilhouetteRig.rim, 2.0, true)
	if _tail > 0.05: # the way it came, sinking back
		for i: int in 7:
			var back := -signf(velocity.x) * (ridge_width * 0.45 + i * tail_length / 7.0)
			var lump := ridge_height * 0.42 * _tail * (1.0 - i / 7.0) * (0.75 + 0.25 * sin(i * 4.1))
			draw_colored_polygon(PackedVector2Array([Vector2(back - 13, 4), Vector2(back - 4, 1.0 - lump), Vector2(back + 6, 1.0 - lump * 0.7), Vector2(back + 14, 4)]), sand.darkened(0.06 * i))
