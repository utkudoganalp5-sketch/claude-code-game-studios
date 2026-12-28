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

## True while it gives no light.
var out: bool = false:
	set(value):
		out = value
		visible = not out
## How much stronger the beam burns while it calls the hero.
@export var call_strength: float = 1.9

## True while it calls the hero: it burns brighter, before everything, and rings run out of its pool.
var beckons: bool = false:
	set(value):
		beckons = value
		z_index = 1 if value else -1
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
	if out:
		return false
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
	draw_set_transform(Vector2(x, 3.0), 0.0, Vector2(1.0, 0.045))
	draw_circle(Vector2.ZERO, width * 0.62, Color(color.lerp(Color.WHITE, 0.4), 0.5)) # the pool where it lands
	if beckons:
		for i: int in 2:
			var way := fposmod(_time * 0.55 + 0.5 * i, 1.0)
			draw_arc(Vector2(0, 60), width * lerpf(0.3, 0.8, way), 0.0, TAU, 40, Color(1.0, 0.92, 0.7, sin(PI * way)), 16.0)
	draw_set_transform(Vector2.ZERO)
	var up := Vector2(x - slant, -TOP)
	var down := Vector2(x, 6.0)
	for layer: Array in [[1.0, 0.5], [0.6, 0.34], [0.26, 0.2]]: # soft at the sides, so no beam has a hard edge
		var half: float = (width * 0.5 + 30.0) * float(layer[0]) * 1.12
		var foot := Color(color, color.a * float(layer[1]) * 1.7 * (call_strength + 0.35 * sin(_time * 3.2) if beckons else 1.0))
		var mid := Color(color, foot.a * 0.65)
		var top := Color(color, 0.0) # fades out, for the wide shots that show where it begins
		var bend := up.lerp(down, 0.45)
		var side := Vector2(half, 0)
		draw_polygon([up - side, up + side, bend + side, bend - side], [top, top, mid, mid], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], across())
		draw_polygon([bend - side, bend + side, down + side, down - side], [mid, mid, foot, foot], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], across())


static var _across: GradientTexture2D


## A strip that is clear at both sides and full in the middle.
static func across() -> GradientTexture2D:
	if _across == null:
		_across = GradientTexture2D.new()
		_across.width = 64
		_across.height = 4
		var ramp := Gradient.new()
		ramp.offsets = [0.0, 0.18, 0.36, 0.64, 0.82, 1.0]
		ramp.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)]
		_across.gradient = ramp
	return _across
