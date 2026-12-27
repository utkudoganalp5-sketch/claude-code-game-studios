class_name TraceReader
extends Control
## The close-up of a trace: sweep the sand with a finger, then say what happened there.
## The world waits while it is open. It reports the answer and never says whether it is right.

signal answered(trace: TraceData, choice: int)
signal closed
signal sweeping(active: bool)

const PATCH := Vector2(760, 400)
const CELL := 4.0
const BRUSH := 44.0
const NEEDED := 0.8

var trace: TraceData
var mask: SandMask

var _image: Image
var _texture: ImageTexture
var _finger: int = -1
var _last := Vector2.ZERO
var _known: bool = false
var _dirty: bool = false

@onready var _patch: ColorRect = %Patch
@onready var _title: Label = %Title
@onready var _options: HBoxContainer = %Options
@onready var _viewport: SubViewport = %Viewport
@onready var _painter: TracePainter = %Painter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	(%Close as Button).pressed.connect(_close)
	for i: int in _options.get_child_count():
		(_options.get_child(i) as Button).pressed.connect(_answer.bind(i))


## Opens over the game, with fresh sand on the trace.
func open(data: TraceData) -> void:
	trace = data
	mask = SandMask.new(PATCH, CELL)
	_image = Image.create_from_data(mask.size.x, mask.size.y, false, Image.FORMAT_L8, mask.bytes)
	_texture = ImageTexture.create_from_image(_image)
	_painter.trace_id = data.id
	_painter.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sand := _patch.material as ShaderMaterial
	sand.set_shader_parameter(&"swept", _texture)
	sand.set_shader_parameter(&"trace", _viewport.get_texture())
	_known = false
	_title.text = "Sweep the sand with your finger"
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
	mask.sweep(from, to, BRUSH)
	_dirty = true
	if not _known and mask.bare_share(trace.marks) >= NEEDED:
		_known = true
		_title.text = "What happened here?"
		_set_options(true)
		create_tween().tween_property(_options, "modulate:a", 1.0, 0.35)


func is_known() -> bool:
	return _known


func _set_options(on: bool) -> void:
	for button: Button in _options.get_children():
		button.disabled = not on


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_image.set_data(mask.size.x, mask.size.y, false, Image.FORMAT_L8, mask.bytes)
		_texture.update(_image)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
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
	if down and _finger < 0 and _patch.get_global_rect().grow(24.0).has_point(at):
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


func _answer(choice: int) -> void:
	_close()
	answered.emit(trace, choice)


func _close() -> void:
	_finger = -1
	sweeping.emit(false)
	visible = false
	get_tree().paused = false
	closed.emit()
