class_name Keepsake
extends Node2D
## A small wooden animal Eli once carved, buried off the way. A glint shows near it; the staff
## digs it out. Nothing says it is there. Design: design/gdd/quiet-guidance.md.

signal found(id: String)

## Two of each, a big one and a small one, like the brothers.
const ALL: Array[String] = ["camel_big", "camel_small", "fox_big", "fox_small", "bird_big", "bird_small", "hare_big", "hare_small", "goat_big", "goat_small", "turtle_big", "turtle_small"]
## Outlines, feet on the ground, about 40 wide and facing right.
const SHAPES: Dictionary[String, Array] = {
	"camel": [Vector2(-18, 0), Vector2(-17, -17), Vector2(-21, -14), Vector2(-19, -23), Vector2(-12, -26), Vector2(-7, -36), Vector2(-1, -27), Vector2(4, -35), Vector2(10, -25), Vector2(15, -27), Vector2(17, -39), Vector2(26, -39), Vector2(28, -34), Vector2(21, -32), Vector2(19, -20), Vector2(13, -16), Vector2(13, 0), Vector2(8, 0), Vector2(7, -14), Vector2(-10, -14), Vector2(-12, 0)],
	"fox": [Vector2(-10, 0), Vector2(-12, -13), Vector2(-20, -10), Vector2(-28, -17), Vector2(-24, -25), Vector2(-14, -21), Vector2(6, -21), Vector2(10, -28), Vector2(11, -38), Vector2(16, -31), Vector2(20, -36), Vector2(21, -28), Vector2(30, -22), Vector2(20, -19), Vector2(13, -12), Vector2(12, 0), Vector2(7, 0), Vector2(5, -11), Vector2(-4, -11), Vector2(-5, 0)],
	"bird": [Vector2(-3, 0), Vector2(-3, -10), Vector2(-12, -13), Vector2(-29, -10), Vector2(-16, -20), Vector2(-4, -28), Vector2(5, -31), Vector2(8, -39), Vector2(15, -40), Vector2(19, -36), Vector2(27, -33), Vector2(18, -31), Vector2(15, -19), Vector2(6, -10), Vector2(3, 0)],
	"hare": [Vector2(-16, 0), Vector2(-19, -11), Vector2(-24, -14), Vector2(-19, -19), Vector2(-10, -24), Vector2(3, -23), Vector2(6, -30), Vector2(0, -44), Vector2(5, -46), Vector2(11, -33), Vector2(10, -47), Vector2(15, -46), Vector2(17, -31), Vector2(23, -26), Vector2(20, -21), Vector2(13, -17), Vector2(14, 0), Vector2(8, 0), Vector2(5, -9), Vector2(-3, -6), Vector2(-2, 0)],
	"goat": [Vector2(-15, 0), Vector2(-16, -20), Vector2(-20, -26), Vector2(-14, -27), Vector2(6, -27), Vector2(11, -36), Vector2(5, -46), Vector2(12, -44), Vector2(17, -36), Vector2(26, -31), Vector2(23, -27), Vector2(21, -20), Vector2(18, -27), Vector2(12, -18), Vector2(12, 0), Vector2(7, 0), Vector2(6, -14), Vector2(-9, -14), Vector2(-10, 0)],
	"turtle": [Vector2(-18, 0), Vector2(-19, -6), Vector2(-26, -5), Vector2(-20, -11), Vector2(-13, -21), Vector2(0, -26), Vector2(12, -21), Vector2(18, -13), Vector2(24, -19), Vector2(31, -17), Vector2(31, -11), Vector2(22, -6), Vector2(16, -5), Vector2(15, 0), Vector2(8, 0), Vector2(7, -5), Vector2(-9, -5), Vector2(-10, 0)],
}
const WOOD := Color("e0a35c")
const EDGE := Color("ffe0a8")
const SMALL := 0.66
const LIFT := 58.0
const LIFT_TIME := 2.4

## How near the hero must come before it glints.
@export var glint_reach: float = 330.0

var id: String = ""
var hero: Node2D

var _clock: float = 0.0
var _near: float = 0.0
var _out: float = -1.0


func _ready() -> void:
	add_to_group(&"struck_by_staff")


## The outline of one of them, at its own size.
static func outline(which: String) -> PackedVector2Array:
	var parts := which.split("_")
	var much := SMALL if parts.size() > 1 and parts[1] == "small" else 1.0
	return Transform2D(0.0, Vector2.ONE * much, 0.0, Vector2.ZERO) * PackedVector2Array(SHAPES[parts[0]])


## A blow of the staff bares it.
func strike(_from: Vector2) -> void:
	if _out >= 0.0:
		return
	_out = 0.0
	remove_from_group(&"struck_by_staff")
	found.emit(id)


func _process(delta: float) -> void:
	_clock += delta
	if _out >= 0.0:
		_out += delta / LIFT_TIME
		if _out >= 1.0:
			queue_free()
			return
	elif hero:
		var gap := global_position.distance_to(hero.global_position)
		var near := smoothstep(glint_reach, glint_reach * 0.4, gap)
		if near <= 0.0 and _near <= 0.0:
			return
		_near = near
	queue_redraw()


func _draw() -> void:
	if _out < 0.0: # an ear of it stands out of the sand
		var shape := outline(id)
		draw_set_transform(Vector2(0, 13), 0.5, Vector2.ONE * 0.62)
		draw_colored_polygon(shape, Color(WOOD, 0.85).darkened(0.35))
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 23.0, Color(0.13, 0.07, 0.1))
		draw_set_transform(Vector2.ZERO)
		var flash := pow(maxf(0.0, sin(_clock * 2.1)), 12.0) * _near
		if flash > 0.01:
			for way: Vector2 in [Vector2.RIGHT, Vector2.UP]:
				draw_line(Vector2(2, -13) - way * 15.0 * flash, Vector2(2, -13) + way * 15.0 * flash, Color(EDGE, flash), 2.0, true)
			draw_circle(Vector2(2, -13), 5.0 * flash, Color(1.0, 0.97, 0.85, flash))
		return
	var up := smoothstep(0.0, 0.35, _out)
	var gone := smoothstep(0.75, 1.0, _out)
	var at := Vector2(0, -LIFT * up - 14.0 * gone)
	for ring: int in 3:
		draw_circle(at + Vector2(0, -18), 22.0 + ring * 15.0, Color(1.0, 0.8, 0.45, 0.11 * (1.0 - gone)))
	paint(self, id, at, 1.0 - gone)


## Draws one on any canvas, standing at a point.
static func paint(on: CanvasItem, which: String, at: Vector2, shown: float = 1.0, much: float = 1.0) -> void:
	var shape := Transform2D(0.0, Vector2.ONE * much, 0.0, at) * outline(which)
	on.draw_colored_polygon(shape, Color(WOOD, shown))
	shape.append(shape[0])
	on.draw_polyline(shape, Color(EDGE, 0.8 * shown), 1.6, true)
