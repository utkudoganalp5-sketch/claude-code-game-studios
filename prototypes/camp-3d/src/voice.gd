class_name Voice3D
extends Giant3D
## The Echo: the voice Eli sold, grown tall in the dark. Only the memory's daylight lets a blow through,
## and each time it finds its feet again it puts that light out.

signal steadied


func tune() -> void:
	super()
	tuning.health = 6
	tuning.stagger_every = 2
	tuning.stagger_time = 1.9
	tuning.windup_time = 0.9


func dress(grain: Texture2D) -> void:
	super(grain)
	skin.set_shader_parameter("edge", Color(0.45, 0.95, 0.90))
	skin.set_shader_parameter("sand", Color(0.05, 0.13, 0.15, 0.72))


func is_lit() -> bool:
	return not course.night


func _on_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	super(from, to)
	if to == SusuzBrain.State.WINDUP:
		sounded.emit(&"whisper")
	if from == SusuzBrain.State.STAGGER and to != SusuzBrain.State.DISSOLVE:
		steadied.emit()
