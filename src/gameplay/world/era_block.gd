class_name EraBlock
extends StaticBody2D
## Something solid that stands in one time only: in the memory, or now. In the other time its
## outline is left, so the way can be planned. The node sits on the middle of its top edge.

enum Era { NOW, THEN }
enum Look { PLANKS, WALL, HEAP, SLAB }

@export var era: Era = Era.THEN
@export var look: Look = Look.PLANKS
@export var size: Vector2 = Vector2(260, 16)

var is_here: bool = false
var _shown: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group(&"era")
	z_index = 1
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position.y = size.y * 0.5
	add_child(_shape)
	set_era(false)
	_shown = float(is_here)


## Called by the chapter when the time turns.
func set_era(memory: bool) -> void:
	is_here = memory == (era == Era.THEN)
	_shape.set_deferred(&"disabled", not is_here)


## Its solid box in the world.
func box() -> Rect2:
	return Rect2(global_position - Vector2(size.x * 0.5, 0), size)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, float(is_here), delta * 3.5)
	if OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	var half := size.x * 0.5
	var tint := Color(1.0, 0.8, 0.45) if era == Era.THEN else Color(0.45, 0.85, 0.85)
	if _shown < 1.0:
		var trace := Color(tint, 0.5 * (1.0 - _shown))
		var corners: Array[Vector2] = [Vector2(-half, 0), Vector2(half, 0), Vector2(half, size.y), Vector2(-half, size.y)]
		for i: int in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], trace, 2.0, 9.0)
	if _shown <= 0.0:
		return
	var ink := Color(SilhouetteRig.INK, _shown)
	var rim := Color(tint, 0.9 * _shown)
	match look:
		Look.PLANKS:
			var count := int(size.x / 26.0)
			for i: int in count:
				draw_rect(Rect2(-half + i * size.x / count, 0, size.x / count - 3.0, 11), ink)
			draw_line(Vector2(-half, 13), Vector2(half, 13), ink, 5.0)
			draw_line(Vector2(-half, 0), Vector2(half, 0), rim, 2.5)
		Look.WALL:
			draw_rect(Rect2(-half, 0, size.x, size.y), ink)
			for row: int in int(size.y / 24.0):
				draw_line(Vector2(-half, row * 24.0 + 24.0), Vector2(half, row * 24.0 + 24.0), Color(tint, 0.13 * _shown), 1.5)
				var x := -half + (12.0 if row % 2 else 32.0)
				while x < half:
					draw_line(Vector2(x, row * 24.0), Vector2(x, row * 24.0 + 24.0), Color(tint, 0.13 * _shown), 1.5)
					x += 40.0
			draw_polyline([Vector2(-half, size.y), Vector2(-half, 0), Vector2(half, 0)], rim, 2.5)
		Look.HEAP:
			var ridge := PackedVector2Array()
			for i: int in 21:
				var t := i / 20.0
				ridge.append(Vector2(lerpf(-half - 34.0, half + 34.0, t), size.y - pow(sin(t * PI), 0.45) * size.y))
			draw_colored_polygon(ridge, ink)
			draw_polyline(ridge, rim, 2.5, true)
		Look.SLAB:
			draw_colored_polygon([Vector2(-half, 0), Vector2(half, 0), Vector2(half - 12, size.y), Vector2(4, size.y + 16), Vector2(-half + 16, size.y - 3)], ink)
			draw_line(Vector2(-half, 0), Vector2(half, 0), rim, 3.0)
