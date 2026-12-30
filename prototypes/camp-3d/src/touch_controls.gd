class_name TouchControls
extends Control
## Two thumbs: a stick wherever the left thumb lands, four buttons under the right one.
## It only presses input actions, so the game never knows a finger from a key.

const STICK := 78.0
## Action, distance from the bottom right corner, radius.
const BUTTONS: Array[Array] = [
	[&"jump", Vector2(112, 104), 62.0], [&"attack", Vector2(252, 92), 52.0],
	[&"roll", Vector2(132, 244), 48.0], [&"interact", Vector2(278, 214), 50.0],
]
const PALE := Color(1.0, 0.93, 0.8)

var trace_near: bool = false:
	set(value):
		trace_near = value
		if not value: # its button is gone, so nothing may stay pressed
			Input.action_release(&"interact")
			for finger: int in _held.keys().filter(func(f: int) -> bool: return _held[f] == &"interact"):
				_held.erase(finger)
		queue_redraw()

var _stick_finger: int = -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _held: Dictionary[int, StringName] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	visibility_changed.connect(release)


func _process(_delta: float) -> void:
	if _stick_finger < 0: # keys and the robot move the picture of the stick too
		_knob = Vector2(Input.get_axis(&"move_left", &"move_right") * STICK, 0.0)
	queue_redraw()


## Lets go of everything, when a menu or a cutscene takes over.
func release() -> void:
	_stick_finger = -1
	_knob = Vector2.ZERO
	_held.clear()
	for action: StringName in [&"move_left", &"move_right", &"jump", &"attack", &"roll", &"interact"]:
		Input.action_release(action)
	queue_redraw()


func _centre(button: Array) -> Vector2:
	return size - (button[1] as Vector2)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_push(event.position)


func _down(finger: int, at: Vector2) -> void:
	if at.x < size.x * 0.45 and _stick_finger < 0 and at.y > 90.0:
		_stick_finger = finger
		_origin = at
		_push(at)
		return
	var best: StringName = &""
	var near := INF
	for button: Array in BUTTONS:
		var gap := at.distance_to(_centre(button))
		if gap < float(button[2]) * 1.3 and gap < near and (button[0] != &"interact" or trace_near):
			near = gap
			best = button[0]
	if best != &"":
		_held[finger] = best
		Input.action_press(best)
		queue_redraw()


func _up(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_knob = Vector2.ZERO
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
	elif _held.has(finger):
		Input.action_release(_held[finger])
		_held.erase(finger)
	queue_redraw()


func _push(at: Vector2) -> void:
	_knob = (at - _origin).limit_length(STICK)
	var x := _knob.x / STICK
	Input.action_press(&"move_right", maxf(0.0, x)) if x > 0.12 else Input.action_release(&"move_right")
	Input.action_press(&"move_left", maxf(0.0, -x)) if x < -0.12 else Input.action_release(&"move_left")
	queue_redraw()


func _draw() -> void:
	var rest := Vector2(170, size.y - 150)
	var base := _origin if _stick_finger >= 0 else rest
	draw_circle(base, STICK, Color(PALE, 0.07))
	draw_arc(base, STICK, 0, TAU, 48, Color(PALE, 0.3), 2.5, true)
	draw_circle(base + _knob, 32.0, Color(PALE, 0.5 if _stick_finger >= 0 else 0.22))
	for button: Array in BUTTONS:
		if button[0] == &"interact" and not trace_near:
			continue
		var at := _centre(button)
		var down := Input.is_action_pressed(button[0])
		var radius: float = button[2]
		draw_circle(at, radius, Color(0.07, 0.05, 0.11, 0.38 if not down else 0.1))
		if down:
			draw_circle(at, radius, Color(PALE, 0.35))
		draw_arc(at, radius, 0, TAU, 48, Color(PALE, 0.55), 2.5, true)
		_icon(button[0], at, Color(PALE, 0.9))


func _icon(action: StringName, at: Vector2, ink: Color) -> void:
	match action:
		&"jump":
			draw_polyline([at + Vector2(-18, 4), at + Vector2(0, -15), at + Vector2(18, 4)], ink, 5.0, true)
			draw_line(at + Vector2(0, -12), at + Vector2(0, 20), ink, 5.0, true)
		&"attack":
			draw_line(at + Vector2(-17, 17), at + Vector2(10, -10), ink, 5.0, true)
			draw_arc(at + Vector2(12, -7), 8.0, -3.6, 0.9, 14, ink, 4.0, true)
		&"roll":
			draw_arc(at, 15.0, -2.4, 2.4, 24, ink, 4.5, true)
			draw_colored_polygon([at + Vector2(-19, 13), at + Vector2(-2, 6), at + Vector2(-6, 21)], ink)
		&"interact":
			draw_set_transform(at + Vector2(0, 5), 0.0, Vector2(0.72, 1.0))
			draw_circle(Vector2.ZERO, 13.0, ink)
			draw_set_transform(Vector2.ZERO)
			for i: int in 4:
				draw_circle(at + Vector2(-9 + i * 6, -14 + absf(i - 1.3) * 2.0), 3.6 - i * 0.4, ink)
