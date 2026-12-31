class_name Course
extends RefCounted
## The way through a place, seen from the side: what is solid, where it breaks off, and where the sun reaches a body.
## Written by art/*.py beside each model, so stone and rule can't drift apart.

const DEEP := -30.0

## Something solid that can move or give way.
class Block:
	extends RefCounted
	var box: Rect2
	var solid: bool = true
	func _init(at: Rect2, on: bool = true) -> void:
		box = at
		solid = on

var solids: Array[Rect2] = [] ## y upwards, from the foot of each block
var blocks: Array[Block] = []
var gaps: Array[Vector2] = []
## What stands only in the memory, and what stands only now.
var then: Array[Block] = []
var today: Array[Block] = []
var first: float
var last: float
var laid: Vector2 ## where the picture of the shade lies: its left end and its width
## A drifting shadow: its middle and half its width. No width, no shadow.
var cloud := Vector2.ZERO
## By night only the pools of light count: middle, half width, strength.
var night: bool = false
var pools: Array[Vector3] = []
var _sun: Array = []
var _step: float = 0.1


func _init(file: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	for s: Array in data["solids"]:
		solids.append(Rect2(s[0], s[1], s[2] - s[0], s[3] - s[1]))
	for e: Array in data.get("eras", []):
		var b := add(Rect2(e[0], e[1], e[2] - e[0], e[3] - e[1]), e[4] < 0.5)
		(then if e[4] > 0.5 else today).append(b)
	for g: Array in data.get("gaps", []):
		gaps.append(Vector2(g[0], g[1]))
	_sun = data["sun"]
	first = data["first"]
	last = data.get("last", 28.0)
	_step = data["step"]
	laid = Vector2(data.get("laid", [-14.0, 44.0])[0], data.get("laid", [-14.0, 44.0])[1])


func add(box: Rect2, on: bool = true) -> Block:
	var b := Block.new(box, on)
	blocks.append(b)
	return b


func _boxes() -> Array[Rect2]:
	var all := solids.duplicate()
	for b: Block in blocks:
		if b.solid:
			all.append(b.box)
	return all


func _over_gap(x: float) -> bool:
	for g: Vector2 in gaps:
		if x > g.x and x < g.y:
			return true
	return false


## The highest ground under a body's middle that it is not below.
func floor_at(x: float, y: float) -> float:
	var top := DEEP if y < -0.35 or _over_gap(x) else 0.0
	for s: Rect2 in _boxes():
		if x > s.position.x and x < s.end.x and s.end.y <= y + 0.06:
			top = maxf(top, s.end.y)
	return top


## Whether a body of this height would be inside stone here.
func is_blocked(x: float, y: float, tall: float, half: float) -> bool:
	for s: Rect2 in _boxes():
		if x + half > s.position.x and x - half < s.end.x and s.end.y > y + 0.06 and s.position.y < y + tall:
			return true
	if y < -0.1:
		for g: Vector2 in gaps:
			if x > g.x - 1.0 and x < g.y + 1.0 and (x - half < g.x or x + half > g.y):
				return true
	return false


## 0 in the shade, 1 in the sun.
func sun_at(x: float) -> float:
	if night:
		var light := 0.0
		for p: Vector3 in pools:
			light = maxf(light, p.z * smoothstep(p.y + 0.15, p.y - 0.15, absf(x - p.x)))
		return light
	var at := clampf((x - first) / _step, 0.0, _sun.size() - 1.001)
	var sun := lerpf(_sun[int(at)], _sun[int(at) + 1], at - int(at))
	return sun * (1.0 - smoothstep(cloud.y + 0.5, cloud.y, absf(x - cloud.x)) if cloud.y > 0.0 else 1.0)


## Sun as far as the drifting shadow goes, for things that hang in the open.
func open_at(x: float) -> float:
	if night:
		return sun_at(x)
	return 1.0 - smoothstep(cloud.y + 0.5, cloud.y, absf(x - cloud.x)) if cloud.y > 0.0 else 1.0
