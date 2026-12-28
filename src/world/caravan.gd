class_name Caravan
extends Node2D
## The Shadow Caravan on its ridge. Everyone in it drags a shadow, bought or owned, but Kerem.

@export var pace: float = 26.0
@export var span: float = 1500.0
@export var sand: Color = Color("d98a4e")

var moving: bool = false
var _halted: bool = false
var _way: float = 0.0
var _clock: float = 0.0

@onready var kerem: SilhouetteRig = $Kerem


## The one in the red scarf stands still and looks back; the rest walk on.
func halt() -> void:
	_halted = true
	kerem.facing = -1.0
	kerem.stride = 0.0


func _process(delta: float) -> void:
	if not moving:
		return
	_clock += delta
	_way += pace * delta
	if not _halted:
		kerem.position.x = 215.0 + _way
		kerem.stride = 0.45
		kerem.advance(pace * delta)
	queue_redraw()


func _draw() -> void:
	var deep := Color("3a1f2e")
	var none := Color(sand, 0.0)
	draw_polygon([Vector2(-220, 2), Vector2(80, 2), Vector2(80, 150), Vector2(-220, 150)], [none, sand, Color(deep, 0.0), none])
	draw_polygon([Vector2(80, 2), Vector2(span, 2), Vector2(span, 150), Vector2(80, 150)], [sand, sand, Color(deep, 0.0), Color(deep, 0.0)])
	for i: int in 5:
		var x := -260.0 + i * 118.0 + (190.0 if i > 3 else 0.0) + _way
		var tall := i % 2 == 0
		draw_colored_polygon([Vector2(x - 12, 4), Vector2(x + 14, 4), Vector2(x + 150, 62), Vector2(x + 105, 66)], Color(0.1, 0.05, 0.12, 0.75))
		if tall:
			_camel(Vector2(x, 2), i)
		else:
			_walker(Vector2(x, 2), i)


## A closed smooth outline through the points.
static func smooth(points: PackedVector2Array, steps: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i: int in n:
		for k: int in steps:
			out.append(points[i].cubic_interpolate(points[(i + 1) % n], points[(i - 1 + n) % n], points[(i + 2) % n], float(k) / steps))
	return out


## A filled shape, with the evening light along its upper left edge.
func _shape(at: Vector2, points: PackedVector2Array, ink: Color) -> void:
	var line := smooth(points)
	draw_set_transform(at)
	draw_colored_polygon(line, ink)
	for i: int in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var lit := (b - a).orthogonal().normalized().dot(Vector2(-0.45, -0.9))
		if lit > 0.15:
			draw_line(a, b, Color(1.0, 0.68, 0.42, lit * 0.6), 1.6)
	draw_set_transform(Vector2.ZERO)


func _limb(from: Vector2, knee: Vector2, to: Vector2, ink: Color) -> void:
	draw_line(from, knee, ink, 9.0)
	draw_circle(knee, 4.6, ink)
	draw_line(knee, to, ink, 5.0)
	draw_line(to + Vector2(-4, -1), to + Vector2(6, -1), ink, 5.0)


func _walker(at: Vector2, seed_by: int) -> void:
	var ink := SilhouetteRig.INK
	var bob := sin(_clock * 3.0 + seed_by) * 1.5
	var sway := sin(_clock * 1.5 + seed_by) * 3.0
	draw_line(at + Vector2(24, 0), at + Vector2(26, -126 + bob), ink, 3.0)
	_shape(at, PackedVector2Array([Vector2(-19 + sway, 0), Vector2(-15, -34), Vector2(-13, -64 + bob), Vector2(-5, -79 + bob), Vector2(7, -78 + bob), Vector2(13, -62 + bob), Vector2(13, -32), Vector2(18 + sway, 0), Vector2(4 + sway, 2)]), ink)
	_shape(at, PackedVector2Array([Vector2(-9, -78 + bob), Vector2(-10, -91 + bob), Vector2(-1, -101 + bob), Vector2(10, -94 + bob), Vector2(10, -83 + bob), Vector2(3, -75 + bob)]), ink)
	draw_line(at + Vector2(10, -66 + bob), at + Vector2(25, -58 + bob), ink, 6.0)
	var lamp := at + Vector2(26, -120 + bob)
	draw_circle(lamp, 17.0, Color(1.0, 0.6, 0.25, 0.12))
	draw_circle(lamp, 10.0, Color(1.0, 0.65, 0.3, 0.22))
	draw_circle(lamp, 5.0, Color(1.0, 0.82, 0.5))


func _camel(at: Vector2, seed_by: int) -> void:
	var ink := SilhouetteRig.INK
	var bob := sin(_clock * 2.2 + seed_by) * 2.0
	var up := Vector2(0, bob)
	for i: int in 4:
		var hip := Vector2(-33.0 + 6.0 * (i % 2) + (58.0 if i > 1 else 0.0), -58)
		var swing := sin(_clock * 2.2 + seed_by + i * 1.7)
		var shade := ink if i % 2 == 0 else ink.lightened(0.07)
		_limb(at + hip + up, at + hip + Vector2(swing * 6.0 + 2.0, 30), at + Vector2(hip.x + swing * 11.0, -maxf(cos(_clock * 2.2 + seed_by + i * 1.7), 0.0) * 5.0), shade)
	draw_polyline(PackedVector2Array([at + up + Vector2(-46, -78), at + up + Vector2(-53, -62), at + up + Vector2(-52, -46)]), ink, 3.0)
	# Body and hump, then neck and head in one line.
	_shape(at + up, PackedVector2Array([Vector2(-48, -66), Vector2(-46, -84), Vector2(-30, -96), Vector2(-12, -116), Vector2(6, -100), Vector2(26, -90), Vector2(42, -80), Vector2(42, -62), Vector2(22, -52), Vector2(-8, -50), Vector2(-34, -52)]), ink)
	_shape(at + up, PackedVector2Array([Vector2(30, -84), Vector2(48, -82), Vector2(58, -98), Vector2(62, -122), Vector2(70, -133), Vector2(80, -131), Vector2(94, -122), Vector2(93, -115), Vector2(78, -116), Vector2(73, -106), Vector2(69, -84), Vector2(56, -66), Vector2(38, -62)]), ink)
	draw_line(at + up + Vector2(68, -131), at + up + Vector2(65, -139), ink, 3.0)
	# Load: two rolls and a hanging blanket.
	_shape(at + up, PackedVector2Array([Vector2(-36, -102), Vector2(-14, -121), Vector2(14, -103), Vector2(18, -72), Vector2(-8, -68), Vector2(-34, -74)]), Color("3a1c2e"))
	draw_polyline(PackedVector2Array([at + up + Vector2(-34, -84), at + up + Vector2(-8, -79), at + up + Vector2(17, -83)]), Color(0.85, 0.45, 0.25, 0.7), 2.0)
	for x: int in 6:
		draw_line(at + up + Vector2(-31 + x * 9, -71), at + up + Vector2(-31 + x * 9 + sin(_clock * 2.0 + x), -63), Color("5a2c36"), 2.0)
	for x: float in [-26.0, 4.0]:
		draw_circle(at + up + Vector2(x, -108), 9.0, Color("2c1726"))
		draw_arc(at + up + Vector2(x, -108), 9.0, PI, TAU - 0.5, 10, Color(1.0, 0.68, 0.42, 0.5), 1.6)
