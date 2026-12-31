class_name Sounds
extends Node
## Plays the cues, the voices and the two moods of music.

const CUES: Dictionary[StringName, Array] = {
	&"step": ["step_1", "step_2", "step_3", "step_4", "step_5", "step_6"], &"soft": ["soft_step_1", "soft_step_2", "soft_step_3"],
	&"swing": ["swing_1", "swing_2"], &"growl": ["growl_1", "growl_2"]}
const LOUD: Dictionary[StringName, float] = {&"step": -13.0, &"soft": -20.0, &"roll": -5.0, &"jump": -9.0, &"land": -7.0, &"chime": -8.0, &"gust": -6.0, &"stone": -7.0, &"quake": -3.0, &"whisper": -7.0}

var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _voice := AudioStreamPlayer.new()
var _calm: AudioStreamPlayer
var _danger: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _dark: bool = false
var _fear: float = 0.0
var _village: AudioStreamPlayer
## 1 while the well remembers: voices of the village, and no wind.
var memory: float = 0.0
var _storm: AudioStreamPlayer
var _theme: AudioStreamPlayer
var _lines: Dictionary = {} ## the sounds of each place; "": of all
var _kept: Array[AudioStream] = []


func _ready() -> void:
	for i: int in 10:
		var one := AudioStreamPlayer.new()
		add_child(one)
		_pool.append(one)
	add_child(_voice)
	_wind = _loop("wind", -10.0)
	_fire = _loop("fire", -14.0)
	_calm = _loop("music_calm", -16.0)
	_danger = _loop("music_danger", -60.0)
	_storm = _loop("storm", -60.0)
	_village = _loop("village", -60.0)


func _loop(file: String, loud: float) -> AudioStreamPlayer:
	var stream := load("res://audio/%s.ogg" % file) as AudioStreamOggVorbis
	stream.loop = true
	var one := AudioStreamPlayer.new()
	one.stream = stream
	one.volume_db = loud
	add_child(one)
	one.play()
	return one


## The night has its own wind and music.
func nightfall(on: bool) -> void:
	if on == _dark:
		return
	_dark = on
	for pair: Array in [[_calm, "music_night" if on else "music_calm"], [_wind, "night" if on else "wind"]]:
		var stream := load("res://audio/%s.ogg" % pair[1]) as AudioStreamOggVorbis
		stream.loop = true
		pair[0].stream = stream
		pair[0].play()


## A browser unpacks a whole sound when it is first played, and the picture stands still. So: before play.
func warm(place: String) -> void:
	if not OS.has_feature("web"):
		return
	if _lines.is_empty():
		_lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/voices.json"))
	var files: Array = _lines[""] + _lines.get(place, [])
	var since := Time.get_ticks_msec()
	for file: String in files:
		var stream := load("res://audio/%s.ogg" % file) as AudioStream
		if AudioServer.is_stream_registered_as_sample(stream):
			continue
		AudioServer.register_stream_as_sample(stream)
		_kept.append(stream)
		if Time.get_ticks_msec() - since > 60:
			await get_tree().process_frame
			since = Time.get_ticks_msec()


func cue(what: StringName) -> void:
	var files: Array = CUES.get(what, [String(what)])
	var one := _pool[_next]
	_next = (_next + 1) % _pool.size()
	one.stream = load("res://audio/%s.ogg" % files[randi() % files.size()])
	one.volume_db = LOUD.get(what, -4.0)
	one.pitch_scale = randf_range(0.95, 1.06)
	one.play()


## Speaks a line; returns how long it takes.
func speak(text: String) -> float:
	var file := "res://audio/voice/%s.ogg" % text.md5_text().left(10)
	if not ResourceLoader.exists(file):
		return 0.0
	_voice.stream = load(file)
	_voice.play()
	return _voice.stream.get_length()


func hush() -> void:
	_voice.stop()


func end_theme() -> void:
	if is_instance_valid(_theme):
		_theme.queue_free()


func storm(strength: float) -> void:
	_storm.volume_linear = 0.8 * strength


## The caravan's music, over everything else.
func theme() -> void:
	_theme = _loop("theme", -7.0)


## danger 0..1; from_fire in metres.
func mood(danger: float, from_fire: float, delta: float) -> void:
	_fear = move_toward(_fear, danger, delta * 0.6)
	_calm.volume_linear = 0.17 * (1.0 - _fear) * (1.0 - 0.45 * memory) * (0.0 if is_instance_valid(_theme) else 1.0)
	_danger.volume_linear = 0.30 * _fear
	_village.volume_linear = 0.55 * memory
	_wind.volume_linear = 0.31 * (1.0 - 0.85 * memory)
	_fire.volume_linear = 0.7 * exp(-from_fire * 0.4)
