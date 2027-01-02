class_name Hero3D
extends Figure3D
## The hero: runs, jumps, rolls and strikes with a staff. The rules are the 2D game's, in metres.

signal sounded(cue: StringName)
signal noise_made(at: float, reach: float)
signal health_changed(share: float)
signal died
signal dusted(at: Vector3, hard: float)

enum State { FREE, ROLL, ATTACK, HURT, DEAD }

@export var health_full: int = 3
@export var acceleration: float = 24.0
@export var friction: float = 30.0
@export var jump_speed: float = 6.5
@export var coyote_time: float = 0.12
@export var buffer_time: float = 0.16
@export var roll_speed: float = 6.6
@export var roll_time: float = 0.46
@export var roll_safe: float = 0.34
@export var roll_wait: float = 0.22
@export var attack_time: float = 0.46
@export var attack_from: float = 0.13
@export var attack_to: float = 0.28
@export var attack_reach: float = 1.65
@export var hurt_time: float = 0.42
@export var safe_time: float = 1.3
@export var heal_after: float = 5.0
@export var hold_hit: float = 0.07

var state := State.FREE
var health: int = 3
## Off while a scene or a track has the player.
var awake: bool = true
var foes: Array[Husk3D] = []
## Things a staff can turn: they have struck(from).
var things: Array[Struck3D] = []
## The share of its speed left while something pulls at its shadow.
var drag: float = 1.0
## Bends down to a track.
var kneel: bool = false
## A scene walks it to this x.
var _stroll: float = INF
## The stone it leans on, this step; its speed is the hero's then.
var stone: PushStone3D

var _time: float = 0.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _wants_roll: float = 0.0
var _wants_hit: float = 0.0
var _cooldown: float = 0.0
var _safe: float = 0.0
var _unhurt: float = 0.0
var _hold: float = 0.0
var _hit_done: bool = false
var _dust: float = 0.0
var _staff: Node3D
var _scarf := Scarf.new()


func dress(grain: Texture2D) -> void:
	super(grain)
	look = 0.5
	health = health_full
	_staff = find_child("Staff*", true, false)
	_staff.top_level = true
	add_child(_scarf)
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scarf.material_override = cloth
	stepped.connect(func(_at: Vector3, _left: bool, hard: float) -> void:
		if hard > 0.5:
			noise_made.emit(position.x, 5.5))


func stroll(x: float) -> void:
	_stroll = x


## Falls out of the world.
func lose() -> void:
	if state == State.DEAD:
		return
	health = 0
	health_changed.emit(0.0)
	_go_to(State.DEAD)
	sounded.emit(&"death")
	died.emit()


func landed(speed: float) -> void:
	if speed > 2.0:
		sounded.emit(&"land")
		noise_made.emit(position.x, 4.2)
		dusted.emit(position, 1.0)


func revive(at: Vector2) -> void:
	position = Vector3(at.x, at.y, 0.0)
	velocity = Vector2.ZERO
	health = health_full
	_go_to(State.FREE)
	_safe = safe_time
	tuck = 0.0
	facing = 1.0
	kneel = false
	_stroll = INF
	drag = 1.0
	stone = null
	health_changed.emit(1.0)


func is_rolling_clear() -> bool:
	return state == State.ROLL and _time < roll_safe


## A blow from a place. Returns whether it landed.
func take_hit(from: float) -> bool:
	if _safe > 0.0 or state == State.DEAD or is_rolling_clear() or not awake:
		return false
	health -= 1
	_unhurt = 0.0
	_safe = safe_time
	_hold = hold_hit
	health_changed.emit(health / float(health_full))
	sounded.emit(&"hurt")
	velocity = Vector2(signf(position.x - from) * 3.4, 2.6)
	grounded = false
	if health <= 0:
		_go_to(State.DEAD)
		sounded.emit(&"death")
		died.emit()
	else:
		_go_to(State.HURT)
	return true


func _go_to(to: State) -> void:
	state = to
	_time = 0.0


## One step of play.
func play(delta: float) -> void:
	_wants_roll = buffer_time if awake and Input.is_action_just_pressed(&"roll") else _wants_roll - delta
	_wants_hit = buffer_time if awake and Input.is_action_just_pressed(&"attack") else _wants_hit - delta
	_buffer = buffer_time if awake and Input.is_action_just_pressed(&"jump") else _buffer - delta
	if _hold > 0.0:
		_hold -= delta
		return
	_time += delta
	_cooldown -= delta
	_safe -= delta
	_unhurt += delta
	if health < health_full and state != State.DEAD and _unhurt > heal_after:
		health += 1
		_unhurt = 0.0
		health_changed.emit(health / float(health_full))
	_coyote = coyote_time if grounded else _coyote - delta
	match state:
		State.FREE:
			_free(delta)
		State.ROLL:
			velocity.x = facing * roll_speed * drag * (1.0 - 0.45 * minf(1.0, _time / roll_time))
			_dust -= delta
			if _dust < 0.0 and grounded:
				_dust = 0.07
				dusted.emit(position, 0.7)
			if _time >= roll_time and not course.is_blocked(position.x, position.y, 1.5, HALF * 0.7):
				_go_to(State.FREE)
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, friction * 0.5 * delta)
			_strike()
			if _wants_roll > 0.0 and _time > attack_to:
				_roll()
			elif _time >= attack_time:
				_go_to(State.FREE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
			if _time >= hurt_time:
				_go_to(State.FREE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	tall = 0.72 if state == State.ROLL else 1.5
	_meet_foe()
	travel(delta)
	tuck = 1.0 if state == State.ROLL else 0.0
	spin = TAU * smoothstep(0.0, 1.0, minf(1.0, _time / roll_time)) if state == State.ROLL else 0.0
	lean = move_toward(lean, 0.45 if state == State.HURT else -0.9 if state == State.DEAD else -0.30 if stone else 0.0, delta * 6.0)
	crouch = move_toward(crouch, 1.0 if state == State.DEAD else 0.85 if kneel else 0.0, delta * (3.0 if state == State.DEAD else 2.2 if kneel else 5.0))
	show_body(delta)
	skin.set_shader_parameter("burn", 0.0)
	_hang_scarf(delta)


func _free(delta: float) -> void:
	var axis := Input.get_axis(&"move_left", &"move_right") if awake else 0.0
	if _stroll != INF:
		axis = 0.5 * signf(_stroll - position.x) if absf(_stroll - position.x) > 0.1 else 0.0
		if axis == 0.0:
			facing = 1.0
	if Input.is_action_pressed(&"sneak"):
		axis = clampf(axis, -0.5, 0.5)
	var top := 0.0
	if absf(axis) > 0.08:
		facing = signf(axis)
		top = walk_speed if absf(axis) < 0.62 else run_speed
	velocity.x = move_toward(velocity.x, signf(axis) * top * drag, (acceleration if top > 0.0 else friction) * (1.0 if grounded else 0.6) * delta)
	if stone:
		velocity.x = stone.speed
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		velocity.y = jump_speed
		grounded = false
		sounded.emit(&"jump")
	if awake and Input.is_action_just_released(&"jump") and velocity.y > 0.0:
		velocity.y *= 0.55
	if _wants_roll > 0.0:
		_roll()
	if state == State.FREE and _wants_hit > 0.0:
		_wants_hit = 0.0
		_hit_done = false
		_go_to(State.ATTACK)
		velocity.x = facing * 1.9
		sounded.emit(&"swing")
		noise_made.emit(position.x, 4.8)


func _roll() -> void:
	if _cooldown > 0.0 or not grounded:
		return
	var axis := Input.get_axis(&"move_left", &"move_right")
	if absf(axis) > 0.1:
		facing = signf(axis)
	_go_to(State.ROLL)
	_cooldown = roll_time + roll_wait
	_wants_roll = 0.0
	sounded.emit(&"roll")


func _strike() -> void:
	if _hit_done or _time < attack_from or _time > attack_to:
		return
	for foe: Husk3D in foes:
		var gap := foe.position.x - position.x
		if foe.can_be_hit() and gap * facing > -0.2 and absf(gap) < attack_reach + foe.wide * 0.4 and absf(foe.position.y - position.y) < 1.3:
			_hit_done = true
			foe.take_hit(position.x)
			_hold = hold_hit
			return
	for thing: Struck3D in things:
		var off := thing.x - position.x
		if off * facing > -0.45 and absf(off) < attack_reach * 0.9 and position.y < 0.6:
			_hit_done = true
			_hold = hold_hit
			thing.struck()
			return


## Nobody walks through a Husk; a roll that comes too early bounces off.
func _meet_foe() -> void:
	for foe: Husk3D in foes:
		var gap := foe.position.x - position.x
		if velocity.x == 0.0 or state in [State.HURT, State.DEAD]:
			return
		if gap * velocity.x <= 0.0 or absf(gap) > foe.wide or not foe.bars_way(position.y, state == State.ROLL):
			continue
		if state == State.ROLL:
			_go_to(State.HURT)
			velocity = Vector2(-signf(gap) * 2.8, 1.4)
			sounded.emit(&"thud")
			dusted.emit(position, 1.0)
		else:
			velocity.x = 0.0


## The left arm swings against its leg; the right one carries the staff, and strikes with it.
func _arms(tip: float) -> void:
	var free := sin(_phase * TAU - 0.35) * _go
	_put("armL", 0.06 - free * lerpf(0.42, 0.85, _run) + tip * 0.3 + 0.9 * _air, 0.0, Vector3.ZERO, -0.07 - 0.5 * _air)
	_put("foreL", 0.24 - free * lerpf(0.4, 0.8, _run) + 1.05 * _run + 0.1 * _go + 0.6 * _air, 0.0, Vector3.ZERO, -0.03)
	_put("handL", 0.3 + 1.0 * _run - free * 0.4)
	var held := sin(_phase * TAU + PI * 0.9) * _go
	var arm := 0.18 - held * lerpf(0.16, 0.5, _run) + 0.5 * _air
	var fore := 1.02 - held * lerpf(0.2, 0.5, _run) + 0.15 * _run + 0.4 * _air
	var tilt := lerpf(lerpf(0.05, lerpf(-0.10 + 0.10 * held, -0.95, _run), _go), -0.7, _air)
	if state == State.ATTACK:
		var up := smoothstep(0.0, 0.10, _time) * (1.0 - smoothstep(attack_from - 0.02, attack_from + 0.07, _time))
		var out := smoothstep(attack_from - 0.02, attack_from + 0.07, _time) * (1.0 - smoothstep(attack_to + 0.03, attack_time, _time))
		arm = lerpf(lerpf(arm, 2.5, up), 1.15, out)
		fore = lerpf(lerpf(fore, 3.2, up), 1.35, out)
		tilt = lerpf(lerpf(tilt, 1.0, up), -1.75, out)
	if stone: # both hands on it
		arm = 1.30
		fore = 1.62
		tilt = 0.15
		_put("armL", 1.35, 0.0, Vector3.ZERO, -0.06)
		_put("foreL", 1.60, 0.0, Vector3.ZERO, -0.02)
		_put("handL", 2.3)
	_put("armR", arm, 0.0, Vector3.ZERO, 0.10)
	_put("foreR", fore, 0.0, Vector3.ZERO, 0.04)
	_put("handR", fore + 0.2)
	_hold_staff(tilt)


func _torso(tip: float, breath: float, sway: float) -> void:
	var twist := -lerpf(0.10, 0.2, _run) * sway
	if state == State.ATTACK:
		var out := smoothstep(attack_from - 0.03, attack_from + 0.08, _time)
		twist = lerpf(-0.6, 0.75, out) * (1.0 - smoothstep(attack_to, attack_time, _time))
		tip -= 0.28 * out * (1.0 - smoothstep(attack_to, attack_time, _time))
	_put("chest", tip - 0.012 * breath, twist)
	_put("head", tip * 0.25 - 0.04 + 0.02 * breath, -0.05 * sway - look * cos(_yaw))


func _ball() -> void:
	super()
	_hold_staff(-spin - 1.3)


func _hold_staff(tilt: float) -> void:
	var grip := _bones.global_transform * (_poses["handR"] * (_rest("handR").affine_inverse() * (_rest("handR").origin + Vector3(0.03, -0.05, 0.0))))
	_staff.global_transform = Transform3D(global_basis * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -0.05), grip)


func _hang_scarf(delta: float) -> void:
	_scarf.root = _bones.global_transform * (_poses["chest"] * (_rest("chest").affine_inverse() * Vector3(-0.09, 1.37, 0.0)))
	_scarf.side = global_basis.z
	_scarf.drag = Vector3(-velocity.x * 1.1, -velocity.y * 0.5, 0)
	_scarf.step(delta)
