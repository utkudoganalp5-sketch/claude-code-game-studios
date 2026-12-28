class_name NameSand
extends Control
## A patch of sand for the player's name: to write it, to see it, or to give it away.
## Usage: await name_sand.run("write", save)

signal finished
## The wind goes over the patch.
signal blown
signal drawing(active: bool)
signal asked(text: String)

const ASK := "Write your name in the sand, before the wind comes."
const AGAIN := "Write your new name in the sand."
const GIVE := "Let your name go. Wipe it away with your finger."
const WIDTH := 13.0
const WIPE := 46.0
## The share of the name that may be left when the wind takes the rest.
const SCRAPS := 0.2
const WIND := 620.0
const SOFT := 90.0

var name_now: SandName = SandName.new()

var _mode: String = ""
var _full: float = 1.0
var _finger: int = -1
var _last := Vector2.ZERO
var _front: float = -INF

@onready var _patch: ColorRect = %Patch
@onready var _ink: Control = %Ink
@onready var _title: Label = %Title
@onready var _dim: ColorRect = %Dim
@onready var _buttons: Control = %Buttons
@onready var _done: Button = %Done


func _ready() -> void:
	visible = false
	var plain := Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
	plain.fill(TracePainter.GROUND)
	var covered := Image.create_empty(1, 1, false, Image.FORMAT_L8)
	var sand := _patch.material as ShaderMaterial
	sand.set_shader_parameter(&"trace", ImageTexture.create_from_image(plain))
	sand.set_shader_parameter(&"swept", ImageTexture.create_from_image(covered))
	_ink.draw.connect(func() -> void: SandName.paint(_ink, name_now.strokes, WIDTH, _front, SOFT))
	(%Smooth as Button).pressed.connect(_smooth)
	_done.pressed.connect(_on_done)


## mode: write (the wind then takes it), keep (it stays), wipe (it is given away) or show.
## show takes its seconds and asks nothing.
func run(mode: String, save: SaveStore, seconds: float = 4.0) -> void:
	_mode = mode
	_front = -INF
	_finger = -1
	name_now = SandName.of(save) if mode in ["wipe", "show"] else SandName.new()
	_full = maxf(name_now.ink(), 1.0)
	_title.text = {"write": ASK, "keep": AGAIN, "wipe": GIVE}.get(mode, "")
	_buttons.visible = mode in ["write", "keep"]
	_done.disabled = true
	_dim.modulate.a = 0.35 if mode == "show" else 1.0
	mouse_filter = MOUSE_FILTER_IGNORE if mode == "show" else MOUSE_FILTER_STOP
	_ink.queue_redraw()
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	if mode == "show":
		await get_tree().create_timer(seconds, false).timeout
		await _close()
		return
	asked.emit(_title.text)
	await finished
	match mode:
		"write":
			save.written = name_now.to_data()
			await _blow()
		"keep":
			save.written = name_now.to_data()
			await get_tree().create_timer(1.2, false).timeout
		"wipe":
			save.written = []
			await _blow()
	save.store()
	await _close()


func is_asking() -> bool:
	return visible and _mode != "show" and _front == -INF


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	visible = false


## The wind comes over the patch from the left, and nothing is left behind it.
func _blow() -> void:
	_buttons.visible = false
	blown.emit()
	_front = -SOFT
	var grains := SandBurst.make(_patch, SandName.PATCH * 0.5, SandName.PATCH * 0.5, 160)
	grains.finished.connect(grains.queue_free)
	while _front < SandName.PATCH.x:
		await get_tree().process_frame
		_front += WIND * get_process_delta_time()
		_ink.queue_redraw()
	await get_tree().create_timer(0.7, false).timeout


func _on_done() -> void:
	if name_now.is_written():
		finished.emit()


func _smooth() -> void:
	name_now = SandName.new()
	_done.disabled = true
	_ink.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_asking() or modulate.a < 0.5:
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == _finger:
		_draw_to(event.position - _patch.global_position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_press(99, event.position, event.pressed)
	elif event is InputEventMouseMotion and _finger == 99:
		_draw_to(event.position - _patch.global_position)


func _press(index: int, at: Vector2, down: bool) -> void:
	if down and _finger < 0 and _patch.get_global_rect().has_point(at):
		_finger = index
		_last = at - _patch.global_position
		if _mode != "wipe":
			name_now.start(_last)
		_draw_to(_last)
		drawing.emit(true)
	elif not down and index == _finger:
		_finger = -1
		drawing.emit(false)


## The finger goes on to a place: it writes, or it wipes.
func _draw_to(at: Vector2) -> void:
	if _mode == "wipe":
		var steps := maxi(1, ceili(_last.distance_to(at) / (WIPE * 0.5)))
		for i: int in steps + 1:
			name_now.rub(_last.lerp(at, i / float(steps)), WIPE)
		if name_now.ink() <= _full * SCRAPS:
			_finger = -1
			drawing.emit(false)
			finished.emit()
	else:
		name_now.go(at)
		_done.disabled = not name_now.is_written()
	_last = at
	_ink.queue_redraw()
