class_name TraceReader
extends Control
## The close-up of a trace: sweep the sand with a finger, then say what happened there.
## Then it shows what the marks say, whether the reading was right, and what it changes.
## The world waits while it is open.

## The first thing the player believes about a trace, before any second look.
signal believed(trace: TraceData, choice: int)
## What the player goes on with.
signal answered(trace: TraceData, choice: int)
signal closed
signal sweeping(active: bool)
## Enough lies bare: the wind takes the rest of the sand.
signal blown

const PATCH := Vector2(760, 400)
const CELL := 4.0
## How wide a finger clears, and the share of the marks it must find before the wind does the rest.
## A trace that matters most in its chapter ("slow" in the data) asks for a little more care.
const BRUSH := 80.0
const NEEDED := 0.5
const SLOW_BRUSH := 62.0
const SLOW_NEEDED := 0.75
## How fast the wind bares the patch, in patch units a second.
const WIND := 950.0
const RIGHT := Color("9fe8c9")
const WRONG := Color("ff9d85")
const PLAIN := Color("fff0d6")
## Seconds between two notes.
const NOTE_PAUSE := 0.75
## How the patch makes room for the outcome, on a wide screen and on a tall one.
const SMALL := 0.84
const TALL := 880.0

var trace: TraceData
var mask: SandMask

var _image: Image
var _texture: ImageTexture
var _finger: int = -1
var _last := Vector2.ZERO
var _known: bool = false
var _blow_from: float = 0.0
var _blown: float = -1.0
var _dirty: bool = false
var _choice: int = -1
var _ids: Array = []
var _save: SaveStore

@onready var _patch: ColorRect = %Patch
@onready var _title: Label = %Title
@onready var _options: HBoxContainer = %Options
@onready var _viewport: SubViewport = %Viewport
@onready var _painter: TracePainter = %Painter
@onready var _stage: Control = %Stage
@onready var _clues: TraceClues = %Clues
@onready var _outcome: Control = %Outcome
@onready var _truth: Label = %Truth
@onready var _gain: Label = %Gain
@onready var _kept: MemoryRow = %Kept
@onready var _again: Button = %LookAgain
@onready var _go: Button = %GoOn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	(%Close as Button).pressed.connect(_close)
	_again.pressed.connect(_look_again)
	_go.pressed.connect(_go_on)
	for i: int in _options.get_child_count():
		(_options.get_child(i) as Button).pressed.connect(_answer.bind(i))


## Opens over the game, with fresh sand on the trace. ids are the traces of this chapter.
func open(data: TraceData, save: SaveStore, ids: Array) -> void:
	trace = data
	_save = save
	_ids = ids
	_choice = -1
	_clues.clues = []
	_clues.shown = 0.0
	_outcome.visible = false
	_options.visible = true
	_stage.scale = Vector2.ONE
	(%Close as Button).visible = true
	mask = SandMask.new(PATCH, CELL)
	_image = Image.create_from_data(mask.size.x, mask.size.y, false, Image.FORMAT_L8, mask.bytes)
	_texture = ImageTexture.create_from_image(_image)
	_painter.trace_id = data.id
	_painter.written = SandName.of(save)
	_painter.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sand := _patch.material as ShaderMaterial
	sand.set_shader_parameter(&"swept", _texture)
	sand.set_shader_parameter(&"trace", _viewport.get_texture())
	_known = false
	_blown = -1.0
	_clues.rings = PackedVector2Array()
	_say_title("Sweep the sand with your finger", PLAIN)
	for i: int in _options.get_child_count():
		(_options.get_child(i) as Button).text = data.options[i]
	_options.modulate.a = 0.0
	_set_options(false)
	visible = true
	get_tree().paused = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


## Sweeps between two points of the patch, as a finger would.
func sweep(from: Vector2, to: Vector2) -> void:
	mask.sweep(from, to, SLOW_BRUSH if trace.slow else BRUSH)
	_dirty = true
	if _known:
		return
	for mark: Vector2 in trace.marks:
		if mask.is_bare(mark):
			_clues.find(mark)
	if mask.bare_share(trace.marks) >= (SLOW_NEEDED if trace.slow else NEEDED):
		_known = true
		_blow_from = to.x
		_blown = 0.0
		blown.emit()
		var grains := SandBurst.make(_patch, PATCH * 0.5, PATCH * 0.5, 110)
		grains.finished.connect(grains.queue_free)
		_say_title("What happened here?", PLAIN)
		_set_options(true)
		create_tween().tween_property(_options, "modulate:a", 1.0, 0.35)


func is_known() -> bool:
	return _known


func _set_options(on: bool) -> void:
	for button: Button in _options.get_children():
		button.disabled = not on
		button.modulate.a = 1.0


func _process(delta: float) -> void:
	if _blown >= 0.0 and visible:
		var before := _blown
		_blown += WIND * delta
		mask.blow(_blow_from, before, _blown)
		_dirty = true
		for mark: Vector2 in trace.marks:
			if mask.is_bare(mark):
				_clues.find(mark)
		if _blown > PATCH.x + SandMask.RAGGED * 2.0:
			_blown = -1.0
	if _dirty:
		_dirty = false
		_image.set_data(mask.size.x, mask.size.y, false, Image.FORMAT_L8, mask.bytes)
		_texture.update(_image)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") and not _outcome.visible:
		_close()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == _finger:
		_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_press(99, event.position, event.pressed)
	elif event is InputEventMouseMotion and _finger == 99:
		_drag(event.position)


func _press(index: int, at: Vector2, down: bool) -> void:
	if down and _choice < 0 and _finger < 0 and _patch.get_global_rect().grow(24.0).has_point(at):
		_finger = index
		_last = at - _patch.global_position
		sweep(_last, _last)
		sweeping.emit(true)
	elif not down and index == _finger:
		_finger = -1
		sweeping.emit(false)


func _drag(at: Vector2) -> void:
	var now := at - _patch.global_position
	sweep(_last, now)
	_last = now


func _say_title(text: String, tint: Color) -> void:
	_title.text = text
	_title.add_theme_color_override("font_color", tint)


func _answer(choice: int) -> void:
	_choice = choice
	var right := choice == trace.correct
	believed.emit(trace, choice)
	_blown = -1.0
	_clues.rings = PackedVector2Array()
	_finger = -1
	sweeping.emit(false)
	mask.sweep(Vector2(0, PATCH.y * 0.5), Vector2(PATCH.x, PATCH.y * 0.5), PATCH.y)
	_dirty = true
	_set_options(false)
	_options.visible = false
	(%Close as Button).visible = false
	_say_title("You read it right." if right else "That's not what happened.", RIGHT if right else WRONG)
	_truth.text = trace.truth if right else trace.against[choice]
	_gain.text = trace.gain if right else "If you go on like this, the sand will repeat your mistake."
	_gain.add_theme_color_override("font_color", RIGHT if right else WRONG)
	_kept.show_count(_save.kept(_ids), _ids.size(), right and _save.readings.get(trace.id, false))
	_again.visible = not right
	_go.text = "Go on" if right else "Go on anyway"
	_outcome.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var roomy := size.y >= TALL
	_outcome.offset_top = 166.0 if roomy else 86.0
	_outcome.offset_bottom = _outcome.offset_top + 260.0
	tween.tween_property(_stage, "scale", Vector2.ONE * (1.0 if roomy else SMALL), 0.35)
	var wait := _clues.unfold(trace.clues, NOTE_PAUSE) if right else 0.2
	for part: Control in [_truth, _gain, _kept]:
		part.modulate.a = 0.0
		create_tween().tween_property(part, "modulate:a", 1.0, 0.4).set_delay(wait)
		wait += 0.45


## Back to the marks. The answer that was wrong stays crossed out.
func _look_again() -> void:
	_outcome.visible = false
	_options.visible = true
	_set_options(true)
	var button := _options.get_child(_choice) as Button
	button.disabled = true
	button.modulate.a = 0.35
	_say_title("Look at the marks again. What happened here?", PLAIN)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_stage, "scale", Vector2.ONE, 0.3)


func _go_on() -> void:
	_close()
	answered.emit(trace, _choice)


func _close() -> void:
	_finger = -1
	sweeping.emit(false)
	visible = false
	get_tree().paused = false
	closed.emit()
