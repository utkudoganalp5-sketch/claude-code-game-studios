class_name Journal
extends ScrollContainer
## What the hero knows so far, chapter by chapter. Shown on the pause screen.

const CHAPTERS := "res://assets/data/chapter_%d.json"
const KNOWN := Color("ffe9c4")
const DIM := Color("9c8fa3")

@onready var _list: VBoxContainer = %JournalList


## Fills the page: the goal first, then this chapter's truths, then those of the chapters before.
func fill(save: SaveStore, goal: String) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_line("What to do now", 20, DIM)
	_line(goal, 25, Color("8fe0cf"))
	for number: int in range(save.chapter, 0, -1):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS % number))
		_line("")
		_line("%d: %s" % [number, data["title"]], 20, DIM)
		for entry: Dictionary in data["traces"]:
			if entry["id"] in save.truths:
				_line(entry["truth"], 21, KNOWN)
			elif save.readings.has(entry["id"]):
				_line("%s: you never found out what really happened." % entry["title"], 21, DIM)
			elif number < save.chapter:
				_line("Tracks you didn't read.", 21, DIM)
	scroll_vertical = 0


func _line(text: String, size: int = 12, tint: Color = KNOWN) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	_list.add_child(label)
