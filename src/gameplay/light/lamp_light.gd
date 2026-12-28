class_name LampLight
extends LightShaft
## The round light of a lamp that somebody carries. The node sits at their feet; width is how
## far across it reaches. The wind can blow it out.

const FLAME := Vector2(18, -46)

static var _glow: GradientTexture2D

var _flicker: float = 0.0


func _ready() -> void:
	super()
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 128
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		var ramp := Gradient.new()
		ramp.offsets = [0.0, 0.16, 0.5, 1.0]
		ramp.colors = [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)]
		_glow.gradient = ramp


func _process(delta: float) -> void:
	_flicker += delta
	super(delta)


## True when a point in the world stands in the lamp's light.
func contains(point: Vector2) -> bool:
	if out:
		return false
	var gap := point - global_position
	return absf(gap.x) <= width * 0.5 and gap.y < 70.0 and gap.y > -width


func _draw() -> void:
	var breath := 1.0 + 0.04 * sin(_flicker * 7.0) * sin(_flicker * 3.1)
	var half := width * 0.72 * breath
	draw_texture_rect(_glow, Rect2(FLAME - Vector2(half, half), Vector2(half, half) * 2.0), false, color)
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.07))
	draw_circle(Vector2.ZERO, width * 0.5 * breath, Color(color, color.a * 0.5))
	draw_set_transform(Vector2.ZERO)
