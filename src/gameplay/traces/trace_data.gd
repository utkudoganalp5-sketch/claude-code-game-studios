class_name TraceData
extends RefCounted
## One trace: what to uncover, what it could mean, and which meaning is true.
## Loaded from assets/data/chapter_1.json.

var id: String
var title: String
var options: PackedStringArray
## Instead of options: the marks in the order they were made. What lies on top came later.
var order: PackedVector2Array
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
	trace.options = PackedStringArray(data.get("options", []))
	trace.correct = int(data.get("correct", 0))
	for mark: Array in data.get("order", []):
		trace.order.append(Vector2(mark[0], mark[1]))
	for mark: Array in data["marks"]:
		trace.marks.append(Vector2(mark[0], mark[1]))
	trace.slow = data.get("slow", false)
	trace.clues = data["clues"]
	trace.truth = data["truth"]
	trace.gain = data["gain"]
	trace.against = PackedStringArray(data["no"])
	return trace


## What putting the marks in this order means: the right answer, or the first two that are the
## wrong way round, 1 for the first pair. picked holds places in order.
func judge(picked: Array[int]) -> int:
	for i: int in order.size() - 1:
		if picked.find(i) > picked.find(i + 1):
			return i + 1
	return correct
