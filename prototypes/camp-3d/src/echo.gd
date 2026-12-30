class_name Echo3D
extends Figure3D
## Eli in sand: what his tracks remember. He walks east, waits to be followed, and crumbles in the shade.

signal crumbled

var hero: Hero3D
var _until: float = 0.0
var _here: float = 0.0
var _leaving: bool = false


func dress(grain: Texture2D) -> void:
	super(grain)
	for part: Node in find_children("Staff*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).visible = false
	skin.set_shader_parameter("sand", Color(1.0, 0.70, 0.34, 1.0))
	visible = false


## Rises from the ground here and walks until there.
func rise(from: float, until: float) -> void:
	position = Vector3(from, 0.0, 0.0)
	facing = 1.0
	crouch = 1.0
	_until = until
	_here = 0.0
	_leaving = false
	visible = true


func play(delta: float) -> void:
	if not visible:
		return
	if position.x >= _until and not _leaving:
		_leaving = true
		crumbled.emit()
	_here = move_toward(_here, 0.0 if _leaving else 1.0, delta * (0.8 if _leaving else 0.6))
	var ahead := position.x - hero.position.x
	var goal := 0.0
	if not _leaving and _here > 0.95 and ahead < 4.2:
		goal = run_speed * 0.85 if ahead < 1.6 and absf(hero.velocity.x) > 2.0 else walk_speed
	velocity.x = move_toward(velocity.x, goal, 8.0 * delta)
	facing = 1.0 if goal > 0.0 or ahead < 2.5 or _leaving else -1.0 # looks back for whoever follows
	crouch = 1.0 - smoothstep(0.35, 1.0, _here) if not _leaving else 0.6 * (1.0 - _here)
	travel(delta)
	show_body(delta)
	skin.set_shader_parameter("gone", 1.0 - _here)
	visible = _here > 0.0 or not _leaving
