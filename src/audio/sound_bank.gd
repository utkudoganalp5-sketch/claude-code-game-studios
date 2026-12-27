class_name SoundBank
extends Node
## Every sound, made in code at start until recorded ones replace them. Loops: wind, sand, drone.
## Usage: bank.play(&"step"); bank.set_loop(&"wind", -12.0)

const RATE := 22050
const VOICES := 10

var _clips: Dictionary[StringName, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _next: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 7
	# name: seconds, start Hz, end Hz, share of noise, its softness 0..1, volume
	var recipes: Dictionary[StringName, Array] = {
		&"step": [0.11, 95, 60, 0.85, 0.72, 0.5], &"soft_step": [0.09, 80, 60, 0.9, 0.86, 0.22],
		&"jump": [0.16, 150, 90, 0.8, 0.7, 0.35], &"land": [0.2, 85, 42, 0.6, 0.8, 0.75],
		&"swing": [0.2, 300, 120, 0.97, 0.35, 0.45], &"roll": [0.34, 90, 60, 0.95, 0.75, 0.5],
		&"thud": [0.22, 120, 48, 0.35, 0.8, 0.9], &"burn": [0.5, 520, 130, 0.65, 0.3, 0.75],
		&"hurt": [0.32, 210, 70, 0.4, 0.6, 0.9], &"death": [1.3, 130, 34, 0.4, 0.85, 0.9],
		&"wake": [1.0, 58, 92, 0.45, 0.88, 0.85], &"growl": [0.6, 70, 128, 0.4, 0.85, 0.9],
		&"stone": [0.45, 60, 44, 0.85, 0.9, 0.8], &"gate": [0.9, 48, 40, 0.75, 0.92, 0.95],
		&"crumble": [0.6, 180, 60, 0.95, 0.6, 0.6], &"quake": [0.9, 72, 26, 0.45, 0.9, 1.0],
		&"dissolve": [1.6, 300, 55, 0.9, 0.5, 0.7],
	}
	for cue: StringName in recipes:
		_clips[cue] = _burst(recipes[cue])
	_clips[&"chime"] = _chord([293.7, 440.0, 587.3], 1.8, 0.35)
	_clips[&"wrong"] = _chord([220.0, 233.1, 311.1], 1.8, 0.35)
	_clips[&"heart"] = _chord([146.8, 220.0, 293.7, 349.2], 3.5, 0.3)
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_add_loop(&"wind", _noise_loop(3.0, 0.965, 0.33, 2.4))
	_add_loop(&"sand", _noise_loop(1.0, 0.45, 0.0, 0.5))
	_add_loop(&"drone", _drone(4.0))


## Plays a one-shot. An unknown name is ignored.
func play(cue: StringName, volume_db: float = 0.0) -> void:
	if not _clips.has(cue):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _clips[cue]
	voice.volume_db = volume_db
	voice.pitch_scale = _rng.randf_range(0.93, 1.07)
	voice.play()


## Moves a loop's volume; at -60 dB or lower it stops.
func set_loop(cue: StringName, volume_db: float) -> void:
	var loop := _loops[cue]
	loop.volume_db = volume_db
	if volume_db <= -60.0:
		loop.stop()
	elif not loop.playing:
		loop.play()


func _add_loop(cue: StringName, clip: AudioStreamWAV) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = clip
	add_child(player)
	_loops[cue] = player


func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	if looped:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = samples.size()
	return clip


func _burst(recipe: Array) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(float(recipe[0]) * RATE)
	samples.resize(count)
	var phase := 0.0
	var grain := 0.0
	var soft: float = recipe[4]
	for i: int in count:
		var t := i / float(count)
		phase += TAU * lerpf(recipe[1], recipe[2], sqrt(t)) / RATE
		grain = grain * soft + _rng.randf_range(-1.0, 1.0) * (1.0 - soft)
		var shape := minf(t * 40.0, 1.0) * pow(1.0 - t, 2.2)
		samples[i] = (sin(phase) * (1.0 - float(recipe[3])) + grain * float(recipe[3]) * (1.0 + soft * 2.2)) * shape * float(recipe[5])
	return _wav(samples, false)


func _chord(notes: Array, seconds: float, volume: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(seconds * RATE))
	for k: int in notes.size():
		var from := int(k * 0.13 * RATE)
		var pitch: float = notes[k]
		for i: int in range(from, samples.size()):
			var t := (i - from) / float(RATE)
			samples[i] += (sin(t * TAU * pitch) + 0.3 * sin(t * TAU * pitch * 2.01)) * exp(-t * 2.6) * minf(t * 60.0, 1.0) * volume * 0.6
	return _wav(samples, false)


func _noise_loop(seconds: float, soft: float, pulse: float, gain: float) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var raw := PackedFloat32Array()
	raw.resize(count + RATE / 4)
	var grain := 0.0
	for i: int in raw.size():
		grain = grain * soft + _rng.randf_range(-1.0, 1.0) * (1.0 - soft)
		raw[i] = grain * gain * (1.0 + pulse * sin(i / float(count) * TAU)) * 2.0
	var tail := raw.size() - count
	for i: int in tail: # the end fades into the start, so the loop has no seam
		raw[i] = lerpf(raw[count + i], raw[i], i / float(tail))
	return _wav(raw.slice(0, count), true)


func _drone(seconds: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(seconds * RATE))
	for i: int in samples.size():
		var t := i / float(RATE)
		samples[i] = (sin(t * TAU * 55.0) * 0.5 + sin(t * TAU * 82.5) * 0.22 + sin(t * TAU * 58.25) * 0.2 * (0.5 + 0.5 * sin(t * TAU / seconds))) * 0.7
	return _wav(samples, true)
