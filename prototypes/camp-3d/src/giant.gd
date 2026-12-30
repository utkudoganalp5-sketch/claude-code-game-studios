class_name Giant3D
extends Husk3D
## Many Husks in one. Slower and far stronger; every blow also sends a ridge of sand along the ground.

signal shook(at: Vector3, way: float)


func tune() -> void:
	tuning.health = 7
	tuning.stagger_every = 3
	tuning.sight_range = 1500.0
	tuning.lose_range = 5000.0
	tuning.strike_range = 145.0
	tuning.windup_time = 0.95
	tuning.recover_time = 1.35
	tuning.stagger_time = 1.5
	tuning.dissolve_time = 2.6
	wide = 1.0
	reach = 2.75
	pace = 0.8
	turn_speed = 5.0
	walk_speed = 1.9
	run_speed = 5.0


func is_lit() -> bool: # so tall that any sun on it counts
	return maxf(course.sun_at(position.x), course.sun_at(position.x + 0.5)) > 0.5


func _on_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	super(from, to)
	if to == SusuzBrain.State.STRIKE:
		sounded.emit(&"quake")
		shook.emit(position + Vector3(facing * 1.4, 0, 0), facing)
