class_name Halo
extends Node2D
## Light that spills over from something bright: a soft spot that breathes a little.
## Usage: Halo.make(lamp, Vector2(0, -80), 90.0, Color("ffb060"))

var size: float = 80.0
var tint: Color = Color("ffb060")
var flicker: float = 0.12

static var _add: CanvasItemMaterial
var _clock: float = 0.0


static func make(parent: Node2D, at: Vector2, wide: float, colour: Color, unrest: float = 0.12) -> Halo:
	var halo := Halo.new()
	halo.position = at
	halo.size = wide
	halo.tint = colour
	halo.flicker = unrest
	parent.add_child(halo)
	return halo


func _ready() -> void:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _add
	z_index = 2


func _process(delta: float) -> void:
	_clock += delta
	modulate.a = 1.0 + flicker * sin(_clock * 8.3 + position.x) * sin(_clock * 5.1)


func _draw() -> void:
	for layer: Array in [[1.0, 0.42], [0.38, 0.5]]:
		var wide: float = size * float(layer[0])
		draw_texture_rect(DustPuff.texture(), Rect2(-wide, -wide, wide * 2.0, wide * 2.0), false, Color(tint, float(layer[1])))
