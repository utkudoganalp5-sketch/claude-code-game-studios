class_name FollowCamera
extends Camera2D
## Follows the hero with a little look-ahead, or goes where a cutscene sends it.

@export var base_zoom: float = 1.12
@export var look_ahead: float = 110.0
@export var height: float = 105.0
@export var ease_rate: float = 3.2

var target: Player
var following: bool = true
var _ahead: float = 0.0
var _shake: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _kick_speed: Vector2 = Vector2.ZERO
var _tween: Tween


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	zoom = Vector2.ONE * base_zoom


## Jumps to the hero at once, after a revive.
func snap() -> void:
	if target:
		global_position = _wanted()
		reset_physics_interpolation()


## Knocks the picture one way; it swings back.
func kick(way: Vector2) -> void:
	_kick_speed += way * 60.0


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Moves to a framing; 0 seconds is a cut.
func frame(at: Vector2, zoom_to: float, seconds: float) -> void:
	following = false
	_stop()
	if seconds <= 0.0:
		global_position = at
		zoom = Vector2.ONE * zoom_to
		reset_physics_interpolation()
		return
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "global_position", at, seconds)
	_tween.tween_property(self, "zoom", Vector2.ONE * zoom_to, seconds)


func follow(seconds: float) -> void:
	_stop()
	following = true
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "zoom", Vector2.ONE * base_zoom, maxf(0.01, seconds)).set_trans(Tween.TRANS_SINE)


func _stop() -> void:
	if _tween:
		_tween.kill()


func _wanted() -> Vector2:
	return target.global_position + Vector2(_ahead, -height)


func _physics_process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 30.0)
	_kick_speed += (-420.0 * _kick - 26.0 * _kick_speed) * delta
	_kick += _kick_speed * delta
	offset = Vector2(sin(_shake * 9.0), cos(_shake * 7.0)) * _shake + _kick
	if not following or target == null:
		return
	var push := target.facing * look_ahead if absf(target.velocity.x) > 20.0 else _ahead
	_ahead = lerpf(_ahead, push, 1.0 - exp(-1.8 * delta))
	global_position = global_position.lerp(_wanted(), 1.0 - exp(-ease_rate * delta))
