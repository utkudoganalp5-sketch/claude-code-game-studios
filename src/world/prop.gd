@tool
class_name WorldProp
extends Node2D
## One piece of scenery, drawn as a silhouette. It never collides.

enum Kind { TENT, FIRE, JAR, POST, PALM, PILLAR, BROKEN_PILLAR, ARCH, GRASS, BONES, WALL }

@export var kind: Kind = Kind.TENT:
	set(value):
		kind = value
		queue_redraw()
@export var ink: Color = Color("120d1c")

var _clock: float = 0.0


func _process(delta: float) -> void:
	if kind in [Kind.TENT, Kind.PALM, Kind.GRASS]:
		_clock += delta
		queue_redraw()


func _bar(a: Vector2, b: Vector2, wide: float, thin: float) -> void:
	var side := (b - a).orthogonal().normalized() * 0.5
	draw_colored_polygon([a + side * wide, b + side * thin, b - side * thin, a - side * wide], ink)


func _draw() -> void:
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
