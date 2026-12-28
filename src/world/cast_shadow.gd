class_name CastShadow
extends Node2D
## The shadow a piece of scenery throws along the ground, away from the sun. It ends where the
## ground does. Usage: prop.add_child(CastShadow.new()) once the ground is built.

## How much of a thing's height its shadow is long, with the sun low and with it high.
const LONG := 1.05
const SHORT := 0.4
## How far it runs down over the face of the sand.
const DROP := 0.105
const DARK := Color(0.02, 0.01, 0.05, 0.72)
const STEPS := 10

var picture: Texture2D
var place: Rect2
var _way: Vector2 = Vector2.INF
var _reach: Vector2


func _ready() -> void:
	z_index = 3 # over the ground, which is in front of the scenery


func _process(_delta: float) -> void:
	if not SilhouetteRig.sun.is_equal_approx(_way) and OnScreen.near(self):
		_way = SilhouetteRig.sun
		_reach = Vector2.ZERO
		for ground: Node in get_tree().get_nodes_in_group(&"ground"):
			var found := (ground as WorldGround).stretch_at(global_position)
			if found != Vector2.ZERO:
				_reach = found
		queue_redraw()


## Where a shadow goes for every pixel of height, for this sun.
static func lean(sun: Vector2) -> float:
	return -signf(sun.x) * lerpf(SHORT, LONG, clampf(absf(sun.x), 0.0, 1.0)) * smoothstep(0.0, 0.3, absf(sun.x))


func _draw() -> void:
	if _reach == Vector2.ZERO or picture == null:
		return
	var from := _reach.x - global_position.x
	var to := _reach.y - global_position.x
	var slant := lean(_way)
	var tall := -place.position.y
	# In strips from the foot up, each cut off where the ground ends.
	for i: int in STEPS:
		var low := tall * i / STEPS
		var high := tall * (i + 1) / STEPS
		var corners := PackedVector2Array()
		var spots := PackedVector2Array()
		var shades := PackedColorArray()
		for corner: Array in [[low, 0.0], [low, 1.0], [high, 1.0], [high, 0.0]]:
			var height: float = corner[0]
			var free := place.position.x + place.size.x * float(corner[1]) + slant * height
			var x := clampf(free, from, to)
			corners.append(Vector2(x, 2.0 + height * DROP))
			spots.append(Vector2((x - slant * height - place.position.x) / place.size.x, (tall - height) / place.size.y * 0.5))
			shades.append(Color(DARK, DARK.a * (1.0 - 0.8 * height / tall)))
		if absf(corners[1].x - corners[0].x) < 1.0 or absf(corners[2].x - corners[3].x) < 1.0:
			continue
		draw_polygon(corners, shades, spots, picture)
