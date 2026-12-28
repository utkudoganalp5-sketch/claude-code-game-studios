class_name WindShutter
extends Node2D
## A shutter over a wind shaft. A blow of the staff opens it and the wind lifts whoever stands
## above. It falls shut again, unless someone holds it. The node stands under its handle.

signal sounded(cue: StringName)

## Where the shaft opens, relative to the handle, and how wide it is.
@export var shaft_x: float = 130.0
@export var shaft_width: float = 110.0
## How high above the handle's ground the wind carries.
@export var lift_height: float = 380.0
@export var lift_speed: float = 330.0
@export var open_time: float = 4.5
## Stands open from the start and never closes.
@export var always: bool = false

var hero: Player
var holder: SandHolder
var openness: float = 0.0
var _left: float = 0.0
var _clock: float = 0.0
var _kick: float = 0.0


func _ready() -> void:
	z_index = -1
	if not always:
		add_to_group(&"struck_by_staff")


func reset() -> void:
	_left = 0.0
	openness = 1.0 if always else 0.0


## A blow of the staff on the handle.
func strike(_from: Vector2) -> void:
	_left = open_time
	_kick = 1.0
	sounded.emit(&"gate")


## True while the sand figure leans on the handle.
func is_held() -> bool:
	return holder != null and holder.is_solid() and absf(holder.global_position.x - global_position.x) < 30.0


func is_open() -> bool:
	return always or _left > 0.0 or is_held()


## Whether a point is in the rising wind.
func lifts(point: Vector2) -> bool:
	var local := point - global_position
	return openness > 0.5 and absf(local.x - shaft_x) < shaft_width * 0.5 + 12.0 and local.y < 110.0 and local.y > -lift_height


func _physics_process(delta: float) -> void:
	_clock += delta
	_left = maxf(0.0, _left - delta)
	_kick = maxf(0.0, _kick - delta * 3.0)
	openness = move_toward(openness, 1.0 if is_open() else 0.0, delta * 4.0)
	if hero and hero.state != Player.State.DEAD and lifts(hero.global_position):
		hero.velocity.y = move_toward(hero.velocity.y, -lift_speed, 3600.0 * delta)


func _process(_delta: float) -> void:
	if OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	var ink := SilhouetteRig.INK
	var half := shaft_width * 0.5
	if openness > 0.02:
		var glow := Color(1.0, 0.9, 0.72, 0.16 * openness)
		draw_polygon([Vector2(shaft_x - half, 0), Vector2(shaft_x + half, 0), Vector2(shaft_x + half * 1.25, -lift_height), Vector2(shaft_x - half * 1.25, -lift_height)], [glow, glow, Color(glow, 0.0), Color(glow, 0.0)])
		for i: int in 16:
			var deep := 0.5 + 0.5 * sin(i * 7.3)
			var rise := fposmod(_clock * (420.0 + 260.0 * deep) + i * 83.0, lift_height)
			var x := shaft_x + (fmod(i * 0.377, 1.0) - 0.5) * shaft_width * 0.9 + sin(rise * 0.02 + i) * 6.0
			var fade := openness * (1.0 - rise / lift_height) * (0.3 + 0.4 * deep)
			draw_line(Vector2(x, -rise), Vector2(x + 2.0, -rise - 34.0 - 40.0 * deep), Color(1.0, 0.93, 0.78, fade), 2.5)
	# The frame and its two leaves, which fold down into the shaft.
	draw_rect(Rect2(shaft_x - half - 12.0, -7.0, 12.0, 16.0), ink)
	draw_rect(Rect2(shaft_x + half, -7.0, 12.0, 16.0), ink)
	for way: float in [-1.0, 1.0]:
		var hinge := Vector2(shaft_x + way * half, -3.0)
		var tip := hinge + Vector2(-way * half, 0).rotated(-way * openness * 1.25)
		draw_line(hinge, tip, Color("5a4250"), 8.0)
		draw_line(hinge + Vector2(0, -4), tip + Vector2(0, -4), Color(1.0, 0.8, 0.5, 0.7 * (1.0 - openness) + 0.15), 2.0)
	if always:
		return
	# The handle: a post with a wheel, bright enough to be found.
	draw_colored_polygon([Vector2(-17, 4), Vector2(-6, -12), Vector2(-5, -66), Vector2(5, -66), Vector2(6, -12), Vector2(17, 4)], ink)
	draw_line(Vector2(0, -2), Vector2(shaft_x - half, -2), ink, 6.0)
	var hub := Vector2(0, -74)
	var turn := openness * 2.4 + _kick * 0.5
	draw_arc(hub, 23.0, 0.0, TAU, 28, Color("c98d4a").lerp(Color("fff1cf"), maxf(_kick, openness * 0.5)), 6.0)
	for i: int in 4:
		draw_line(hub, hub + Vector2.from_angle(turn + i * PI * 0.5) * 29.0, Color("c98d4a"), 4.0)
	draw_circle(hub, 6.0, ink)
