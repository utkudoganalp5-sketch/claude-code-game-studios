class_name Echo3D
extends Figure3D
## Eli in sand: what his tracks remember. A place tells him where to go and what to do there.

signal arrived
signal crumbled

const SAND := Color(1.0, 0.56, 0.21, 1.0)

var hero: Hero3D
## Waits when the hero falls behind.
var leads: bool = false
## Stands only where the light holds him.
var holds: bool = false
var kneel: bool = false
var dark: float = 1.0 ## his shadow
var _goal: float = 0.0
var _pace: float = 1.2
var _here: float = 0.0
var _leaving: bool = false
var _going: bool = false
var _base: float = INF ## stands on this height instead of the course's
var _scarf: Scarf


func dress(grain: Texture2D) -> void:
	super(grain)
	look = 0.5
	for part: Node in find_children("Staff*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).visible = false
	skin.set_shader_parameter("sand", SAND)
	visible = false


## Rises from the ground.
func appear(x: float, way: float, lane: float = 0.0, down: bool = false) -> void:
	position = Vector3(x, 0.0, lane)
	velocity = Vector2.ZERO
	facing = way
	kneel = down
	crouch = 1.0
	leads = false
	holds = false
	dark = 1.0
	_here = 0.0
	_leaving = false
	_going = false
	visible = true


func walk_to(x: float, speed: float) -> void:
	_goal = x
	_pace = speed
	_going = true
	kneel = false


func halt() -> void:
	_going = false


func vanish() -> void:
	if visible and not _leaving:
		_leaving = true
		crumbled.emit()


## Eli himself, far off, in his red scarf and without a shadow.
func become_eli(ground: float) -> void:
	_base = ground
	position.y = ground
	dark = 0.0
	crouch = 0.0
	_here = 1.0
	skin.set_shader_parameter("sand", Color(1.0, 0.7, 0.3, 0.0))
	skin.set_shader_parameter("dye", Color(0.9, 0.05, 0.04, 1.0))
	walk_to(60.0, 0.28)
	if _scarf == null:
		_scarf = Scarf.new()
		_scarf.dye = Color(1.0, 0.06, 0.04)
		_scarf.wide = 1.7
		var cloth := StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_scarf.material_override = cloth
		add_child(_scarf)


## Himself, close by and with his shadow: how it was before.
func at_home(x: float, lane: float) -> void:
	_base = INF
	dark = 1.0
	halt()
	facing = 1.0
	velocity = Vector2.ZERO
	position = Vector3(x, 0.0, lane)
	visible = true
	_leaving = false


func become_sand() -> void:
	_base = INF
	visible = false
	skin.set_shader_parameter("sand", SAND)
	skin.set_shader_parameter("dye", Color(0, 0, 0, 0))
	if _scarf:
		_scarf.queue_free()
		_scarf = null


func is_leaving() -> bool:
	return _leaving


func is_solid() -> bool:
	return visible and _here > 0.5


func play(delta: float) -> void:
	if not visible:
		return
	var want := 0.0 if _leaving or (holds and not _going and course.sun_at(position.x) < 0.5) else 1.0
	_here = move_toward(_here, want, delta * (0.9 if want < 1.0 else 0.8))
	var goal := 0.0
	var left := _goal - position.x
	if _going and _here > 0.9:
		goal = _pace
		if leads:
			var ahead := absf(position.x - hero.position.x)
			goal = 0.0 if ahead > 4.4 else run_speed * 0.85 if ahead < 1.6 and absf(hero.velocity.x) > 2.0 else _pace
		if absf(left) < 0.08 or left * facing < 0.0:
			_going = false
			goal = 0.0
			velocity.x = 0.0
			arrived.emit()
		elif goal > 0.0:
			facing = signf(left)
	velocity.x = move_toward(velocity.x, facing * goal, 12.0 * delta)
	var low := 0.9 if kneel else 0.0
	crouch = maxf(1.0 - smoothstep(0.2, 0.9, _here), move_toward(crouch, low, delta * 1.6))
	if _base == INF:
		travel(delta)
	else:
		_clock += delta
		position.x += velocity.x * delta
		grounded = true
	show_body(delta)
	if _scarf:
		_scarf.root = global_transform * Vector3(-0.07, 1.10, 0.0)
		_scarf.side = global_basis.z
		_scarf.step(delta)
	_shadow.set_shader_parameter("dark", 0.62 * course.sun_at(position.x) * dark * _here)
	skin.set_shader_parameter("gone", 1.0 - _here)
	visible = _here > 0.0 or not _leaving
