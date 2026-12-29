class_name Farewell
extends Control
## What comes after every ending: the brothers walk off, the wind takes the credits, and a finger
## writes "Thank you" and the maker's name in the sand. The wind takes the thanks. The name it leaves,
## and the shadows of the two brothers fall over it: only of those who still have one.
## Words and strokes: assets/data/farewell.json, the strokes made by tools/credits/sand_writing.py.
## Usage: await farewell.run("give", world, backdrop, sounds)

const DATA := "res://assets/data/farewell.json"
const STAGE := preload("res://src/ui/farewell_stage.tscn")

@export var line_seconds: float = 3.0
@export var blow_seconds: float = 1.3
@export var thanks_seconds: float = 4.6
@export var name_seconds: float = 3.4
@export var hold_seconds: float = 5.0
## Where the two words stand, in shares of the screen, and how thick their grooves are.
@export var thanks_box: Rect2 = Rect2(0.2, 0.13, 0.6, 0.32)
@export var name_box: Rect2 = Rect2(0.27, 0.64, 0.46, 0.2)
@export var groove: float = 0.0125

## How tall the shadows on the sand are, in screen heights, and how dark they get.
@export var shadow_height: float = 0.32
@export var shadow_dark: float = 0.6

var playing: bool = false

var _skip: bool = false
var _thanks: Array[PackedVector2Array] = []
var _name: Array[PackedVector2Array] = []
var _front: float = -INF

@onready var _black: ColorRect = %FarewellBlack
@onready var _words: Label = %FarewellWords
@onready var _whom: Label = %FarewellWhom
@onready var _sand: ColorRect = %FarewellSand
@onready var _ink: Control = %FarewellInk
@onready var _shadows: CanvasGroup = %FarewellShadows
@onready var _by: Label = %FarewellBy


func _ready() -> void:
	visible = false
	for given: Array in [[&"trace", TracePainter.GROUND], [&"swept", Color.BLACK]]:
		var plain := Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
		plain.fill(given[1])
		(_sand.material as ShaderMaterial).set_shader_parameter(given[0], ImageTexture.create_from_image(plain))
	_ink.draw.connect(func() -> void:
		var width := size.x * groove
		SandName.paint(_ink, _thanks, width, _front, size.x * 0.12)
		SandName.paint(_ink, _name, width * 0.85))


func skip() -> void:
	_skip = playing


func run(ending: String, world: Node, backdrop: Backdrop, sounds: SoundBank) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	playing = true
	_skip = false
	_front = -INF
	_thanks = []
	_name = []
	_by.text = data["by"]
	_by.modulate.a = 0.0
	_words.text = ""
	_whom.text = ""
	_sand.visible = false
	_black.color.a = 1.0
	visible = true
	for level: StringName in [&"buried", &"palace", &"deep", &"night", &"mood"]:
		backdrop.set(level, 0.0)
	var stage := STAGE.instantiate() as FarewellStage
	world.add_child(stage)
	stage.show_ending(ending)
	for cue: StringName in SoundBank.LOOP_NAMES:
		sounds.set_loop(cue, SoundBank.SILENT)
	sounds.set_loop(&"theme_full", -9.0)
	sounds.set_loop(&"wind", -16.0)

	var dusk := create_tween()
	dusk.tween_method(func(share: float) -> void:
		backdrop.night = share
		SilhouetteRig.rim = backdrop.rim(), 0.0, 1.0, 16.0).set_delay(4.0)
	create_tween().tween_property(_black, "color:a", 0.0, 2.5)
	await _wait(2.6)
	if not _skip:
		sounds.speak(data["followed"])
	await _wait(2.8)
	for line: Array in data["lines"]:
		await _show_words(line, sounds)
	await _fade_black(1.0, 1.4)
	dusk.kill()
	world.remove_child(stage)
	stage.queue_free()

	_set_shadows(ending)
	_sand.visible = true
	(_sand.material as ShaderMaterial).set_shader_parameter(&"patch", size)
	_ink.queue_redraw()
	await _fade_black(0.0, 1.2)
	if not _skip:
		sounds.speak(data["thanks"])
	await _write(data["thanks_strokes"], thanks_box, thanks_seconds, sounds, func(lines: Array[PackedVector2Array]) -> void: _thanks = lines)
	await _wait(1.2)
	create_tween().tween_property(_by, "modulate:a", 1.0, 0.8)
	await _wait(0.8)
	await _write(data["studio_strokes"], name_box, name_seconds, sounds, func(lines: Array[PackedVector2Array]) -> void: _name = lines)
	await _wait(1.0)
	await _blow_thanks(sounds)
	create_tween().tween_property(_shadows, "modulate:a", shadow_dark, 2.4)
	await _wait(hold_seconds)
	await _fade_black(1.0, 1.6)
	sounds.set_loop(&"sand", SoundBank.SILENT)
	sounds.hush()
	playing = false
	visible = false


## They fall where the wind has just made room.
func _set_shadows(ending: String) -> void:
	_shadows.modulate.a = 0.0
	var by := size.y * shadow_height / 100.0
	for given: Array in [[^"Hero", 0.41, "give"], [^"Eli", 0.53, "stay"]]:
		var who := _shadows.get_node(given[0]) as SilhouetteRig
		who.visible = ending != given[2]
		who.position = Vector2(size.x * given[1], size.y * 0.5)
		who.scale = Vector2(by, by)
		who.casts = false # a scene can't hold this one: it is no export
		who.skew = 0.22
		who.reset_scarf()


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()


## Calls step with 0 to 1 over the seconds, and always ends on 1.
func _over(seconds: float, step: Callable) -> void:
	var gone := 0.0
	while gone < seconds and not _skip:
		step.call(gone / seconds)
		await get_tree().process_frame
		gone += get_process_delta_time()
	step.call(1.0)


func _fade_black(to: float, seconds: float) -> void:
	var from := _black.color.a
	await _over(seconds, func(t: float) -> void: _black.color.a = lerpf(from, to, t))


func _show_words(line: Array, sounds: SoundBank) -> void:
	var shader := _words.material as ShaderMaterial
	shader.set_shader_parameter(&"front", -0.3)
	_words.text = line[0]
	_whom.text = line[1]
	_words.add_theme_font_size_override(&"font_size", 34 if line[1] else 76)
	await _over(0.9, func(t: float) -> void:
		_words.modulate.a = t
		_whom.modulate.a = t)
	await _wait(line_seconds)
	if not _skip:
		sounds.play(&"gust", -9.0)
		var grains := SandBurst.make(self, _words.position + _words.size * 0.5 + Vector2(0, 20), Vector2(340, 40), 90)
		grains.finished.connect(grains.queue_free)
	await _over(blow_seconds, func(t: float) -> void: shader.set_shader_parameter(&"front", lerpf(0.0, 1.0, t)))
	_words.text = ""
	_whom.text = ""


## The unseen finger writes, not faster than a hand would.
func _write(data: Array, share_box: Rect2, seconds: float, sounds: SoundBank, give: Callable) -> void:
	var word := SandName.from_data(data)
	var box := Rect2(share_box.position * size, share_box.size * size)
	if not _skip:
		sounds.set_loop(&"sand", -12.0)
	await _over(seconds, func(t: float) -> void:
		give.call(word.fitted(box, t))
		_ink.queue_redraw())
	sounds.set_loop(&"sand", SoundBank.SILENT)


func _blow_thanks(sounds: SoundBank) -> void:
	if not _skip:
		sounds.play(&"gust", -2.0)
		var grains := SandBurst.make(_ink, size * 0.5, size * 0.5, 260)
		grains.finished.connect(grains.queue_free)
	await _over(2.2, func(t: float) -> void:
		_front = lerpf(-size.x * 0.12, size.x, t)
		_ink.queue_redraw())
	if not _skip:
		sounds.play(&"heart", -4.0)
