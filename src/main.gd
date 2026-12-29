class_name Main
extends Node
## The game's root: title, chapters, trace reader, pause and the end card.

const CHAPTERS: Array[PackedScene] = [preload("res://src/chapters/chapter_1.tscn"), preload("res://src/chapters/chapter_2.tscn"), preload("res://src/chapters/chapter_3.tscn"), preload("res://src/chapters/chapter_4.tscn"), preload("res://src/chapters/chapter_5.tscn"), preload("res://src/chapters/chapter_6.tscn")]
const NAMES: Array[String] = ["One", "Two", "Three", "Four", "Five", "Six"]
## What the last card says: the ending's name and a parting word.
const ENDINGS: Dictionary[String, Array] = {
	"give": ["One Shadow", "He remembers everything. Except you."],
	"stay": ["Every Evening", "He remembers nothing. So you tell him."],
	"all": ["Before the Wind", "Somebody read every track. Even his."],
}
## What stands under the title once the story has ended, by the ending seen last.
const HOME: Dictionary[String, String] = {
	"give": "He still reads your tracks, every evening.",
	"stay": "Every evening, you tell him about two brothers.",
	"all": "The sand remembers you both.",
}
const FIRST_LINE := "Your brother is gone. The sand still remembers him."
const UNREAD := "The footprints mark tracks you have not understood yet."
const DATA := "res://assets/data/chapter_%d.json"
const UNREAD_INK := Color("ffd27a")
const NEW_GAME := "New game"
const SOUND_LINE := "For three days, you burned with fever."
const MEMORY: Array[String] = [
	"If Eli saw you now, he wouldn't know you.", "Eli remembers a voice. He can't say whose.",
	"Eli remembers your face. Not your name.", "Eli remembers you. For now.",
]

var save := SaveStore.new()
var chapter: Chapter
## The hint that was spoken last.
var _last_hint: String = ""
var _page_hidden: JavaScriptObject # kept, or the page could not call it

@onready var _backdrop: Backdrop = $Backdrop
@onready var _sounds: SoundBank = $Sounds
@onready var _world: Node2D = $World
@onready var _stage: TitleStage = $TitleStage
@onready var _hud: Hud = %Hud
@onready var _touch: TouchControls = %Touch
@onready var _reader: TraceReader = %Reader
@onready var _name_sand: NameSand = %NameSand
@onready var _farewell: Farewell = %Farewell
@onready var _title: Control = %Title
@onready var _pause: Control = %Pause
@onready var _end: Control = %End
@onready var _pause_button: Button = %PauseButton
@onready var _skip: Button = %Skip


func _enter_tree() -> void:
	InputActions.register()


func _ready() -> void:
	save.load_file()
	AudioServer.set_bus_mute(0, save.muted)
	_show_sound()
	_watch_page()
	%Continue.pressed.connect(start.bind(false))
	%NewGame.pressed.connect(_new_game)
	%Chapters.pressed.connect(_show_chapters.bind(true))
	%ChaptersBack.pressed.connect(_show_chapters.bind(false))
	for number: int in range(1, CHAPTERS.size() + 1):
		(get_node("%%Chapter%d" % number) as Button).pressed.connect(start_chapter.bind(number))
	%NextChapter.pressed.connect(_to_next)
	%SoundTest.pressed.connect(_test_sound)
	%Resume.pressed.connect(_set_paused.bind(false))
	%ToTitle.pressed.connect(_to_title)
	%Again.pressed.connect(_to_title)
	%Sound.pressed.connect(_toggle_sound)
	_pause_button.pressed.connect(_set_paused.bind(true))
	_skip.pressed.connect(func() -> void:
		if _farewell.playing:
			_farewell.skip()
		else:
			chapter.cutscenes.skip())
	_reader.answered.connect(func(trace: TraceData, choice: int) -> void: chapter.answer(trace, choice))
	_reader.believed.connect(func(trace: TraceData, choice: int) -> void: chapter.believe(trace, choice))
	_reader.picked.connect(func() -> void: _sounds.play(&"soft_step"))
	_reader.closed.connect(_show_play_ui.bind(true))
	_reader.blown.connect(func() -> void: _sounds.play(&"gust", -6.0))
	for sand: Signal in [_reader.sweeping, _name_sand.drawing]:
		sand.connect(func(on: bool) -> void: _sounds.set_loop(&"sand", -13.0 if on else SoundBank.SILENT))
	_name_sand.blown.connect(func() -> void: _sounds.play(&"gust", -3.0))
	_name_sand.asked.connect(func(text: String) -> void:
		_skip.visible = false
		_sounds.speak(text))
	_show_title()


## A first visit offers one way in, the beginning. The chapter list comes up after the first, with the rest locked.
func _show_title() -> void:
	%Continue.visible = save.has_progress()
	(%NewGame as Button).text = NEW_GAME if save.has_progress() else "Begin"
	%Chapters.visible = save.reached > 1
	var alone := save.reached < 2 # in its row
	(%SoundTest as Button).offset_left = -92.0 if alone else 5.0
	(%SoundTest as Button).offset_right = 92.0 if alone else 190.0
	for number: int in range(1, CHAPTERS.size() + 1):
		_lock_chapter(number, number > save.reached)
	_show_chapters(false)
	_stage.show_story("" if save.endings.is_empty() else save.endings.back())
	_stage.show_keepsakes(save.keepsakes)
	_stage.show_name(save.written if "all" in save.endings else [])
	_title.visible = true
	_end.visible = false
	_pause.visible = false
	_pause_button.visible = false
	_touch.visible = false
	_skip.visible = false
	_hud.fade(0.0, 0.0)
	_hud.bars(false)
	_backdrop.mood = 0.0
	_backdrop.night = 0.0
	_backdrop.deep = 0.0
	_backdrop.buried = 0.0
	_sounds.set_loop(&"wind", -12.0)
	_sounds.set_loop(&"music_calm", -12.0)


## A chapter not reached yet shows its number and a padlock; its name would give the story away.
func _lock_chapter(number: int, locked: bool) -> void:
	var button := get_node("%%Chapter%d" % number) as Button
	if not button.has_meta(&"name"):
		button.set_meta(&"name", button.text)
		button.draw.connect(func() -> void:
			if button.disabled:
				Padlock.paint(button, button.size * Vector2(0.5, 0.5) + Vector2(20.0, 0.0))
			elif not save.endings.is_empty():
				UnreadTracks.paint(button, Vector2(button.size.x * 0.5, button.size.y - 10.0), UnreadTracks.left_in(save, number), UNREAD_INK))
	button.visible = true
	button.disabled = locked
	button.modulate.a = 0.5 if locked else 1.0
	button.text = "%d       " % number if locked else button.get_meta(&"name")
	button.queue_redraw()


func _show_chapters(on: bool) -> void:
	(%NewGame as Button).text = NEW_GAME if save.has_progress() else "Begin"
	var line := FIRST_LINE if save.endings.is_empty() else HOME[save.endings.back()]
	if on and not save.endings.is_empty() and range(1, CHAPTERS.size() + 1).any(func(n: int) -> bool: return UnreadTracks.left_in(save, n) > 0):
		line = UNREAD
	(%Sub as Label).text = line
	%Menu.visible = not on
	%ChapterList.visible = on


## Starting over forgets every track read, so with progress it takes a second tap.
func _new_game() -> void:
	var button := %NewGame as Button
	if save.has_progress() and button.text == NEW_GAME:
		button.text = "Start over? Tap again"
		return
	start(true)


## Begins the chapter, from the start or from the last checkpoint.
func start(fresh: bool) -> void:
	if fresh:
		save.clear()
		save.store()
	_sounds.hush()
	_title.visible = false
	if is_instance_valid(_stage): # its ground and camera must not meet the chapter's
		_stage.free()
	_hud.fade(1.0, 0.0)
	chapter = CHAPTERS[clampi(save.chapter, 1, CHAPTERS.size()) - 1].instantiate()
	chapter.setup(save, _sounds, _backdrop)
	_world.add_child(chapter)
	chapter.trace_near.connect(func(on: bool) -> void: _touch.trace_near = on)
	chapter.trace_wanted.connect(_on_trace_wanted)
	chapter.hint_wanted.connect(_on_hint)
	chapter.died.connect(_on_died)
	chapter.finished.connect(_on_finished)
	chapter.ended.connect(_on_ended)
	chapter.player.health_changed.connect(func(now: int, full: int) -> void: _hud.wound(1.0 - now / float(full)))
	chapter.cutscenes.bars_wanted.connect(_on_bars)
	chapter.cutscenes.line_wanted.connect(_hud.say)
	chapter.cutscenes.speaker_wanted.connect(_hud.speaker)
	chapter.cutscenes.fade_wanted.connect(_hud.fade)
	chapter.cutscenes.memory_wanted.connect(_hud.memory)
	chapter.cutscenes.card_wanted.connect(_hud.card)
	chapter.cutscenes.name_sand = func(mode: String, seconds: float) -> void:
		await _name_sand.run(mode, save, seconds)
		_skip.visible = chapter != null and chapter.cutscenes.playing
	chapter.goal_changed.connect(_hud.goal)
	_pause_button.visible = true
	_touch.visible = true
	if save.checkpoint > 0:
		_hud.fade(0.0, 1.2)
	chapter.begin()


## Starts one chapter from its beginning. What was read in the others is kept.
## This one is read afresh, so it can end otherwise.
func start_chapter(number: int) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA % number))
	save.forget((data["traces"] as Array).map(func(entry: Dictionary) -> String: return entry["id"]))
	save.begin_chapter(number)
	save.store()
	start(false)


func _to_next() -> void:
	_end.visible = false
	if chapter:
		_clear_chapter()
	start(false)


func _clear_chapter() -> void:
	chapter.queue_free()
	_world.remove_child(chapter)
	chapter = null


func _test_sound() -> void:
	if save.muted: # asking to hear it means wanting it on
		_toggle_sound()
	_sounds.play(&"chime", -9.0)
	_sounds.speak(SOUND_LINE)
	(%Sub as Label).text = "Can't hear it? Turn the volume up and silent mode off."


func _process(delta: float) -> void:
	if chapter == null:
		_hud.haze(0.0, 0.0, Color(1.0, 0.78, 0.5), delta)
		return
	var gust := chapter.gust()
	var mood := _backdrop.mood
	_sounds.set_loop(&"wind", lerpf(-10.0, -7.0, mood) if chapter.night < 0.5 and chapter.deep < 0.5 else -16.0 if chapter.deep < 0.5 else -24.0)
	_sounds.set_loop(&"night", -8.0 if chapter.night > 0.5 and chapter.deep < 0.5 else SoundBank.SILENT)
	_sounds.set_loop(&"deep", -8.0 if chapter.night > 0.5 and chapter.deep > 0.5 else SoundBank.SILENT)
	_sounds.set_loop(&"village", -10.0 if chapter.night < 0.5 and chapter.deep > 0.5 else SoundBank.SILENT)
	_sounds.set_loop(&"storm", maxf(lerpf(-34.0, -15.0, mood), lerpf(-34.0, -1.0, gust)) if maxf(mood, gust) > 0.05 and (chapter.night < 0.5 or gust > 0.05) else SoundBank.SILENT)
	_sounds.set_loop(&"fire", chapter.fire_db())
	var hunted := chapter.is_hunted()
	var score := chapter.cutscenes.score
	for piece: StringName in [&"theme", &"theme_full", &"dark"]:
		_sounds.set_loop(piece, -7.0 if piece == score else SoundBank.SILENT)
	_sounds.set_loop(&"music_danger", -8.0 if hunted and score.is_empty() else SoundBank.SILENT)
	_sounds.set_loop(&"music_calm", (-24.0 if hunted else -11.0) if chapter.night < 0.5 and score.is_empty() else SoundBank.SILENT)
	_sounds.set_loop(&"music_night", (-24.0 if hunted else -11.0) if chapter.night > 0.5 and score.is_empty() else SoundBank.SILENT)
	_hud.haze(clampf(0.04 + 0.16 * mood + 0.55 * gust, 0.0, 0.8), chapter.camera.global_position.x * chapter.camera.zoom.x, Color(1.0, 0.78, 0.5).lerp(Color(0.6, 0.7, 0.95).lerp(Color(0.5, 0.8, 0.8), chapter.deep), chapter.night).lerp(Color(0.9, 0.8, 0.66), chapter.buried), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _can_pause():
		_set_paused(not get_tree().paused)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_on_left()


func _can_pause() -> bool:
	return chapter != null and not _end.visible and not _reader.visible


## The player went elsewhere: another app, or another page of the browser.
func _on_left() -> void:
	if is_node_ready() and _can_pause():
		_set_paused(true)


func _watch_page() -> void:
	if OS.has_feature("web"):
		_page_hidden = JavaScriptBridge.create_callback(func(_args: Array) -> void: _on_left())
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _page_hidden)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _page_hidden)


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	_pause.visible = on
	_sounds.hold_speech(on)
	if on:
		_touch.release()
		(%PauseGoal as Label).text = chapter.goal()
		(%Keepsakes as KeepsakeRow).show_found(save.keepsakes)


func _toggle_sound() -> void:
	var off := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, off)
	save.muted = off
	save.store()
	_show_sound()


func _show_sound() -> void:
	(%Sound as Button).text = "Sound: off" if save.muted else "Sound: on"


## The narrator says it as well, unless somebody else is speaking. A new hint cuts an old one short.
func _on_hint(text: String) -> void:
	var length := 0.0
	if not _sounds.is_speaking() or _sounds.line == _last_hint:
		length = _sounds.speak(text)
		_last_hint = text
	_hud.hint(text, maxf(5.0, length + 1.5))


func _on_trace_wanted(trace: TraceData) -> void:
	_show_play_ui(false)
	_reader.open(trace, save, chapter.trace_ids())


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
	(%EndRow as MemoryRow).visible = true
	(%EndRow as MemoryRow).show_count(right, total)
	(%EndName as Label).text = "End of Chapter %s" % NAMES[save.chapter - 1]
	_end.visible = true
	var next := save.chapter < CHAPTERS.size()
	(%NextChapter as Button).visible = next
	if next:
		(%NextChapter as Button).text = "Chapter %s" % NAMES[save.chapter]
	save.begin_chapter(save.chapter + 1 if next else save.chapter)
	save.store()


## The farewell, then the last card. The save stays before the choice, so another ending is a short walk away.
func _on_ended(ending: String) -> void:
	_touch.visible = false
	_skip.visible = false
	_pause_button.visible = false
	save.see_ending(ending)
	save.store()
	if chapter:
		_clear_chapter()
	_hud.fade(0.0, 0.0)
	_hud.goal("")
	_hud.bars(false)
	_hud.say("", 0.0)
	_skip.visible = true
	await _farewell.run(ending, _world, _backdrop, _sounds)
	_skip.visible = false
	_hud.fade(1.0, 0.0)
	(%EndRow as MemoryRow).visible = false
	(%EndName as Label).text = "The End: %s" % ENDINGS[ending][0]
	(%Memory as Label).text = "%s\n%s" % [ENDINGS[ending][1], UnreadTracks.parting(save, ENDINGS.keys())]
	(%NextChapter as Button).visible = true
	(%NextChapter as Button).text = "Back to the choice"
	_end.visible = true


func _to_title() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
