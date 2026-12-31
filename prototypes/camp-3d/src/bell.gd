class_name Bell3D
extends Struck3D
## A bell on a wooden frame. A blow of the staff makes the well remember what was here.

signal rung(bell: Bell3D)

const HANG := 2.36
## Seconds the memory lasts; 0 keeps it until a bell is struck again.
var hold: float = 0.0
var _angle: float = 0.0
var _speed: float = 0.0
var _ring: float = 0.0
var _bell: MeshInstance3D
var _wave: MeshInstance3D
var _wave_look := StandardMaterial3D.new()


func _init(camp: Camp3D, at: float, seconds: float = 0.0) -> void:
	x = at
	hold = seconds
	var frame := camp.prop("BellFrame")
	frame.position = Vector3(at, 0, -0.62)
	_bell = camp.prop("Bell")
	_bell.position = Vector3(at, HANG, -0.62)
	_bell.scale = Vector3.ONE * (0.8 if seconds > 0.0 else 1.0)
	camp.shade(frame, 0.0, 0.5)
	_wave = MeshInstance3D.new() # the sound, spreading
	var torus := TorusMesh.new()
	torus.inner_radius = 0.97
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 4
	_wave.mesh = torus
	_wave_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wave_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wave_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wave.material_override = _wave_look
	_wave.position = Vector3(at, 1.8, -0.62)
	_wave.rotation.x = PI * 0.5
	_wave.visible = false
	camp.here.add_child(_wave)
	camp.hero.things.append(self)


func struck() -> void:
	ring(1.0)


## way: from which side the blow came.
func ring(way: float) -> void:
	_speed += 5.5 * way
	_ring = 1.0
	rung.emit(self)


func tick(delta: float) -> void:
	_speed += (-30.0 * _angle - 0.9 * _speed) * delta
	_angle += _speed * delta
	_ring = maxf(0.0, _ring - delta * 0.75)
	_bell.rotation.z = _angle * 0.75
	(_bell.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(1.7, 1.6, 1.4) * (1.0 + 2.2 * _ring * _ring))
	_wave.visible = _ring > 0.0
	_wave.scale = Vector3.ONE * (0.4 + 5.5 * (1.0 - _ring))
	_wave_look.albedo_color = Color(1.0, 0.72, 0.34, 0.75 * _ring * _ring)
