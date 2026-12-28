class_name SoundBank
extends Node
## Every sound of the game: one-shots, loops that glide to a level, and the spoken lines.
## Files are made by tools/audio/; sources are in assets/audio/CREDITS.md.
## Usage: bank.play(&"step"); bank.set_loop(&"wind", -12.0); var seconds := bank.speak(text)

const SFX := "res://assets/audio/sfx/%s.ogg"
const LOOPS := "res://assets/audio/loops/%s.ogg"
const VOICES_PATH := "res://assets/audio/voice/%s.ogg"
## Name -> how many takes it has; one is picked at random each time.
const CUES: Dictionary[StringName, int] = {
	&"step": 6, &"soft_step": 6, &"swing": 3, &"growl": 2,
	&"jump": 0, &"land": 0, &"roll": 0, &"hurt": 0, &"death": 0, &"wake": 0, &"thud": 0, &"burn": 0,
	&"dissolve": 0, &"pull": 0, &"chain": 0, &"stone": 0, &"gate": 0, &"crumble": 0, &"quake": 0,
	&"jars": 0, &"whisper": 0, &"mirror": 0, &"chime": 0, &"wrong": 0, &"heart": 0,
	&"bell": 0, &"bell_small": 0, &"forget": 0,
	&"cough": 0, &"gust": 0, &"breath": 0, &"sob": 0,
}
const LOOP_NAMES: Array[StringName] = [&"wind", &"storm", &"night", &"fire", &"sand", &"deep", &"village", &"music_calm", &"music_night", &"music_danger", &"theme", &"theme_full", &"dark"]
const VOICES := 12
const SILENT := -60.0

## How far music and wind step back while someone speaks, in dB.
@export var duck: float = 8.0
@export var voice_db: float = -4.0
## dB a second a loop may move, so nothing starts or stops with a click.
@export var glide: float = 30.0

## The line spoken last.
var line: String = ""
var _clips: Dictionary[StringName, Array] = {}
var _voices: Array[AudioStreamPlayer] = []
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _levels: Dictionary[StringName, float] = {}
var _speech: AudioStreamPlayer
var _duck_now: float = 0.0
var _next: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 7
	for cue: StringName in CUES:
		var takes: Array[AudioStream] = []
		if CUES[cue] == 0:
			takes.append(load(SFX % cue))
		for i: int in CUES[cue]:
			takes.append(load(SFX % ("%s_%d" % [cue, i + 1])))
		_clips[cue] = takes
	for i: int in VOICES:
		_voices.append(_player())
	_speech = _player()
	for cue: StringName in LOOP_NAMES:
		var player := _player()
		var clip := load(LOOPS % cue) as AudioStreamOggVorbis
		clip.loop = true
		player.stream = clip
		player.volume_db = SILENT
		_loops[cue] = player
		_levels[cue] = SILENT


func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player


## Plays a one-shot. An unknown name is ignored.
func play(cue: StringName, volume_db: float = 0.0) -> void:
	if not _clips.has(cue):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	var takes: Array = _clips[cue]
	voice.stream = takes[_rng.randi_range(0, takes.size() - 1)]
	voice.volume_db = volume_db
	voice.pitch_scale = _rng.randf_range(0.94, 1.06)
	voice.play()


## Sends a loop to a level; it glides there. At SILENT it stops.
func set_loop(cue: StringName, volume_db: float) -> void:
	_levels[cue] = maxf(volume_db, SILENT)


## Where the recording of a line lies. The name comes from the words, so a changed line can
## never be spoken with its old recording.
static func voice_path(text: String) -> String:
	return VOICES_PATH % text.md5_text().left(10)


## Speaks a line if it was recorded. Returns its length in seconds, or 0.
func speak(text: String) -> float:
	var path := voice_path(text)
	if text.is_empty() or not ResourceLoader.exists(path):
		return 0.0
	_speech.stream = load(path)
	line = text
	_speech.volume_db = voice_db
	_speech.play()
	return _speech.stream.get_length()


## Holds the line being spoken while the game waits, and lets it go on after.
func hold_speech(on: bool) -> void:
	_speech.stream_paused = on


## True while a line is being spoken.
func is_speaking() -> bool:
	return _speech.playing


func hush() -> void:
	_speech.stream_paused = false
	_speech.stop()


func _process(delta: float) -> void:
	_duck_now = move_toward(_duck_now, duck if _speech.playing else 0.0, delta * 24.0)
	for cue: StringName in _loops:
		var loop := _loops[cue]
		var goal := _levels[cue]
		if goal <= SILENT and not loop.playing:
			continue
		if not loop.playing:
			loop.volume_db = SILENT + 15.0
			loop.play()
		loop.volume_db = move_toward(loop.volume_db, goal - (_duck_now if goal > SILENT else 0.0), glide * delta)
		if loop.volume_db <= SILENT:
			loop.stop()
