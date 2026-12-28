class_name Companion
extends SilhouetteRig
## Eli at the hero's side. He walks where the hero walked, jumps where the hero jumped, and
## stops a few steps behind. Design: design/gdd/game-concept.md, chapter 6.

const KEPT := 900

## How far behind the hero he stops.
@export var gap: float = 74.0

var hero: Player
var following: bool = false

var _trail: Array[Array] = []


## Puts him beside the hero, with nothing left to catch up on.
func join(at: Vector2) -> void:
	_trail.clear()
	global_position = at
	reset_physics_interpolation()
	stride = 0.0
	pose = Pose.STAND
	fade = 1.0
	visible = true
	reset_scarf()


func _physics_process(_delta: float) -> void:
	if not following:
		_trail.clear()
		return
	var last: Vector2 = _trail.back()[0] if not _trail.is_empty() else global_position
	if hero.global_position.distance_to(last) > 0.4:
		_trail.append([hero.global_position, hero.rig.snapshot()])
		if _trail.size() > KEPT:
			_trail.pop_front()
	var away := absf(hero.global_position.x - global_position.x)
	# He never stops in the air, over a gap.
	if _trail.is_empty() or (away < gap and airborne < 0.1):
		stride = move_toward(stride, 0.0, 0.12)
		lean = move_toward(lean, 0.0, 0.05)
		if away > 6.0:
			facing = signf(hero.global_position.x - global_position.x)
		return
	for i: int in 2 if away > gap * 2.2 else 1:
		if _trail.is_empty():
			break
		var now: Array = _trail.pop_front()
		global_position = now[0]
		take(now[1])
		spin = 0.0 # he does not roll, he hurries
		swing = -1.0
