class_name SaveStore
extends RefCounted
## The player's progress: the checkpoint and how each trace was read. Kept as JSON in user://.
## Usage: var save := SaveStore.new(); save.load_file(); save.checkpoint = 2; save.store()

## Raise it when checkpoints move: an older save then starts afresh instead of landing wrong.
const VERSION := 3
## A save from before there were chapters; its checkpoints still hold for chapter 1.
const ONE_CHAPTER_VERSION := 2

var path: String
var chapter: int = 1
var checkpoint: int = 0
## Trace id -> true when read right, false when read wrong. A trace never read is absent.
var readings: Dictionary = {}


func _init(file_path: String = "user://save.json") -> void:
	path = file_path


## True when there is progress to continue.
func has_progress() -> bool:
	return checkpoint > 0 or chapter > 1


## Forgets everything, in memory only; call store() to write it.
func clear() -> void:
	chapter = 1
	checkpoint = 0
	readings = {}


## Puts the player at the start of a chapter. What was read before is kept.
func begin_chapter(number: int) -> void:
	chapter = number
	checkpoint = 0


func to_dict() -> Dictionary:
	return {"version": VERSION, "chapter": chapter, "checkpoint": checkpoint, "readings": readings.duplicate()}


## Reads a dictionary made by to_dict(). Anything malformed leaves a clean save.
func from_dict(data: Variant) -> void:
	clear()
	if data is not Dictionary or int(data.get("version", 0)) not in [VERSION, ONE_CHAPTER_VERSION]:
		return
	chapter = maxi(1, int(data.get("chapter", 1)))
	checkpoint = maxi(0, int(data.get("checkpoint", 0)))
	var stored: Variant = data.get("readings", {})
	if stored is Dictionary:
		for id: Variant in stored:
			readings[String(id)] = bool(stored[id])


func store() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Save not written: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(to_dict()))


func load_file() -> void:
	if FileAccess.file_exists(path):
		from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
