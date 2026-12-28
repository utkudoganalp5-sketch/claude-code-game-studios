class_name LightMirror
extends LightShaft
## A bronze mirror that throws moonlight to one of its aims. A blow of the staff turns it.
## One that needs light only shines while another beam rests on it, so mirrors chain.
## The node stands on the ground under the mirror. Design: pillar 2, Light is Life.

signal turned

const HEAD := Vector2(0, -112)
const TALL := 260.0
## How near its aim the light must be before the mirror can be turned again.
const STILL := 90.0

## Where the light can land, relative to the node. The first is where it rests.
@export var aims: PackedVector2Array = PackedVector2Array([Vector2(300, 0)])
## How wide the light is at each aim.
@export var pools: PackedFloat32Array = PackedFloat32Array([220.0])
@export var needs_light: bool = false
## Seconds the light takes to travel to its next aim.
@export var turn_time: float = 0.55

## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
var aim: int = 0
var shining: bool = false
var _spot: Vector2
var _pool: float
var _flash: float = 0.0
var _body: Node2D


func _ready() -> void:
	super()
	if get_child_count() > 0 and get_child(0) is CPUParticles2D:
		get_child(0).queue_free() # the dust of a sun shaft would hang in the wrong place
	_body = Node2D.new()
	_body.z_index = 1
	_body.material = CanvasItemMaterial.new() # its own, or it would glow like the beam
	_body.draw.connect(_draw_body)
	add_child(_body)
	add_to_group(&"struck_by_staff")
	restart()


## Back to its first aim at once.
func restart() -> void:
	super()
	aim = 0
	_spot = aims[0]
	_pool = pools[0]
	shining = not needs_light


## A blow of the staff: on to the next aim.
func strike(_from: Vector2) -> void:
	if _spot.distance_to(aims[aim]) > STILL: # already on its way: a second blow would throw it past its place
		return
	turn_to((aim + 1) % aims.size())


func turn_to(to: int) -> void:
	aim = to
	_flash = 1.0
	turned.emit()


## Where the light rests now, in the world.
func spot() -> Vector2:
	return global_position + _spot


func contains(point: Vector2) -> bool:
	if not shining:
		return false
	var local := point - global_position - _spot
	return absf(local.x) <= _pool * 0.5 and local.y <= 40.0 and local.y >= -TALL


func _physics_process(delta: float) -> void:
	super(delta)
	var share := 1.0 - exp(-4.0 / turn_time * delta)
	_spot = _spot.lerp(aims[aim], share)
	_pool = lerpf(_pool, pools[aim], share)
	_flash = maxf(0.0, _flash - delta * 1.6)
	shining = not needs_light or is_lit.call(global_position + HEAD)


func _process(delta: float) -> void:
	super(delta)
	if OnScreen.near(self):
		_body.queue_redraw()


func _draw() -> void:
	var clear := Color(color, 0.0)
	var foot := Color(color, color.a * (0.5 + 0.5 * _flash))
	if not needs_light: # the ray that feeds it
		for half: float in [17.0, 9.0]:
			draw_polygon([HEAD + Vector2(-150 - half, -TOP), HEAD + Vector2(-150 + half, -TOP), HEAD + Vector2(half, 0), HEAD + Vector2(-half, 0)], [clear, clear, foot, foot])
	if not shining:
		return
	draw_set_transform(_spot + Vector2(0, 3), 0.0, Vector2(1.0, 0.045))
	draw_circle(Vector2.ZERO, _pool * 0.6, Color(color.lerp(Color.WHITE, 0.4), 0.6))
	draw_set_transform(Vector2.ZERO)
	const BANDS := 8
	for layer: Array in [[1.0, 0.75], [0.5, 0.6]]:
		var half := _pool * 0.56 * float(layer[0])
		var end := Color(color, color.a * 0.42 * float(layer[1]) * 1.6)
		for i: int in BANDS: # in bands, because the beam widens and its soft sides must widen with it
			var a := i / float(BANDS)
			var b := (i + 1) / float(BANDS)
			var from := HEAD.lerp(_spot, a)
			var to := HEAD.lerp(_spot, b)
			var wide := lerpf(9.0, half, a)
			var wider := lerpf(9.0, half, b)
			var start := foot.lerp(end, a)
			var stop := foot.lerp(end, b)
			draw_polygon([from + Vector2(-wide, 0), from + Vector2(wide, 0), to + Vector2(wider, 0), to + Vector2(-wider, 0)], [start, start, stop, stop], [Vector2(0, a), Vector2(1, a), Vector2(1, b), Vector2(0, b)], across())
		# A soft column over the pool, so it is seen that whoever stands there is lit.
		draw_polygon([_spot + Vector2(-half * 0.86, -TALL), _spot + Vector2(half * 0.86, -TALL), _spot + Vector2(half, 0), _spot + Vector2(-half, 0)], [clear, clear, end, end], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], across())


func _draw_body() -> void:
	var ink := SilhouetteRig.INK
	var bronze := Color("c98d4a").lerp(Color("fff1cf"), 0.75 * _flash + (0.25 if shining else 0.0))
	_body.draw_colored_polygon([Vector2(-30, 6), Vector2(-8, -22), Vector2(-5, -76), Vector2(5, -76), Vector2(8, -22), Vector2(30, 6)], ink)
	_body.draw_arc(HEAD, 37.0, 0.15 * PI, 0.85 * PI, 18, ink, 6.0)
	# The disc faces half way between the sky and where it throws the light.
	var face := ((_spot - HEAD).normalized() + Vector2(-0.2, -1.0).normalized()).angle()
	_body.draw_set_transform(HEAD, face, Vector2(0.34, 1.0))
	_body.draw_circle(Vector2.ZERO, 33.0, ink)
	_body.draw_circle(Vector2.ZERO, 28.0, bronze)
	_body.draw_arc(Vector2.ZERO, 19.0, 0, TAU, 24, Color(ink, 0.5), 2.5)
	_body.draw_set_transform(Vector2.ZERO)
