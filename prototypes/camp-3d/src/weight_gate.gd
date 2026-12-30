class_name WeightGate3D
extends Node3D
## A stone that sinks under weight and the slab it lifts. The slab comes down again when the weight leaves.

const HIGH := 2.64
const LIFT := 2.2

var camp: Camp3D
var sounds: Sounds
var opened: float = 0.0
var _plate_x: float
var _gate_x: float
var _plate: MeshInstance3D
var _slab: MeshInstance3D
var _block: Course.Block
var _since: float = 1.0
var _down: bool = false


func _init(of: Camp3D, noise: Sounds, plate_x: float, gate_x: float) -> void:
	camp = of
	sounds = noise
	_plate_x = plate_x
	_gate_x = gate_x
	_plate = camp.prop("Plate")
	_plate.position = Vector3(plate_x, 0, 0)
	_slab = camp.prop("Gate")
	_block = camp.course.add(Rect2(gate_x - 0.23, 0, 0.46, HIGH))
	reset()


func reset() -> void:
	opened = 0.0
	_since = 1.0
	_down = false
	_set_slab()


func tick(delta: float) -> void:
	var weight := _held()
	_since = 0.0 if weight else _since + delta
	var down := _since < 0.14
	if down and not _down:
		sounds.cue(&"stone")
	_down = down
	_plate.position.y = move_toward(_plate.position.y, -0.045 if down else 0.0, delta * 0.6)
	var before := opened
	if down:
		opened = minf(1.0, opened + 0.9 * delta)
	elif absf(camp.hero.position.x - _gate_x) > 0.6: # it never crushes anyone
		opened = maxf(0.0, opened - 0.55 * delta)
	if opened == before:
		return
	if before == 0.0 or (before == 1.0 and opened < 1.0):
		sounds.cue(&"gate")
	if opened == 0.0:
		sounds.cue(&"thud")
		camp.puff(Vector3(_gate_x, 0, 0.6), 1.0)
		camp.shake = 0.25
	_set_slab()


## Whether something keeps it open.
func _held() -> bool:
	return _on(camp.hero) and camp.hero.grounded or (camp.echo.is_solid() and _on(camp.echo))


func _on(body: Figure3D) -> bool:
	return absf(body.position.x - _plate_x) < 0.62 and absf(body.position.y) < 0.2


func _set_slab() -> void:
	var up := smoothstep(0.0, 1.0, opened) * LIFT
	_slab.position = Vector3(_gate_x + 0.006 * sin(opened * 170.0), up, 0)
	_block.box.position.y = up
