@tool
class_name WorldProp
extends Node2D
## One piece of scenery, drawn as a silhouette. It never collides.

enum Kind { TENT, FIRE, JAR, POST, PALM, PILLAR, BROKEN_PILLAR, ARCH, GRASS, BONES, WALL, WELL, CART, ROCK, BANNER, RIBS, STALL, SHELF, SCALES, LANTERN, HOUSE, RUIN, CITY, PALACE, SCREEN, MIRROR, COLUMN, CHAIR, WINDOW }

@export var kind: Kind = Kind.TENT:
	set(value):
		kind = value
		queue_redraw()
@export var ink: Color = Color("120d1c")

## Draws the bare shape instead of the painted picture. For tools/art/dump_props.gd.
@export var raw: bool = false
## How much of the air's colour lies over it, 0..1. Far things have more.
@export var haze: float = -1.0

const PICTURES := "res://assets/art/props/%s.png"
const SWAYING: Array[Kind] = [Kind.PALM, Kind.GRASS, Kind.BANNER]
## What stands behind the play and is dimmed by the air.
const FAR: Array[Kind] = [Kind.PILLAR, Kind.BROKEN_PILLAR, Kind.ARCH, Kind.RIBS, Kind.WALL, Kind.HOUSE, Kind.RUIN, Kind.CITY, Kind.PALACE, Kind.COLUMN, Kind.WINDOW]
## What spills light: where, how wide and which colour.
const SPILLS: Dictionary = {
	Kind.FIRE: [[Vector2(0, -26), 150.0, Color("ff8a3c")]],
	Kind.LANTERN: [[Vector2(36, -166), 105.0, Color("ffb45a")]],
	Kind.HOUSE: [[Vector2(52, -114), 62.0, Color("ffa850")], [Vector2(88, -228), 62.0, Color("ffa850")]],
	Kind.MIRROR: [[Vector2(0, -150), 120.0, Color(0.5, 0.68, 0.85, 0.7)]],
	Kind.CHAIR: [[Vector2(0, -262), 70.0, Color("ffb45a")]],
	Kind.PALACE: [[Vector2(0, -90), 260.0, Color(0.6, 0.8, 0.95)]],
}

static var _places: Dictionary = {}
static var _still: ShaderMaterial
static var _sway: ShaderMaterial

var _clock: float = 0.0
var _picture: Texture2D


func _ready() -> void:
	set_process(kind == Kind.SHELF)
	if raw or kind == Kind.SHELF:
		return
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/props/index.json"))
		_still = ShaderMaterial.new()
		_still.shader = preload("res://assets/shaders/prop.gdshader")
		_sway = _still.duplicate()
		_sway.set_shader_parameter(&"sway", 1.0)
	_picture = load(PICTURES % (Kind.keys()[kind] as String).to_lower())
	material = _sway if kind in SWAYING else _still
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var place: Array = _places[Kind.keys()[kind]]
	if LookSteps.has(6) and kind not in [Kind.WALL, Kind.CITY, Kind.PALACE, Kind.WINDOW]:
		var shadow := CastShadow.new()
		shadow.picture = _picture
		shadow.place = Rect2(place[0], place[1], place[2], place[3])
		add_child(shadow)
	if LookSteps.has(11):
		for spill: Array in SPILLS.get(kind, []):
			Halo.make(self, spill[0], spill[1], spill[2])


func _process(delta: float) -> void:
	if OnScreen.near(self):
		_clock += delta
		queue_redraw()


func _bar(a: Vector2, b: Vector2, wide: float, thin: float) -> void:
	var side := (b - a).orthogonal().normalized() * 0.5
	draw_colored_polygon([a + side * wide, b + side * thin, b - side * thin, a - side * wide], ink)


func _draw() -> void:
	if _picture:
		var place: Array = _places[Kind.keys()[kind]]
		var thick := haze if haze >= 0.0 else 0.34 if kind in FAR else 0.0
		draw_texture_rect_region(_picture, Rect2(place[0], place[1], place[2], place[3]), Rect2(0, 0, _picture.get_width(), _picture.get_height() * 0.5), Color(thick, 1.0, 1.0))
		return
	var sway := sin(_clock * 1.6 + position.x) * 3.0
	match kind:
		Kind.TENT:
			draw_colored_polygon([Vector2(-150, 4), Vector2(-70, -128), Vector2(-20, -168), Vector2(28, -132), Vector2(66, -142), Vector2(150, 4)], ink)
			_bar(Vector2(-20, -160), Vector2(-26, -198), 6, 4)
			_bar(Vector2(66, -138), Vector2(76, -170), 5, 4)
			draw_colored_polygon([Vector2(-26, -198), Vector2(-62 - sway, -190 + sway), Vector2(-90 - sway * 2.0, -178), Vector2(-60 - sway, -178), Vector2(-26, -186)], Color("b8402f"))
			draw_colored_polygon([Vector2(4, 4), Vector2(40, -98), Vector2(78, 4)], Color("5a3142"))
		Kind.FIRE:
			for i: int in 6:
				draw_set_transform(Vector2(-30 + i * 12, -4 - (i % 2) * 4), i * 0.7)
				draw_colored_polygon([Vector2(-9, 3), Vector2(-6, -6), Vector2(3, -8), Vector2(9, -2), Vector2(7, 6), Vector2(-3, 8)], ink)
			draw_set_transform(Vector2.ZERO)
			_bar(Vector2(-22, -6), Vector2(16, -26), 7, 4)
			_bar(Vector2(24, -6), Vector2(-10, -28), 7, 4)
			for i: int in 3:
				draw_circle(Vector2(-8 + i * 9, -8), 2.2, Color(1.0, 0.45, 0.2, 0.7))
		Kind.JAR:
			draw_set_transform(Vector2(0, -15), 1.35)
			draw_colored_polygon([Vector2(-8, -30), Vector2(8, -30), Vector2(7, -21), Vector2(19, -8), Vector2(18, 10), Vector2(8, 22), Vector2(-8, 22), Vector2(-18, 10), Vector2(-19, -8), Vector2(-7, -21)], ink)
			draw_set_transform(Vector2.ZERO)
		Kind.POST:
			_bar(Vector2(0, 10), Vector2(5, -92), 14, 9)
			_bar(Vector2(-7, -52), Vector2(12, -55), 8, 8)
		Kind.PALM:
			_bar(Vector2(0, 8), Vector2(14, -110), 22, 15)
			_bar(Vector2(14, -108), Vector2(2, -236), 15, 9)
			for i: int in 8:
				var out := Vector2.from_angle(-PI * 1.04 + i * PI * 1.08 / 7.0)
				var mid := Vector2(2, -236) + out * 58.0 + Vector2(-sway, -14)
				var end := Vector2(2, -236) + out * 104.0 + Vector2(-sway * 2.0, 34)
				draw_colored_polygon([Vector2(2, -240), mid + Vector2(0, -7), end, mid + Vector2(0, 10), Vector2(2, -230)], ink)
		Kind.PILLAR, Kind.BROKEN_PILLAR:
			var top := -430.0 if kind == Kind.PILLAR else -170.0
			draw_colored_polygon([Vector2(-26, 8), Vector2(-22, top), Vector2(-4, top - (0.0 if kind == Kind.PILLAR else 24.0)), Vector2(8, top + 4), Vector2(22, top - 6), Vector2(27, 8)], ink)
			draw_rect(Rect2(-36, -16, 72, 26), ink)
			if kind == Kind.PILLAR:
				draw_rect(Rect2(-38, top - 24, 76, 30), ink)
		Kind.ARCH, Kind.WALL:
			var span := 118.0 if kind == Kind.ARCH else 400.0
			var shape := PackedVector2Array([Vector2(-span - 60, 10), Vector2(-span - 60, -560), Vector2(span + 60, -560), Vector2(span + 60, 10)])
			if kind == Kind.ARCH:
				shape.append(Vector2(span, 10))
				for i: int in 17:
					shape.append(Vector2(0, -230) + Vector2.from_angle(-i * PI / 16.0) * Vector2(span, 130))
				shape.append(Vector2(-span, 10))
			draw_colored_polygon(shape, ink)
		Kind.GRASS:
			for i: int in 9:
				var x := -26.0 + i * 6.5
				var tall := 22.0 + 20.0 * absf(sin(i * 2.3 + position.x))
				draw_colored_polygon([Vector2(x - 2, 4), Vector2(x - 6 - sway * 1.5 + (i - 4) * 2.4, -tall), Vector2(x + 2, 4)], ink)
		Kind.BONES:
			for i: int in 5:
				draw_arc(Vector2(-60 + i * 26, 4), 34.0 + 9.0 * sin(i * 0.8), -PI * 0.98, -PI * 0.42, 12, ink, 6.0, true)
			_bar(Vector2(-90, -4), Vector2(70, -8), 9, 6)
		Kind.WELL:
			for i: int in 12:
				var row := i / 4
				draw_rect(Rect2(-62 + (i % 4) * 32 + (row % 2) * 6 - 3, -18.0 - row * 17.0, 29, 15), ink)
			_bar(Vector2(-54, 0), Vector2(-50, -150), 10, 8)
			_bar(Vector2(56, 0), Vector2(50, -150), 10, 8)
			_bar(Vector2(-66, -146), Vector2(66, -152), 10, 10)
			draw_line(Vector2(4, -148), Vector2(4, -78), ink, 2.5) # a rope, and no bucket
		Kind.CART:
			for x: float in [-58.0, 52.0]:
				draw_arc(Vector2(x, -30), 29.0, 0, TAU, 28, ink, 6.0)
				for i: int in 4:
					draw_line(Vector2(x, -30) - Vector2.from_angle(i * PI / 4.0 + 0.3) * 28.0, Vector2(x, -30) + Vector2.from_angle(i * PI / 4.0 + 0.3) * 28.0, ink, 3.0)
			draw_colored_polygon([Vector2(-98, -44), Vector2(-86, -78), Vector2(84, -92), Vector2(98, -56)], ink)
			_bar(Vector2(94, -66), Vector2(172, -6), 8, 5)
		Kind.ROCK:
			draw_colored_polygon([Vector2(-84, 6), Vector2(-66, -42), Vector2(-26, -70), Vector2(18, -58), Vector2(52, -78), Vector2(80, -34), Vector2(92, 6)], ink)
		Kind.BANNER:
			_bar(Vector2(0, 6), Vector2(4, -250), 9, 6)
			var cloth := PackedVector2Array([Vector2(4, -246), Vector2(4, -120)])
			for i: int in 6:
				cloth.append(Vector2(14 + i * 13, -124.0 + (i % 2) * 22.0 + sin(_clock * 2.0 + i * 0.7) * 5.0))
			cloth.append(Vector2(84, -236 + sin(_clock * 2.0 + 4.0) * 5.0))
			draw_colored_polygon(cloth, Color("7c2f3a"))
		Kind.RIBS:
			for i: int in 6:
				var tall := 170.0 + 70.0 * sin(0.5 + i * 0.5)
				draw_arc(Vector2(-190 + i * 80, 14), tall, -PI * 0.93, -PI * 0.52, 20, ink, 15.0)
			_bar(Vector2(-330, 0), Vector2(230, -10), 22, 12)
		Kind.STALL:
			for x: float in [-120.0, 118.0]:
				_bar(Vector2(x, 6), Vector2(x + 3, -178), 9, 7)
			var awning := PackedVector2Array([Vector2(-150, -168), Vector2(-96, -214), Vector2(100, -208), Vector2(152, -164)])
			for i: int in 7:
				awning.append(Vector2(152 - i * 50, -164.0 + (22.0 if i % 2 else 4.0) + sway))
			draw_colored_polygon(awning, Color("4a2c54"))
			draw_colored_polygon([Vector2(-128, 4), Vector2(-120, -58), Vector2(118, -58), Vector2(126, 4)], ink)
		Kind.SHELF:
			for y: float in [-52.0, -112.0, -172.0]:
				draw_rect(Rect2(-116, y, 232, 7), ink)
				for i: int in 4:
					_shadow_jar(Vector2(-84 + i * 56, y), i + int(y) + int(position.x))
			for x: float in [-114.0, 108.0]:
				draw_rect(Rect2(x, -196, 7, 202), ink)
		Kind.SCALES:
			_bar(Vector2(0, 6), Vector2(0, -236), 18, 9)
			_bar(Vector2(-46, 4), Vector2(46, 4), 12, 12)
			_bar(Vector2(-132, -206), Vector2(132, -250), 9, 9)
			for side: float in [-1.0, 1.0]:
				var end := Vector2(130.0 * side, -228.0 - 21.0 * side)
				var pan := end + Vector2(0, 176.0 if side < 0.0 else 150.0)
				draw_line(end, pan + Vector2(-44, 0), ink, 2.5)
				draw_line(end, pan + Vector2(44, 0), ink, 2.5)
				draw_colored_polygon([pan + Vector2(-54, 0), pan + Vector2(54, 0), pan + Vector2(34, 15), pan + Vector2(-34, 15)], ink)
		Kind.LANTERN:
			_bar(Vector2(0, 6), Vector2(3, -190), 8, 6)
			_bar(Vector2(3, -186), Vector2(40, -196), 5, 4)
			var at := Vector2(38 + sway * 0.6, -160)
			draw_line(Vector2(38, -195), at + Vector2(0, -16), ink, 2.0)
			var flick := 0.85 + 0.15 * sin(_clock * 9.0 + position.x) * sin(_clock * 5.3)
			for ring: float in [74.0, 46.0, 24.0]:
				draw_circle(at, ring, Color(1.0, 0.66, 0.32, 0.09 * flick))
			draw_colored_polygon([at + Vector2(-11, -14), at + Vector2(11, -14), at + Vector2(14, 14), at + Vector2(-14, 14)], ink)
			draw_rect(Rect2(at + Vector2(-7, -9), Vector2(14, 18)), Color(1.0, 0.76, 0.4, flick))

		Kind.HOUSE:
			draw_rect(Rect2(-130, -176, 260, 182), ink)
			draw_rect(Rect2(-138, -186, 276, 14), ink)
			draw_rect(Rect2(40, -262, 98, 90), ink)
			for i: int in 7: # beam ends
				draw_rect(Rect2(-120 + i * 38, -166, 10, 10), ink.darkened(0.45))
			draw_colored_polygon(_arched(Vector2(-60, 4), 48, 104), ink.darkened(0.5))
			for at: Vector2 in [Vector2(52, -92), Vector2(88, -206)]:
				draw_colored_polygon(_arched(at, 30, 46), Color(1.0, 0.78, 0.42, 0.85))
		Kind.RUIN:
			draw_colored_polygon([Vector2(-138, 6), Vector2(-134, -120), Vector2(-112, -142), Vector2(-88, -96), Vector2(-40, -84), Vector2(-14, -40), Vector2(30, -52), Vector2(58, -20), Vector2(96, -66), Vector2(120, -150), Vector2(138, -138), Vector2(140, 6)], ink)
			_bar(Vector2(-96, -110), Vector2(-20, -140), 8, 5)
		Kind.CITY: # towers and domes, sunk to the shoulders, and one door
			for tower: Array in [[-620, 74, 330], [-430, 100, 240], [-215, 66, 420], [235, 82, 390], [450, 110, 260], [650, 70, 350]]:
				draw_rect(Rect2(tower[0] - tower[1] * 0.5, -tower[2], tower[1], tower[2] + 20.0), ink)
				draw_colored_polygon(_dome(Vector2(tower[0], -tower[2]), tower[1] * 0.62), ink)
			draw_rect(Rect2(-330, -190, 660, 210), ink)
			draw_colored_polygon(_dome(Vector2(0, -185), 210.0), ink)
			draw_colored_polygon(_arched(Vector2(0, 10), 120, 178), Color(1.0, 0.72, 0.36, 0.55))
			draw_colored_polygon(_arched(Vector2(0, 10), 74, 140), Color(1.0, 0.86, 0.6, 0.8))
			for at: Vector2 in [Vector2(-215, -330), Vector2(235, -300), Vector2(-430, -170), Vector2(450, -190), Vector2(-620, -250), Vector2(650, -270)]:
				draw_colored_polygon(_arched(at, 14, 26), Color(1.0, 0.76, 0.4, 0.75))
		Kind.PALACE: # shards of mirror, grown round one dark door
			for shard: Array in [[-520, 120, 260, -0.12], [-380, 150, 430, -0.05], [-230, 130, 600, 0.03], [-90, 170, 780, -0.02], [90, 150, 690, 0.04], [250, 150, 520, 0.02], [390, 130, 380, 0.1], [510, 110, 230, 0.16]]:
				var foot := Vector2(shard[0], 10)
				var tip := foot + Vector2(shard[2] * shard[3], -shard[2])
				var half: float = shard[1] * 0.5
				draw_colored_polygon([foot + Vector2(-half, 0), tip + Vector2(-half * 0.8, 60), tip, tip + Vector2(half * 0.7, 110), foot + Vector2(half, 0)], ink)
				draw_colored_polygon([tip + Vector2(2, 14), tip + Vector2(half * 0.6, 116), foot + Vector2(half * 0.8, -30), foot + Vector2(half * 0.25, -30)], Color(0.62, 0.8, 0.86, 0.5))
			draw_colored_polygon(_arched(Vector2(0, 10), 150, 230), Color("07050b"))
			draw_colored_polygon(_arched(Vector2(0, 10), 30, 170), Color(0.8, 0.95, 1.0, 0.9))
		Kind.SCREEN: # a standing piece of a wall, high enough to hide behind
			draw_colored_polygon([Vector2(-34, 8), Vector2(-30, -150), Vector2(-22, -188), Vector2(-4, -176), Vector2(8, -204), Vector2(26, -190), Vector2(31, -96), Vector2(38, 8)], ink)
			draw_colored_polygon([Vector2(-78, 8), Vector2(-66, -22), Vector2(-30, -34), Vector2(40, -26), Vector2(86, 8)], ink)

		Kind.MIRROR: # as tall as a door, in a frame of bronze
			draw_colored_polygon([Vector2(-60, 8), Vector2(-48, -8), Vector2(48, -8), Vector2(60, 8)], ink)
			draw_colored_polygon(_arched(Vector2(0, -4), 108, 262), ink)
			draw_colored_polygon(_arched(Vector2(0, -16), 82, 234), Color(0.55, 0.72, 0.8, 0.5))
			draw_colored_polygon([Vector2(-14, -262), Vector2(0, -296), Vector2(14, -262)], ink)
			draw_circle(Vector2(0, -262), 13.0, ink)
		Kind.COLUMN:
			draw_colored_polygon([Vector2(-48, 8), Vector2(-42, -12), Vector2(-30, -26), Vector2(-24, -44), Vector2(-20, -560), Vector2(-46, -596), Vector2(-52, -640), Vector2(52, -640), Vector2(46, -596), Vector2(20, -560), Vector2(24, -44), Vector2(30, -26), Vector2(42, -12), Vector2(48, 8)], ink)
			for y: float in [-70.0, -330.0, -545.0]:
				draw_rect(Rect2(-29, y, 58, 11), ink)
		Kind.CHAIR: # high, narrow, and nobody in it
			draw_colored_polygon([Vector2(-96, 8), Vector2(-88, -16), Vector2(88, -16), Vector2(96, 8)], ink)
			draw_colored_polygon([Vector2(-46, -14), Vector2(-52, -250), Vector2(-26, -300), Vector2(0, -350), Vector2(26, -300), Vector2(52, -250), Vector2(46, -14)], ink)
			draw_colored_polygon([Vector2(-64, -70), Vector2(64, -70), Vector2(58, -14), Vector2(-58, -14)], ink)
			for x: float in [-70.0, 56.0]:
				draw_rect(Rect2(x, -112, 14, 100), ink)
			draw_circle(Vector2(0, -262), 15.0, Color(1.0, 0.8, 0.5))
		Kind.WINDOW: # a pane of the palace wall, three arches of old glass
			draw_rect(Rect2(-190, -520, 380, 530), ink)
			for x: float in [-118.0, 0.0, 118.0]:
				draw_colored_polygon(_arched(Vector2(x, -70), 92, 380 if x == 0.0 else 320), Color(0.45, 0.62, 0.72, 0.5))
				draw_line(Vector2(x, -70), Vector2(x, -400), ink, 6.0)
				for y: float in [-150.0, -240.0, -330.0]:
					draw_line(Vector2(x - 46, y), Vector2(x + 46, y), ink, 5.0)


## An opening with a round head; at is the middle of its foot.
func _arched(at: Vector2, wide: float, tall: float) -> PackedVector2Array:
	var shape := PackedVector2Array([at + Vector2(-wide * 0.5, 0)])
	for i: int in 11:
		shape.append(at + Vector2(0, -tall + wide * 0.5) + Vector2.from_angle(PI + i * PI / 10.0) * wide * 0.5)
	shape.append(at + Vector2(wide * 0.5, 0))
	return shape


func _dome(at: Vector2, radius: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i: int in 17:
		shape.append(at + Vector2.from_angle(PI + i * PI / 16.0) * Vector2(radius, radius * 1.05))
	shape.insert(9, at + Vector2(0, -radius * 1.4))
	return shape

## A jar with somebody's shadow in it, still moving as its owner did.
func _shadow_jar(at: Vector2, seed_by: int) -> void:
	var glass := PackedVector2Array([at + Vector2(-9, -44), at + Vector2(9, -44), at + Vector2(9, -38), at + Vector2(17, -29), at + Vector2(17, -3), at + Vector2(12, 0), at + Vector2(-12, 0), at + Vector2(-17, -3), at + Vector2(-17, -29), at + Vector2(-9, -38)])
	draw_colored_polygon(glass, Color(0.45, 0.33, 0.85, 0.34))
	glass.append(glass[0])
	draw_polyline(glass, Color(0.75, 0.66, 1.0, 0.65), 1.6)
	var step := sin(_clock * (1.5 + (seed_by & 3) * 0.6) + seed_by)
	var hip := at + Vector2(step * 1.6, -15)
	var dark := Color(0.09, 0.04, 0.2)
	draw_line(hip, at + Vector2(-5 - step * 3.0, -3), dark, 2.4)
	draw_line(hip, at + Vector2(5 + step * 3.0, -3), dark, 2.4)
	draw_line(hip, hip + Vector2(0, -11), dark, 3.6)
	draw_line(hip + Vector2(0, -9), hip + Vector2(8, -9.0 - 7.0 * step), dark, 1.8)
	draw_line(hip + Vector2(0, -9), hip + Vector2(-8, -9.0 + 6.0 * step), dark, 1.8)
	draw_circle(hip + Vector2(0, -15), 3.4, dark)
