class_name TraceData
extends RefCounted
## One trace: what to uncover, what it could mean, and which meaning is true.
## Loaded from assets/data/chapter_1.json.

var id: String
var title: String
var options: PackedStringArray
var correct: int
## The trace its chapter turns on: the sand comes away more slowly.
var slow: bool
## The marks that must be uncovered before it can be read, in patch units.
var marks: PackedVector2Array
## Notes pinned to the marks once it is read right: x, y, text.
var clues: Array
## What happened here, in plain words.
var truth: String
## What knowing it changes.
var gain: String
## For each wrong answer, the mark that speaks against it.
var against: PackedStringArray


static func from_dict(data: Dictionary) -> TraceData:
	var trace := TraceData.new()
	trace.id = data["id"]
	trace.title = data["title"]
	trace.options = PackedStringArray(data["options"])
	trace.correct = int(data["correct"])
	for mark: Array in data["marks"]:
		trace.marks.append(Vector2(mark[0], mark[1]))
	trace.slow = data.get("slow", false)
	trace.clues = data["clues"]
	trace.truth = data["truth"]
	trace.gain = data["gain"]
	trace.against = PackedStringArray(data["no"])
	return trace
