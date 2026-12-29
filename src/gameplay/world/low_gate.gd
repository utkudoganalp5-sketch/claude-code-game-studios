class_name LowGate
extends StaticBody2D
## A broken wall with a gap at its foot. Only a roll fits through, so no Susuz can follow.
## The node sits on the ground, in the middle of the gap. Design: design/gdd/game-concept.md, Combat.

const PICTURE := preload("res://assets/art/props/broken_pillar.png")
## The painted wall reaches past the solid one by this much on each side.
const OVERHANG := 10.0

## How wide the wall is, how high its top stands, and how high the gap is.
@export var width: float = 100.0
@export var height: float = 300.0
@export var gap: float = 50.0


func _ready() -> void:
	add_to_group(&"low_gate")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, height - gap)
	shape.shape = box
	shape.position.y = -(height + gap) * 0.5
	add_child(shape)
	var half := width * 0.5 + OVERHANG
	# Two stumps behind the hero carry it; between them the sky shows, so the gap reads as a way.
	for side: float in [-1.0, 1.0]:
		add_child(_stone(Rect2(side * (half - 15.0) - 11.0, -gap - 6.0, 22.0, gap + 12.0), Rect2(0.2, 0.1, 0.2, 0.26), 0))
	add_child(_stone(Rect2(-half, -height, half * 2.0, height - gap + 3.0), Rect2(0.15, 0.0, 0.7, 0.43), 1))


## A piece of the painted ruin; part is in shares of the whole sheet.
func _stone(place: Rect2, part: Rect2, layer: int) -> Node2D:
	var stone := Node2D.new()
	stone.z_index = layer
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/prop.gdshader")
	stone.material = paint
	var sheet := PICTURE.get_size()
	stone.draw.connect(func() -> void: stone.draw_texture_rect_region(PICTURE, place, Rect2(part.position * sheet, part.size * sheet), Color(0.0, 1.0, 1.0)))
	return stone
