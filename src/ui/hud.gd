class_name Hud
extends Control
## Everything over the picture: bars, spoken lines, hints, fades and the red edge of a wound.

const BAR := 78.0

@onready var _top: ColorRect = %TopBar
@onready var _bottom: ColorRect = %BottomBar
@onready var _line: Label = %Line
@onready var _hint: Label = %Hint
@onready var _fade: ColorRect = %Fade
@onready var _wound: ColorRect = %Wound
var _hint_tween: Tween


func bars(on: bool) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_top, "offset_bottom", BAR if on else 0.0, 0.6)
	tween.tween_property(_bottom, "offset_top", -BAR if on else 0.0, 0.6)
	if on:
		_hint.modulate.a = 0.0


func say(text: String, seconds: float) -> void:
	_line.text = text
	_line.modulate.a = 0.0
	if seconds > 0.0:
		var tween := create_tween()
		tween.tween_property(_line, "modulate:a", 1.0, 0.3)
		tween.tween_interval(maxf(0.0, seconds - 0.6))
		tween.tween_property(_line, "modulate:a", 0.0, 0.3)


func hint(text: String) -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint.text = text
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.4)
	_hint_tween.tween_interval(5.0)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.8)


## 1 is black. 0 seconds sets it at once.
func fade(to: float, seconds: float) -> void:
	if seconds <= 0.0:
		_fade.color.a = to
	else:
		create_tween().tween_property(_fade, "color:a", to, seconds)


func wound(share: float) -> void:
	create_tween().tween_property(_wound, "modulate:a", share, 0.25)
