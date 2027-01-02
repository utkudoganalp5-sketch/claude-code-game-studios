class_name StormFront3D
extends Node3D
## The wall of the storm. It comes from the left at a runner's pace and takes whoever it reaches.
## Far behind it hurries, close behind it holds back a little, so the chase stays tight.

signal caught

const SPEED := 3.2
const HURRY := 0.4
const GAP := 3.8
const FASTEST := 5.6

var running: bool = false
var _hero: Hero3D
## It gives whoever stands up again a moment, and comes as soon as they run.
var _mercy: float = 0.0
var _looks: Array[ShaderMaterial] = []


func _init(camp: Camp3D) -> void:
	_hero = camp.hero
	for i: int in 3:
		var part := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(34, 19)
		part.mesh = sheet
		var look := ShaderMaterial.new()
		look.shader = load("res://src/front.gdshader")
		look.set_shader_parameter("grain", Camp3D.grain)
		look.set_shader_parameter("layer", float(i))
		look.render_priority = i
		part.material_override = look
		part.position = Vector3(-14.5 - [-1.4, 0.0, 1.2][i], 7.6, [-5.0, -1.2, 1.5][i])
		_looks.append(look)
		add_child(part)
	visible = false


## Starts the wall this far behind the hero.
func start(behind: float, runs: bool = true) -> void:
	position.x = _hero.position.x - behind
	running = runs
	_mercy = 2.5
	visible = true
	thin(1.0)


func thin(k: float) -> void:
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("here", k)
	visible = k > 0.0


static func pace(gap: float) -> float:
	return clampf(SPEED + (gap - GAP) * HURRY, SPEED * 0.88, FASTEST)


func tick(delta: float) -> void:
	if not running:
		return
	_mercy = 0.0 if absf(_hero.velocity.x) > 2.0 else _mercy - delta
	if _mercy > 0.0:
		return
	var gap := _hero.position.x - position.x
	position.x += pace(gap) * delta
	if gap < 0.3 and _hero.state != Hero3D.State.DEAD:
		caught.emit()
