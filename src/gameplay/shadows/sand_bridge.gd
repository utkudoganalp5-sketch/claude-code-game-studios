class_name SandBridge
extends Node2D
## The bridge Kerem once crossed, woken from his trace. Each plank holds only while light
## touches it. Read wrong, the middle is a lie: it looks whole and carries nothing.

const PLANK := 40.0

@export var length: float = 520.0
@export var sag: float = 26.0
## Seconds a plank still holds after the light left it.
@export var linger: float = 0.55
@export var false_planks: int = 4

## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
var awake: bool = false
var truthful: bool = true

var _hold: PackedFloat32Array = PackedFloat32Array()
var _shapes: Array[CollisionShape2D] = []
var _clock: float = 0.0


func _ready() -> void:
	z_index = 1
	for i: int in plank_count():
		var body := StaticBody2D.new()
		body.position = plank_at(i)
		# Along the curve, so that a slow walk doesn't catch on the next plank's edge.
		body.rotation = atan(cos((i + 0.5) / plank_count() * PI) * PI * sag / length)
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(PLANK + 2.0, 12.0)
		shape.shape = box
		shape.disabled = true
		body.add_child(shape)
		add_child(body)
		_shapes.append(shape)
		_hold.append(0.0)


func plank_count() -> int:
	return int(length / PLANK)


## The top middle of a plank, relative to the bridge.
func plank_at(i: int) -> Vector2:
	var t := (i + 0.5) / plank_count()
	return Vector2(t * length, 6.0 + sin(t * PI) * sag)


## True for the planks that carry nothing after a wrong reading.
func is_false_plank(i: int) -> bool:
	return not truthful and absi(i * 2 + 1 - plank_count()) < false_planks


## Back to loose sand, so its trace can be read again.
func sleep() -> void:
	awake = false
	_hold.fill(0.0)
	for shape: CollisionShape2D in _shapes:
		shape.set_deferred(&"disabled", true)
	queue_redraw()


func wake(right: bool) -> void:
	awake = true
	truthful = right


func _physics_process(delta: float) -> void:
	if not awake:
		return
	for i: int in _hold.size():
		var lit: bool = is_lit.call(to_global(plank_at(i)))
		_hold[i] = linger if lit else maxf(0.0, _hold[i] - delta)
		var off := _hold[i] <= 0.0 or is_false_plank(i)
		if _shapes[i].disabled != off:
			_shapes[i].set_deferred(&"disabled", off)


func _process(delta: float) -> void:
	_clock += delta
	if awake and OnScreen.near(self):
		queue_redraw()


func _draw() -> void:
	if not awake:
		return
	for i: int in _hold.size():
		var hold := clampf(_hold[i] / linger, 0.0, 1.0)
		var at := plank_at(i)
		var sand := Color(1.0, 0.82, 0.5, lerpf(0.13, 0.96, hold))
		var drop := (1.0 - hold) * 9.0
		draw_rect(Rect2(at.x - PLANK * 0.5 + 1.5, at.y - 6.0 + drop, PLANK - 3.0, 9.0), sand)
		draw_rect(Rect2(at.x - PLANK * 0.5 + 1.5, at.y + 2.0 + drop, PLANK - 3.0, 9.0), Color(0.3, 0.13, 0.13, sand.a))
		if is_false_plank(i): # the lie shows to whoever looks: it never stops trickling
			for k: int in 3:
				var fall := fmod(_clock * 60.0 + k * 17.0 + i * 9.0, 50.0)
				draw_circle(Vector2(at.x - 12.0 + k * 12.0, at.y + 8.0 + fall), 1.8, Color(sand, sand.a * (1.0 - fall / 50.0)))
	for side: int in 2: # ropes
		var rope := PackedVector2Array()
		for i: int in 25:
			var t := i / 24.0
			rope.append(Vector2(t * length, (-44.0 if side == 0 else 0.0) + sin(t * PI) * sag * (1.5 if side == 0 else 1.0)))
		draw_polyline(rope, Color(0.3, 0.13, 0.13, 0.75), 3.0, true)
