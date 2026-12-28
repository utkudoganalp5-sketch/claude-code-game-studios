class_name Hud
extends Control
## Everything over the picture: bars, spoken lines, hints, fades and the red edge of a wound.

const BAR := 78.0
## The name over a spoken line, in the colour of whoever says it.
const SPEAKERS: Dictionary[String, Array] = {
	"hero": ["You", Color("63d8d4")], "kerem": ["Eli", Color("ff8a72")], "merchant": ["The Merchant", Color("ffc46e")],
	"echo": ["The Echo", Color("8fe0d8")], "weigher": ["The Weigher", Color("c0a2ff")], "stranger": ["The Father", Color("ffc46e")],
}

@onready var _top: ColorRect = %TopBar
@onready var _bottom: ColorRect = %BottomBar
@onready var _line: Label = %Line
@onready var _speaker: Label = %Speaker
@onready var _hint: Label = %Hint
@onready var _fade: ColorRect = %Fade
@onready var _wound: ColorRect = %Wound
@onready var _haze: ColorRect = %Haze
@onready var _memory: ColorRect = %MemoryGlow
@onready var _goal: Label = %Goal
@onready var _card: Control = %Card
var _hint_tween: Tween
var _goal_tween: Tween
var _clock: float = 0.0
var _wind_way: float = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_fade.visible = _fade.color.a > 0.002 # a clear sheet still costs a pass over every pixel
	if _memory.modulate.a > 0.0:
		(_memory.material as ShaderMaterial).set_shader_parameter(&"clock", _clock)


## A memory warms the edges of the picture.
func memory(on: bool) -> void:
	create_tween().tween_property(_memory, "modulate:a", 1.0 if on else 0.0, 1.0)


## The blown sand before the play: 0 none, 1 a storm. x is the camera's place.
func haze(strength: float, x: float, tint: Color, delta: float) -> void:
	_wind_way += delta * (0.5 + strength * 2.2)
	var sheet := _haze.material as ShaderMaterial
	sheet.set_shader_parameter(&"strength", strength)
	sheet.set_shader_parameter(&"clock", _wind_way)
	sheet.set_shader_parameter(&"shift", x / size.x)
	sheet.set_shader_parameter(&"tint", tint)


func bars(on: bool) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_top, "offset_bottom", BAR if on else 0.0, 0.6)
	tween.tween_property(_bottom, "offset_top", -BAR if on else 0.0, 0.6)
	if on:
		_hint.modulate.a = 0.0
		_goal.visible = false
	else:
		_goal.visible = true


func say(text: String, seconds: float) -> void:
	_line.text = text
	if text == "":
		_speaker.text = ""
	_line.modulate.a = 0.0
	if seconds > 0.0:
		var tween := create_tween()
		tween.tween_property(_line, "modulate:a", 1.0, 0.3)
		tween.tween_interval(maxf(0.0, seconds - 0.6))
		tween.tween_property(_line, "modulate:a", 0.0, 0.3)


## Names who speaks. The narrator, and voices nobody can place, stay unnamed.
func speaker(who: String) -> void:
	var known: Array = SPEAKERS.get(who, ["", Color.WHITE])
	_speaker.text = known[0]
	_speaker.add_theme_color_override(&"font_color", known[1])


func hint(text: String, seconds: float = 5.0) -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint.text = text
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.4)
	_hint_tween.tween_interval(seconds)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.8)


## What to do next, small in the corner; it stays a while and fades.
func goal(text: String) -> void:
	if _goal_tween:
		_goal_tween.kill()
	_goal.text = text
	_goal_tween = create_tween()
	_goal_tween.tween_property(_goal, "modulate:a", 1.0, 0.8)
	_goal_tween.tween_interval(7.0)
	_goal_tween.tween_property(_goal, "modulate:a", 0.0, 1.5)


## The chapter's number and name over the dark.
func card(title: String, chapter_name: String) -> void:
	if title != "":
		(%CardTitle as Label).text = title
		(%CardName as Label).text = chapter_name
	create_tween().tween_property(_card, "modulate:a", 1.0 if title != "" else 0.0, 0.9)


## 1 is black. 0 seconds sets it at once.
func fade(to: float, seconds: float) -> void:
	_fade.visible = true
	if seconds <= 0.0:
		_fade.color.a = to
	else:
		create_tween().tween_property(_fade, "color:a", to, seconds)


func wound(share: float) -> void:
	create_tween().tween_property(_wound, "modulate:a", share, 0.25)
