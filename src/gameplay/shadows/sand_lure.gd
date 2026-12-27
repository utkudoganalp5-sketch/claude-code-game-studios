class_name SandLure
extends Node2D
## Kerem as he ran, woken from his trace. Read right, he runs to the light and calls the Susuz
## after him. Read wrong, he runs to the hero and brings them along.

signal called(at: Vector2, radius: float)
signal ended

@export var speed: float = 260.0
@export var call_radius: float = 900.0
@export var call_every: float = 0.7
@export var stay_time: float = 13.0

var _goal: float = 0.0
var _left: float = 0.0
var _until_call: float = 0.0

@onready var rig: SilhouetteRig = $Rig


func _ready() -> void:
	visible = false
	set_physics_process(false)


## Starts it from a point towards a goal on the same ground.
func run(from: Vector2, goal_x: float) -> void:
	global_position = from
	_goal = goal_x
	_left = stay_time
	_until_call = 0.0
	visible = true
	rig.reset_scarf()
	reset_physics_interpolation()
	set_physics_process(true)
	SandBurst.make(self, Vector2(0, -35), Vector2(14, 34), 60)


func _physics_process(delta: float) -> void:
	_left -= delta
	var gap := _goal - global_position.x
	var moving := absf(gap) > 6.0
	if moving:
		global_position.x += signf(gap) * minf(speed * delta, absf(gap))
		rig.facing = signf(gap)
		rig.phase += delta * speed / 16.0
	rig.stride = move_toward(rig.stride, 1.0 if moving else 0.0, delta * 6.0)
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -70), global_position + Vector2(0, 90), 1)
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if floor_hit:
		global_position.y = floor_hit["position"].y
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = call_every
		called.emit(global_position, call_radius)
	rig.fade = clampf(_left / 1.2, 0.0, 1.0)
	if _left <= 0.0:
		visible = false
		set_physics_process(false)
		ended.emit()
