class_name SandHolder
extends Node2D
## Kerem as he stood waiting, woken from his trace. He goes to his place and stays there, and
## has weight only while light is on him.

@export var speed: float = 110.0

## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
var _goal: float = 0.0
var _solid: bool = false

@onready var rig: SilhouetteRig = $Rig


func _ready() -> void:
	sleep()


func sleep() -> void:
	visible = false
	_solid = false
	set_physics_process(false)


func walk(from: Vector2, goal_x: float) -> void:
	global_position = from
	_goal = goal_x
	visible = true
	rig.fade = 1.0
	rig.reset_scarf()
	reset_physics_interpolation()
	set_physics_process(true)
	var grains := SandBurst.make(self, Vector2(0, -35), Vector2(14, 34), 60)
	grains.finished.connect(grains.queue_free)


## Whether he is there enough to press a stone down.
func is_solid() -> bool:
	return visible and _solid


func _physics_process(delta: float) -> void:
	var gap := _goal - global_position.x
	var moving := absf(gap) > 3.0
	if moving:
		global_position.x += signf(gap) * minf(speed * delta, absf(gap))
		rig.facing = signf(gap)
		rig.phase += delta * speed / 12.0
	rig.stride = move_toward(rig.stride, 0.6 if moving else 0.0, delta * 5.0)
	_solid = is_lit.call(global_position + Vector2(0, -20))
	rig.fade = move_toward(rig.fade, 1.0 if _solid else 0.3, delta * 3.0)
