class_name LightLock
extends WeightGate
## A gate with a sun seal: it stands open while light touches the seal.
## The node is the seal, on the ground.

const SEAL := Vector2(0, -34)

## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false


func _is_pressed() -> bool:
	return is_lit.call(global_position + SEAL)


func _draw_trigger(ink: Color, rim: Color) -> void:
	draw_colored_polygon([Vector2(-20, 6), Vector2(-15, -62), Vector2(0, -72), Vector2(15, -62), Vector2(20, 6)], ink)
	var glow := Color(rim, 1.0 if _pressed else 0.45)
	draw_circle(SEAL, 7.0, glow)
	for i: int in 8:
		var out := Vector2.from_angle(i * TAU / 8.0)
		draw_line(SEAL + out * 10.0, SEAL + out * 15.0, glow, 2.0)
