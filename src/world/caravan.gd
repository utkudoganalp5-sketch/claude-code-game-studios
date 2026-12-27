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
		kerem.phase += pace * delta / 9.0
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


func _walker(at: Vector2, seed_by: int) -> void:
	var ink := SilhouetteRig.INK
	var bob := sin(_clock * 3.0 + seed_by) * 1.5
	draw_colored_polygon([at + Vector2(-20, 0), at + Vector2(-9, -78 + bob), at + Vector2(9, -78 + bob), at + Vector2(18 + bob, 0)], ink)
	draw_circle(at + Vector2(1, -88 + bob), 11.0, ink)
	draw_line(at + Vector2(22, 0), at + Vector2(24, -128 + bob), ink, 4.0)
	draw_circle(at + Vector2(24, -122 + bob), 7.0, Color(1.0, 0.72, 0.36))


func _camel(at: Vector2, seed_by: int) -> void:
	var ink := SilhouetteRig.INK
	var bob := sin(_clock * 2.2 + seed_by) * 2.0
	for i: int in 4:
		var hip := at + Vector2(-34 + i * 21, -60 + bob)
		draw_line(hip, at + Vector2(-34 + i * 21 + sin(_clock * 2.2 + i * 1.7) * 11.0, 0), ink, 7.0)
	draw_colored_polygon([at + Vector2(-48, -62 + bob), at + Vector2(-34, -88 + bob), at + Vector2(-14, -112 + bob), at + Vector2(6, -92 + bob), at + Vector2(38, -84 + bob), at + Vector2(42, -62 + bob), at + Vector2(0, -52 + bob)], ink)
	draw_polyline([at + Vector2(36, -74 + bob), at + Vector2(58, -78 + bob), at + Vector2(68, -122 + bob), at + Vector2(88, -120 + bob)], ink, 13.0)
	draw_rect(Rect2(at + Vector2(-38, -108 + bob), Vector2(48, 34)), ink)
