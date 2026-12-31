class_name SandPage
extends Node3D
## A patch of the real sand that a finger writes on. The strokes are grooves, like footprints, and the wind fills them.
## Usage: await page.written; await page.blow()

signal written

const SAVE := "user://name.cfg"
## Metres for one unit of SandName's patch.
const SCALE := 0.0031
const WIDE := 0.034
## What the robot writes.
const SAM: Array = [
	[262, 128, 232, 108, 196, 112, 180, 138, 200, 166, 240, 186, 256, 216, 238, 250, 200, 258, 168, 240],
	[318, 258, 344, 184, 368, 110, 394, 184, 420, 258], [334, 212, 402, 212],
	[478, 258, 486, 184, 494, 110, 530, 194, 566, 110, 574, 184, 582, 258]]

var name_now := SandName.new()
var _camp: Camp3D
var _story: Story
var _middle: float
var _finger: int = -1
var _last: Vector2
var _open: bool = false


func _init(story: Story, middle: float) -> void:
	_story = story
	_camp = story.camp
	_middle = middle


func open() -> void:
	_open = true
	_camp.glow_prints(1.0, 0.8)
	_story.screen.ask("Write your name in the sand", "Use your finger, before the wind comes.", ["Smooth it out", "Done"])
	_story.screen.chosen.connect(_chosen)
	_story.screen.choices[1].disabled = true
	if _story.pilot:
		_robot()


func is_open() -> bool:
	return _open


func _chosen(which: int) -> void:
	if not _open:
		return
	if which == 0:
		name_now = SandName.new()
		_finger = -1
		_camp.smooth_prints(_corner().x - 0.2, _corner().x + SandName.PATCH.x * SCALE + 0.2)
		_story.sounds.cue(&"soft")
		_story.screen.choices[1].disabled = true
	elif name_now.is_written():
		_open = false
		_story.screen.close_reading()
		if _story.pilot == null: # the robot's name is not the player's
			var file := ConfigFile.new()
			file.set_value("name", "strokes", name_now.to_data())
			file.save(SAVE)
		written.emit()


## The wind goes over it from the right, and nothing is left behind it.
func blow() -> void:
	_story.sounds.cue(&"gust")
	var from := _middle + 2.6
	var to := _middle - 5.0
	var front := from
	var next := from
	while front > to:
		await get_tree().physics_frame
		front -= 2.3 * get_physics_process_delta_time()
		_camp.blow_prints(front)
		if front < next:
			next -= 0.32
			_camp.puff(Vector3(front, 0.0, randf_range(-0.4, 0.6)), 1.0)
	_camp.smooth_prints(-INF, INF)
	_camp.blow_prints(INF)
	_camp.glow_prints(0.0, 0.1)


func _corner() -> Vector2:
	return Vector2(_middle - SandName.PATCH.x * SCALE * 0.5, -0.62)


## Where on the patch a point of the picture lies.
func _on_patch(at: Vector2) -> Vector2:
	var eye := get_viewport().get_camera_3d()
	var from := eye.project_ray_origin(at)
	var way := eye.project_ray_normal(at)
	if way.y > -0.01:
		return Vector2(-1, -1)
	var hit := from + way * ((0.02 - from.y) / way.y)
	return (Vector2(hit.x, hit.z) - _corner()) / SCALE


func _input(event: InputEvent) -> void:
	if not _open or _story.pilot:
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == _finger:
		_draw(_on_patch(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_press(99, event.position, event.pressed)
	elif event is InputEventMouseMotion and _finger == 99:
		_draw(_on_patch(event.position))


func _press(index: int, at: Vector2, down: bool) -> void:
	if down and _finger < 0:
		var there := _on_patch(at)
		if Rect2(Vector2.ZERO, SandName.PATCH).has_point(there) and not _story.screen.is_on_choice(at):
			_finger = index
			_begin(there)
	elif not down and index == _finger:
		_finger = -1


func _begin(there: Vector2) -> void:
	name_now.start(there)
	_last = there
	_groove(there, there)
	_story.sounds.cue(&"soft")


func _draw(there: Vector2) -> void:
	there = there.clamp(Vector2.ZERO, SandName.PATCH)
	if there.distance_to(_last) < SandName.STEP or name_now.points() >= SandName.MOST_POINTS:
		return
	name_now.go(there)
	_groove(_last, there)
	_last = there
	_story.screen.choices[1].disabled = not name_now.is_written()


func _groove(from: Vector2, to: Vector2) -> void:
	_camp.engrave(_corner() + from * SCALE, _corner() + to * SCALE, WIDE)


## Writes by itself; stops when somebody takes over.
func _robot() -> void:
	await get_tree().create_timer(1.6, false, true).timeout
	for flat: Array in SAM:
		var line := SandName.from_data([flat]).strokes[0]
		if _story.pilot == null:
			return
		_begin(line[0])
		for i: int in range(1, line.size()):
			var parts := maxi(1, ceili(line[i - 1].distance_to(line[i]) / 9.0))
			for k: int in parts:
				await get_tree().physics_frame
				if _story.pilot == null:
					return
				_draw(line[i - 1].lerp(line[i], (k + 1.0) / parts))
		await get_tree().create_timer(0.25, false, true).timeout
	await get_tree().create_timer(1.0, false, true).timeout
	if _story.pilot:
		_chosen(1)
