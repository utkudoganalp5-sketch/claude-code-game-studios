class_name Weigher3D
extends Giant3D
## The Weigher of shadows: a giant with a scale's pan hanging from each hand. Only the mirrors' light opens it to a blow.

signal staggered

var _pans: Array[MeshInstance3D] = []


func tune() -> void:
	super()
	tuning.health = 6
	tuning.stagger_every = 2
	tuning.stagger_time = 1.7


func carry(camp: Camp3D) -> void:
	for i: int in 2:
		_pans.append(camp.prop("Pan"))


func is_lit() -> bool: # it must stand in the light, not beside it
	return course.sun_at(position.x) > 0.5


func _on_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	super(from, to)
	if to == SusuzBrain.State.STAGGER:
		staggered.emit()


func play(delta: float) -> void:
	super(delta)
	var bones := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i: int in _pans.size():
		var at := bones.global_transform * bones.get_bone_global_pose(bones.find_bone("hand" + FEET[i])).origin
		_pans[i].visible = visible and brain.state not in [SusuzBrain.State.DORMANT, SusuzBrain.State.DISSOLVE]
		_pans[i].position = Vector3(at.x, maxf(at.y, 1.16), at.z)
		_pans[i].rotation = Vector3(0.1 * sin(_clock * 2.0 + i), 0, clampf(velocity.x * 0.12, -0.4, 0.4) + 0.12 * sin(_clock * 2.7 + i * 2.0))
