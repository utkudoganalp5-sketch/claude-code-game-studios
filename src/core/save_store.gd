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
## The traces whose truth the player has found, on the first try or a later one.
var truths: Array[String] = []
## The ways the story has ended for this player, the latest one last. A new game keeps them.
var endings: Array[String] = []
## The furthest chapter played to, which the title offers again. A new game keeps it.
var reached: int = 1
## The carved animals dug out so far. A new game keeps them.
var keepsakes: Array[String] = []
var muted: bool = false
## The player's name as their finger wrote it (see SandName). A new game keeps it until they write another.
var written: Array = []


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
	truths = []


## Puts the player at the start of a chapter. What was read before is kept.
func begin_chapter(number: int) -> void:
	chapter = number
	checkpoint = 0
	reached = maxi(reached, number)


## Forgets how these traces were read, so a chapter played again can end otherwise. What was
## found out about them stays known.
func forget(ids: Array) -> void:
	for id: String in ids:
		readings.erase(id)


static func _words(stored: Variant) -> Array:
	return (stored as Array).map(func(id: Variant) -> String: return str(id)) if stored is Array else []


func to_dict() -> Dictionary:
	return {"version": VERSION, "chapter": chapter, "checkpoint": checkpoint, "readings": readings.duplicate(), "truths": truths.duplicate(), "endings": endings.duplicate(), "reached": reached, "keepsakes": keepsakes.duplicate(), "muted": muted, "written": written.duplicate(true)}


## Reads a dictionary made by to_dict(). Anything malformed leaves a clean save.
func from_dict(data: Variant) -> void:
	clear()
	if data is not Dictionary or int(data.get("version", 0)) not in [VERSION, ONE_CHAPTER_VERSION]:
		return
	chapter = maxi(1, int(data.get("chapter", 1)))
	reached = maxi(1, int(data.get("reached", 1)))
	checkpoint = maxi(0, int(data.get("checkpoint", 0)))
	var stored: Variant = data.get("readings", {})
	if stored is Dictionary:
		for id: Variant in stored:
			readings[String(id)] = bool(stored[id])
	endings.assign(_words(data.get("endings")))
	keepsakes.assign(_words(data.get("keepsakes")).filter(func(id: String) -> bool: return id in Keepsake.ALL))
	written = SandName.from_data(data.get("written")).to_data()
	muted = data.get("muted") is bool and data["muted"]
	var found: Variant = data.get("truths", [])
	if found is Array and not found.is_empty():
		for id: Variant in found:
			learn(String(id))
	else: # a save from before the journal
		for id: String in readings:
			if readings[id]:
				learn(id)


## Notes how the story ended this time.
func see_ending(ending: String) -> void:
	endings.erase(ending)
	endings.append(ending)


## Notes that the truth of a trace is known.
func learn(id: String) -> void:
	if id not in truths:
		truths.append(id)


## How many of these traces were read right the first time: what Eli still remembers.
func kept(ids: Array) -> int:
	return ids.reduce(func(sum: int, id: String) -> int: return sum + int(readings.get(id, false)), 0)


func store() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Save not written: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(to_dict()))


func load_file() -> void:
	if FileAccess.file_exists(path):
		from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
