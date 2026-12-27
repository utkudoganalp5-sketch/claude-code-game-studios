@tool
class_name LightShaft
extends Node2D
## A slanted shaft of sun. In it sand shadows are solid and a Susuz is weak. It can sweep.
## The node sits where the light meets the ground. Design: pillar 2, Light is Life.

const TOP := 760.0

@export var width: float = 200.0
@export var slant: float = 150.0
## How far it travels to the right and back; 0 stands still.
@export var sweep: float = 0.0
@export var sweep_period: float = 9.0
@export var color: Color = Color(1.0, 0.68, 0.36, 0.4)

var _time: float = 0.0


func _ready() -> void:
	add_to_group(&"light_shafts")
	z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	if Engine.is_editor_hint():
		return
	var dust := CPUParticles2D.new()
	dust.amount = 26
	dust.lifetime = 5.0
	dust.preprocess = 5.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(width * 0.42, 150.0)
	dust.position = Vector2(-30.0, -170.0)
	dust.gravity = Vector2(4.0, 3.0)
	dust.initial_velocity_max = 9.0
	dust.scale_amount_min = 1.2
	dust.scale_amount_max = 2.8
	dust.color = Color(color.lerp(Color.WHITE, 0.6), 0.5)
	dust.local_coords = true
	add_child(dust)


func _physics_process(delta: float) -> void:
	_time += delta


func _process(_delta: float) -> void:
	if OnScreen.near(self):
		queue_redraw()


## Where the shaft's foot is now, relative to the node.
func offset_at(time: float) -> float:
	if is_zero_approx(sweep):
		return 0.0
	return sweep * (0.5 - 0.5 * cos(time * TAU / sweep_period))


## Starts the sweep again from its left end.
func restart() -> void:
	_time = 0.0


## True when a point in the world stands in the light.
func contains(point: Vector2) -> bool:
	var local := point - global_position
	var centre := offset_at(_time) + local.y / TOP * slant
	return local.y <= 40.0 and local.y >= -TOP and absf(local.x - centre) <= width * 0.5


## True when any of the shafts holds the point.
static func any_contains(shafts: Array[LightShaft], point: Vector2) -> bool:
	for shaft: LightShaft in shafts:
		if shaft.contains(point):
			return true
	return false


func _draw() -> void:
	var x := offset_at(_time)
	if get_child_count() > 0 and get_child(0) is CPUParticles2D:
		(get_child(0) as Node2D).position.x = x - 30.0
	var clear := Color(color, 0.0)
	draw_set_transform(Vector2(x, 3.0), 0.0, Vector2(1.0, 0.045))
	draw_circle(Vector2.ZERO, width * 0.62, Color(color.lerp(Color.WHITE, 0.4), 0.5)) # the pool where it lands
	draw_set_transform(Vector2.ZERO)
	for layer: float in [1.0, 0.72, 0.4]:
		var half := width * 0.5 * layer
		var foot := Color(color, color.a * 0.42)
		var top := Color(color, color.a * 0.2)
		var soft := 26.0 * layer
		var up := Vector2(x - slant, -TOP)
		var down := Vector2(x, 6.0)
		draw_polygon([up + Vector2(-half, 0), up + Vector2(half, 0), down + Vector2(half, 0), down + Vector2(-half, 0)], [top, top, foot, foot])
		draw_polygon([up + Vector2(-half - soft, 0), up + Vector2(-half, 0), down + Vector2(-half, 0), down + Vector2(-half - soft, 0)], [clear, top, foot, clear])
		draw_polygon([up + Vector2(half, 0), up + Vector2(half + soft, 0), down + Vector2(half + soft, 0), down + Vector2(half, 0)], [top, clear, clear, foot])
