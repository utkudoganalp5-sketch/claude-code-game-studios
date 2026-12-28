class_name Stonework
extends RefCounted
## Paints a block of cut stone in the light of the hour: grain, a lit edge, a dark foot.
## The node that draws needs texture_repeat enabled. Usage: Stonework.block(self, Rect2(-46, -92, 92, 92))

const GRAIN: Texture2D = preload("res://assets/art/land/ground.png")
const PICTURE := Vector2(600.0, 225.0)


## One block. seed_by shifts the grain, so no two look alike.
static func block(on: CanvasItem, box: Rect2, seed_by: float = 0.0, chip: float = 7.0) -> void:
	var a := box.position
	var b := box.end
	var shape: PackedVector2Array = [Vector2(a.x, b.y), Vector2(a.x, a.y + chip), Vector2(a.x + chip * 1.3, a.y), Vector2(b.x - chip * 1.7, a.y), Vector2(b.x, a.y + chip * 1.3), b]
	on.draw_colored_polygon(shape, Color("2c2036"))
	var places := PackedVector2Array()
	var shades := PackedColorArray()
	var light := SilhouetteRig.rim
	for at: Vector2 in shape:
		var share := (at - a) / box.size
		places.append(Vector2((at.x - a.x) / PICTURE.x + seed_by, 0.03 + share.y * minf(0.4, box.size.y / PICTURE.y)))
		var turned := clampf(0.5 + (share.x - 0.5) * SilhouetteRig.sun.x + (share.y - 0.5) * SilhouetteRig.sun.y, 0.0, 1.0)
		shades.append(Color(light * lerpf(0.7, 1.5, turned), 1.0))
	on.draw_polygon(shape, shades, places, GRAIN)
	on.draw_polyline(shape.slice(1, 5), Color(light, 0.9), 2.5, true)
	var side := 0 if SilhouetteRig.sun.x < 0.0 else 4
	on.draw_line(shape[side], shape[side + 1], Color(light, 0.55), 2.0, true)
	on.draw_line(Vector2(a.x, b.y - 2.0), Vector2(b.x, b.y - 2.0), Color(0.03, 0.01, 0.05, 0.6), 5.0)


## The round eye carved on every stone that can move.
static func eye(on: CanvasItem, at: Vector2, size: float) -> void:
	for ring: float in [1.0, 0.58]:
		on.draw_arc(at + Vector2(1.2, 1.4), size * ring, 0, TAU, 28, Color(0.03, 0.01, 0.05, 0.7), 3.2, true)
		on.draw_arc(at, size * ring, 0, TAU, 28, Color(SilhouetteRig.rim, 0.75), 1.8, true)
