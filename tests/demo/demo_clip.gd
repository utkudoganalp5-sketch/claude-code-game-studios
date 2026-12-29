class_name DemoClip
extends SceneTree
## Base of the clips that show the user what a change does: starts a chapter at a checkpoint, plays
## it through the player's own input actions and captions it. tests/demo/record.sh films it.

const CAPTION_SIZE := 30

var main: Main
var hero: Player
var _caption: Label


## Opens the game there; what is filmed begins with action().
func open(chapter: int, checkpoint: int, at: Vector2) -> void:
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.save = SaveStore.new("user://demo_%d.json" % OS.get_process_id())
	root.add_child(main)
	await wait(0.2)
	main.save.begin_chapter(chapter)
	main.save.checkpoint = checkpoint
	main.start(false)
	for aside: Dictionary in main.chapter.data.get("barks", []): # the captions have the floor
		main.chapter._seen[aside["text"]] = true
	await wait(1.0)
	hero = main.chapter.player
	hero.revive(at)
	main.chapter.camera.snap()
	var layer := CanvasLayer.new()
	layer.layer = 100
	_caption = Label.new()
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -96.0
	_caption.offset_bottom = -34.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override(&"font_size", CAPTION_SIZE)
	_caption.add_theme_constant_override(&"outline_size", 12)
	_caption.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_caption)
	root.add_child(layer)


## Marks where the film starts, for the cut.
func action() -> void:
	print("ACTION %d" % Engine.get_process_frames())


## The speed of the world, so that an instant can be seen.
func slow(share: float) -> void:
	Engine.time_scale = share


func say(text: String) -> void:
	_caption.text = text


func wait(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await physics_frame


## Holds the stick until the test is true, or the time is up.
func go(way: float, until: Callable, limit: float = 6.0) -> void:
	press(way)
	for i: int in int(limit * 60.0):
		if until.call():
			break
		await physics_frame
	press(0.0)


func press(way: float) -> void:
	Input.action_press(&"move_right", way) if way > 0.0 else Input.action_release(&"move_right")
	Input.action_press(&"move_left", -way) if way < 0.0 else Input.action_release(&"move_left")


func tap(id: StringName) -> void:
	Input.action_press(id)
	await wait(0.05)
	Input.action_release(id)


func done() -> void:
	await wait(1.5)
	print("CUT %d" % Engine.get_process_frames())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save.path))
	quit()
