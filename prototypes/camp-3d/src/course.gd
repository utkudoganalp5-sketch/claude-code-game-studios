class_name Course
extends RefCounted
## The way through the scene, seen from the side: what is solid, and where the sun reaches a body.
## Written by art/camp.py beside the model, so stone and rule can't drift apart.

var solids: Array[Rect2] = [] ## y upwards, from the foot of each block
var _sun: Array = []
var _first: float = 0.0
var _step: float = 0.1


func _init(file: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	for s: Array in data["solids"]:
		solids.append(Rect2(s[0], s[1], s[2] - s[0], s[3] - s[1]))
	_sun = data["sun"]
	_first = data["first"]
	_step = data["step"]


## The highest ground under a body's middle that it is not below.
func floor_at(x: float, y: float) -> float:
	var top := 0.0
	for s: Rect2 in solids:
		if x > s.position.x and x < s.end.x and s.end.y <= y + 0.06:
			top = maxf(top, s.end.y)
	return top


## Whether a body of this height would be inside stone here.
func is_blocked(x: float, y: float, tall: float, half: float) -> bool:
	for s: Rect2 in solids:
		if x + half > s.position.x and x - half < s.end.x and s.end.y > y + 0.06 and s.position.y < y + tall:
			return true
	return false


## 0 in the shade, 1 in the sun.
func sun_at(x: float) -> float:
	var at := clampf((x - _first) / _step, 0.0, _sun.size() - 1.001)
	return lerpf(_sun[int(at)], _sun[int(at) + 1], at - int(at))
