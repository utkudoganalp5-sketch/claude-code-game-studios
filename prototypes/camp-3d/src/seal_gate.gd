class_name SealGate3D
extends WeightGate3D
## A gate that stays open while moonlight rests on its seal, or once something opens it for good.

var for_good: bool = false
var lit: bool = false
var _night: PlaceNight
var _seal_x: float
var _eye: MeshInstance3D


func _init(place: PlaceNight, seal_x: float, gate_x: float) -> void:
	_night = place
	_seal_x = seal_x
	super(place.camp, place.sounds, -500.0, gate_x)
	if seal_x > -100.0:
		var post := place.camp.prop("Seal")
		post.position = Vector3(seal_x, 0, -0.75)
		_eye = place.camp.prop("SealEye")
		_eye.position = Vector3(seal_x, 1.38, -0.75)


func tick(delta: float) -> void:
	var now := _night.light_on(_seal_x) > 0.5
	if now and not lit:
		sounds.cue(&"chime")
	lit = now
	if _eye:
		(_eye.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(0.5, 0.9, 1.6) * (6.0 if lit else 0.5))
	super(delta)


func _held() -> bool:
	return for_good or lit
