class_name Main
extends Node
## The game's root: title, chapter, trace reader, pause and the end card.

const CHAPTER := preload("res://src/chapters/chapter_1.tscn")
const MEMORY: Array[String] = [
	"Kerem seni görse tanımayacak.", "Kerem bir ses hatırlıyor. Kimin, bilmiyor.",
	"Kerem yüzünü hatırlıyor. Adını değil.", "Kerem seni hatırlıyor. Şimdilik.",
]

var save := SaveStore.new()
var chapter: Chapter

@onready var _backdrop: Backdrop = $Backdrop
@onready var _sounds: SoundBank = $Sounds
@onready var _world: Node2D = $World
@onready var _hud: Hud = %Hud
@onready var _touch: TouchControls = %Touch
@onready var _reader: TraceReader = %Reader
@onready var _title: Control = %Title
@onready var _pause: Control = %Pause
@onready var _end: Control = %End
@onready var _pause_button: Button = %PauseButton
@onready var _skip: Button = %Skip


func _enter_tree() -> void:
	InputActions.register()


func _ready() -> void:
	save.load_file()
	%Continue.visible = save.has_progress()
	%Continue.pressed.connect(start.bind(false))
	%NewGame.pressed.connect(start.bind(true))
	%Resume.pressed.connect(_set_paused.bind(false))
	%ToTitle.pressed.connect(_to_title)
	%Again.pressed.connect(_to_title)
	%Sound.pressed.connect(_toggle_sound)
	_pause_button.pressed.connect(_set_paused.bind(true))
	_skip.pressed.connect(func() -> void: chapter.cutscenes.skip())
	_reader.answered.connect(func(trace: TraceData, choice: int) -> void: chapter.answer(trace, choice))
	_reader.closed.connect(_show_play_ui.bind(true))
	_reader.sweeping.connect(func(on: bool) -> void: _sounds.set_loop(&"sand", -14.0 if on else -80.0))
	_show_title()


func _show_title() -> void:
	_title.visible = true
	_end.visible = false
	_pause.visible = false
	_pause_button.visible = false
	_touch.visible = false
	_skip.visible = false
	_hud.fade(0.0, 0.0)
	_hud.bars(false)
	_backdrop.mood = 0.0


## Begins the chapter, from the start or from the last checkpoint.
func start(fresh: bool) -> void:
	if fresh:
		save.clear()
		save.store()
	_title.visible = false
	_hud.fade(1.0, 0.0)
	chapter = CHAPTER.instantiate()
	chapter.setup(save, _sounds, _backdrop)
	_world.add_child(chapter)
	chapter.trace_near.connect(func(on: bool) -> void: _touch.trace_near = on)
	chapter.trace_wanted.connect(_on_trace_wanted)
	chapter.hint_wanted.connect(_hud.hint)
	chapter.died.connect(_on_died)
	chapter.finished.connect(_on_finished)
	chapter.player.health_changed.connect(func(now: int, full: int) -> void: _hud.wound(1.0 - now / float(full)))
	chapter.cutscenes.bars_wanted.connect(_on_bars)
	chapter.cutscenes.line_wanted.connect(_hud.say)
	chapter.cutscenes.fade_wanted.connect(_hud.fade)
	_pause_button.visible = true
	_touch.visible = true
	_sounds.set_loop(&"wind", -18.0)
	_sounds.set_loop(&"drone", -26.0)
	if save.checkpoint > 0:
		_hud.fade(0.0, 1.2)
	chapter.begin()


func _process(_delta: float) -> void:
	if chapter:
		_sounds.set_loop(&"wind", lerpf(lerpf(-19.0, -12.0, _backdrop.mood), -3.0, chapter.gust()))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and chapter and not _end.visible:
		_set_paused(not get_tree().paused)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and chapter and not _reader.visible and not _end.visible:
		_set_paused(true)


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	_pause.visible = on
	if on:
		_touch.release()


func _toggle_sound() -> void:
	var off := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, off)
	(%Sound as Button).text = "Ses: kapalı" if off else "Ses: açık"


func _on_trace_wanted(trace: TraceData) -> void:
	_show_play_ui(false)
	_reader.open(trace)


func _show_play_ui(on: bool) -> void:
	_hud.visible = on
	_touch.visible = on
	_pause_button.visible = on


func _on_bars(on: bool) -> void:
	_hud.bars(on)
	_touch.visible = not on
	_skip.visible = on


func _on_died() -> void:
	_hud.fade(1.0, 0.8)
	await get_tree().create_timer(1.1, false).timeout
	if chapter == null:
		return
	chapter.retry()
	_hud.fade(0.0, 0.6)


func _on_finished(right: int, total: int) -> void:
	_touch.visible = false
	_skip.visible = false
	_pause_button.visible = false
	_sounds.play(&"heart")
	(%Memory as Label).text = MEMORY[floori(float(right) / total * (MEMORY.size() - 1))]
	_end.visible = true
	save.clear()
	save.store()


func _to_title() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
