class_name CloseUp
extends TextureRect
## The speaker of a cutscene's line, seen close, at the edge of the picture. The hero stands on
## the left; whoever they talk to, on the right.
## Usage: close_up.show_line("hero", text, seconds, "afraid"); close_up.leave()

const LIPS := "res://assets/data/lips.json"
## Who is seen: the head they wear, the colour of the eyes, whether nobody is behind it,
## and the mood when a line names none.
const PEOPLE: Dictionary = {
	"hero": ["hero", Color("5e4326"), false, SpeakingFace.Mood.AFRAID],
	"kerem": ["eli", Color("4a5a34"), false, SpeakingFace.Mood.TENDER],
	"merchant": ["merchant", Color("6b5a48"), false, SpeakingFace.Mood.SLY],
	"echo": ["eli", Color("4a5a34"), true, SpeakingFace.Mood.STERN],
}
const MOODS: Dictionary = {
	"calm": SpeakingFace.Mood.CALM, "sad": SpeakingFace.Mood.SAD, "afraid": SpeakingFace.Mood.AFRAID,
	"stern": SpeakingFace.Mood.STERN, "sly": SpeakingFace.Mood.SLY, "tender": SpeakingFace.Mood.TENDER,
	"cry": SpeakingFace.Mood.CRY,
}

@export var frame: Vector2 = Vector2(430, 430)
## How far above the bottom of the screen it stands.
@export var lift: float = 78.0
@export var turn: float = 0.42
@export var fade_time: float = 0.35

var _lips: Dictionary = {}
var _heads: Array[Resource] = []
var _box: SubViewport
var _face: SpeakingFace
var _who: String = ""
var _tween: Tween
var _shown: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if FileAccess.file_exists(LIPS):
		_lips = JSON.parse_string(FileAccess.get_file_as_string(LIPS))
	_box = SubViewport.new()
	_box.size = Vector2i(frame * 1.5)
	_box.own_world_3d = true
	_box.transparent_bg = true
	_box.msaa_3d = Viewport.MSAA_4X
	_box.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_box)
	var lens := Camera3D.new()
	lens.fov = 24.0
	lens.position = Vector3(0, -0.5, 12.0)
	_box.add_child(lens)
	for who: String in PEOPLE: # kept, so nobody's first word waits for their head
		_heads.append(load(SpeakingFace.HEADS % PEOPLE[who][0]))
	_face = SpeakingFace.new()
	_box.add_child(_face)
	texture = _box.get_texture()
	visible = false


## Shows a line's speaker, or nobody if the speaker has no face.
func show_line(who: String, text: String, feeling: String = "") -> void:
	if not PEOPLE.has(who):
		leave()
		return
	var person: Array = PEOPLE[who]
	if who != _who or not visible:
		_who = who
		_face.wear(person[0], person[1], person[2])
		_stand(-1.0 if who == "hero" else 1.0)
	_face.speak(_lips.get(text.md5_text().left(10), []), MOODS.get(feeling, person[3]))
	visible = true
	_box.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_glide(1.0)


func leave() -> void:
	if visible and _who != "":
		_who = ""
		_glide(0.0)


func _stand(side: float) -> void:
	anchor_left = 0.0 if side < 0.0 else 1.0
	anchor_right = anchor_left
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -14.0 if side < 0.0 else 14.0 - frame.x
	offset_right = offset_left + frame.x
	offset_top = -lift - frame.y
	offset_bottom = -lift
	_face.turn = -turn * side
	_face.light_from(-side)
	(material as ShaderMaterial).set_shader_parameter(&"side", side)
	_set_shown(0.0)


func _glide(to: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_shown, _shown, to, fade_time)
	if to == 0.0:
		_tween.tween_callback(func() -> void:
			visible = false
			_box.render_target_update_mode = SubViewport.UPDATE_DISABLED)


func _set_shown(share: float) -> void:
	_shown = share
	(material as ShaderMaterial).set_shader_parameter(&"shown", share)
