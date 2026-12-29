class_name UnreadTracks
extends RefCounted
## Which tracks of the story the player has not understood yet, and what the last card says of them.
## The way to the third ending is only ever hinted at: by this line, and by footprints on the chapter list.

const DATA := "res://assets/data/chapter_%d.json"
const CHAPTERS := 6
const SECRET := "all"

const MANY := "The sand still holds tracks you never understood."
const ONE_SET := "One last set of tracks is still unread."
const ANOTHER := "There was another way to answer him."
const DONE := "You have seen every ending. Thank you for reading."

static var _ids: Dictionary[int, Array] = {}


## A chapter's trace ids. The last tracks, which open only at the choice, are not among them.
static func ids(chapter: int) -> Array:
	if not _ids.has(chapter):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA % chapter))
		_ids[chapter] = (data["traces"] as Array).map(func(entry: Dictionary) -> String: return entry["id"]).filter(func(id: String) -> bool: return id not in ChapterWind.LAST)
	return _ids[chapter]


## Whether enough is known for the last tracks to open.
static func can_read_last(save: SaveStore) -> bool:
	return save.truths.filter(func(id: String) -> bool: return id not in ChapterWind.LAST).size() >= ChapterWind.ENOUGH


## How many tracks of a chapter are still a riddle. The last chapter counts the last set once it can be read.
static func left_in(save: SaveStore, chapter: int) -> int:
	var left := ids(chapter).filter(func(id: String) -> bool: return id not in save.truths).size()
	if chapter == CHAPTERS and SECRET not in save.endings and can_read_last(save):
		left += 1
	return left


## The parting line under an ending. all_endings: every ending there is.
static func parting(save: SaveStore, all_endings: Array) -> String:
	if SECRET not in save.endings:
		return ONE_SET if can_read_last(save) else MANY
	return DONE if all_endings.all(func(ending: String) -> bool: return ending in save.endings) else ANOTHER


## A line of small footprints, one for each track, centred on a point.
static func paint(on: CanvasItem, at: Vector2, count: int, color: Color) -> void:
	for i: int in count:
		var foot := at + Vector2((i - (count - 1) * 0.5) * 24.0, 2.6 if i % 2 else -2.6)
		on.draw_set_transform(foot, 0.0, Vector2(1.0, 0.55))
		on.draw_circle(Vector2(3.0, 0.0), 6.4, color, true, -1.0, true)
		on.draw_circle(Vector2(-6.2, 0.0), 4.2, color, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
