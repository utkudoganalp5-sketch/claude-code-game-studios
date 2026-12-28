class_name SpeakingFace
extends Node3D
## A head in close-up. It is given the mouth shapes of a spoken line and a mood, and does the rest
## itself: blinks, small looks aside, the head that moves with the stress of the voice.
## Heads are built by tools/faces/make_faces.py, mouth shapes by tools/audio/make_lips.py.

enum Mood { CALM, SAD, AFRAID, STERN, SLY, TENDER, CRY }

const HEADS := "res://assets/faces/%s.glb"
const SHADER := preload("res://assets/shaders/face.gdshader")
const MORPHS: Array[StringName] = [&"open", &"round", &"wide", &"press", &"bite", &"smile", &"frown", &"blink", &"stare", &"brow_up", &"brow_sad", &"brow_down"]
## Mouth shapes as animators letter them: A closed, B teeth together, C open, D wide open,
## E rounded, F pursed, G teeth on the lip, H tongue up, X at rest.
const SHAPES: Dictionary = {
	"A": {&"press": 0.55}, "B": {&"open": 0.14, &"wide": 0.35}, "C": {&"open": 0.38, &"wide": 0.12}, "D": {&"open": 0.58},
	"E": {&"open": 0.36, &"round": 0.4}, "F": {&"open": 0.12, &"round": 0.85}, "G": {&"open": 0.06, &"bite": 0.8}, "H": {&"open": 0.42, &"wide": 0.1}, "X": {},
}
const MOODS: Dictionary = {
	Mood.CALM: {}, Mood.SAD: {&"brow_sad": 0.9, &"frown": 0.35}, Mood.AFRAID: {&"brow_sad": 0.8, &"brow_up": 0.5, &"stare": 0.55},
	Mood.STERN: {&"brow_down": 0.8, &"frown": 0.2}, Mood.SLY: {&"smile": 0.5, &"brow_down": 0.25}, Mood.TENDER: {&"smile": 0.4, &"brow_sad": 0.45},
	Mood.CRY: {&"brow_sad": 1.0, &"brow_up": 0.35, &"frown": 0.5, &"blink": 0.22, &"wide": 0.18},
}

## How fast lips reach a shape, per second.
@export var lip_speed: float = 17.0
@export var mood_speed: float = 2.6

var mood: Mood = Mood.CALM
var hollow: float = 0.0
## Where the head points when at rest, radians round its neck.
var turn: float = 0.0
var _cues: Array = []
var _time: float = 0.0
var _clock: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 1.6
var _gaze := Vector2.ZERO
var _look := Vector2.ZERO
var _next_look: float = 0.8
var _stress: float = 0.0
var _tears: float = 0.0
var _now: Dictionary[StringName, float] = {}
var _moving: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _dice := RandomNumberGenerator.new()


## Puts on a head: hero, eli or merchant.
func wear(who: String, iris: Color, empty: bool) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_moving.clear()
	_eyes.clear()
	hollow = 1.0 if empty else 0.0
	_dice.seed = hash(who)
	var head := (load(HEADS % who) as PackedScene).instantiate()
	add_child(head)
	for part: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		var old := part.mesh.surface_get_material(0) as BaseMaterial3D
		if old and old.albedo_texture:
			paint.set_shader_parameter(&"paint", old.albedo_texture)
			paint.set_shader_parameter(&"painted", true)
		var eye := String(part.name).begins_with("Eye")
		paint.set_shader_parameter(&"is_eye", eye)
		paint.set_shader_parameter(&"iris", iris)
		paint.set_shader_parameter(&"hollow", hollow)
		part.material_override = paint
		if eye:
			_eyes.append(part)
		elif part.get_blend_shape_count() > 0:
			_moving.append(part)


## 1 when the light falls from the right of the picture, -1 from the left.
func light_from(side: float) -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		(part.material_override as ShaderMaterial).set_shader_parameter(&"side", side)


## Starts a line. cues are [seconds, shape] pairs in order.
func speak(cues: Array, feeling: Mood) -> void:
	_cues = cues
	_time = 0.0
	mood = feeling


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	var want: Dictionary = {}
	for part: StringName in MOODS[mood]:
		want[part] = MOODS[mood][part]
	var shape := shape_at(_cues, _time + 0.04)
	for part: StringName in SHAPES[shape]:
		want[part] = float(want.get(part, 0.0)) + float(SHAPES[shape][part])
	for part: StringName in MORPHS:
		var lips := part in [&"open", &"round", &"wide", &"press", &"bite"]
		_now[part] = lerpf(_now.get(part, 0.0), float(want.get(part, 0.0)), 1.0 - exp(-delta * (lip_speed if lips else mood_speed)))
	_blink_and_look(delta)
	_stress = lerpf(_stress, _now[&"open"], 1.0 - exp(-delta * 5.0))
	for mesh: MeshInstance3D in _moving:
		for i: int in mesh.get_blend_shape_count():
			mesh.set_blend_shape_value(i, _now.get(StringName(mesh.mesh.get_blend_shape_name(i)), 0.0))
	_tears = move_toward(_tears, 1.0 if mood == Mood.CRY else 0.0, delta * 0.8)
	for mesh: MeshInstance3D in _moving:
		(mesh.material_override as ShaderMaterial).set_shader_parameter(&"tears", _tears if mesh.name == &"Skin" else 0.0)
	rotation = Vector3(0.035 * sin(_clock * 0.9) + 0.13 * _stress - 0.03, turn + 0.05 * sin(_clock * 0.53) + _gaze.x * 0.25, 0.025 * sin(_clock * 0.7 + 1.0) + 0.05 * _stress * sin(_clock * 2.3))
	for eye: MeshInstance3D in _eyes:
		eye.rotation = Vector3(-_gaze.y, _gaze.x - turn * 0.35, 0)


func _blink_and_look(delta: float) -> void:
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = _dice.randf_range(1.8, 4.6)
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta * 5.5)
	_now[&"blink"] = 0.0 if hollow > 0.5 else maxf(sin(_blink * PI), 0.22 if mood == Mood.CRY else 0.0)
	_next_look -= delta
	if _next_look < 0.0:
		_next_look = _dice.randf_range(0.7, 2.4)
		_look = Vector2(_dice.randf_range(-0.16, 0.16), _dice.randf_range(-0.08, 0.06))
	_gaze = _gaze.lerp(_look, 1.0 - exp(-delta * 16.0))


## The mouth shape at a moment of a line.
static func shape_at(cues: Array, time: float) -> String:
	var shape := "X"
	for cue: Array in cues:
		if float(cue[0]) > time:
			break
		shape = cue[1]
	return shape
