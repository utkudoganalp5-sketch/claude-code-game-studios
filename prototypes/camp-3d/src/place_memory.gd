class_name PlaceMemory
extends PlaceNight
## What every place of the first well shares: bells that make it remember. In the memory bridges stand,
## the sun shines and the Husks are people; when the bell dies away it is all gone again.

## Seconds the change takes to be seen; what is solid changes at once.
const TURN := 0.7
const WARN := 3.0

var bells: Array[Bell3D] = []
var memory: bool = false
var _child: Echo3D
var _hold: float = 0.0
var _left: float = 0.0
var _shown: float = 0.0
var _ring := MeshInstance3D.new()
var _ring_look := ShaderMaterial.new()


## Call first in build().
func remembers() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 2.4)
	_ring.mesh = quad
	_ring_look.shader = load("res://src/fading.gdshader")
	_ring.material_override = _ring_look
	camp.here.add_child(_ring)
	turn(false, 0.0)
	_show(0.0)


func bell(x: float, hold: float = 0.0) -> Bell3D:
	var b := Bell3D.new(camp, x, hold)
	add_child(b)
	bells.append(b)
	b.rung.connect(_on_rung)
	return b


func _on_rung(b: Bell3D) -> void:
	sounds.cue(&"bell" if b.hold == 0.0 else &"bell_small")
	if b.hold > 0.0:
		turn(true, b.hold)
	else:
		turn(not memory, 0.0)


## Turns the time. seconds: how long the memory lasts, 0 for ever.
func turn(to_memory: bool, seconds: float) -> void:
	_hold = seconds
	_left = seconds
	if to_memory != memory and not to_memory:
		sounds.cue(&"forget")
	memory = to_memory
	camp.course.night = not memory
	for b: Course.Block in camp.course.then:
		b.solid = memory
		_free_hero(b)
	for b: Course.Block in camp.course.today:
		b.solid = not memory
		_free_hero(b)
	turned()


## For what a place has of its own that changes with the time.
func turned() -> void:
	pass


## Nobody is walled in by the past: the nearest way out is taken.
func _free_hero(b: Course.Block) -> void:
	var at := hero.position
	if not b.solid or at.x + Figure3D.HALF <= b.box.position.x or at.x - Figure3D.HALF >= b.box.end.x or at.y >= b.box.end.y - 0.06 or at.y + 1.5 <= b.box.position.y:
		return
	if b.box.end.y - at.y < 0.6:
		hero.position.y = b.box.end.y
	else:
		hero.position.x = b.box.position.x - 0.24 if at.x < b.box.get_center().x else b.box.end.x + 0.24


func restore(_from: float) -> void:
	turn(false, 0.0)
	_show(0.0)


func _show(k: float) -> void:
	_shown = k
	camp.set_night(1.0 - k)
	camp.set_memory(k)
	sounds.memory = k


func _exit_tree() -> void:
	sounds.memory = 0.0


func tick(delta: float) -> void:
	super(delta)
	for b: Bell3D in bells:
		b.tick(delta)
	if _shown != float(memory):
		_show(move_toward(_shown, float(memory), delta / TURN))
	if memory and _hold > 0.0 and not story.busy:
		var before := _left
		_left -= delta
		if _left < WARN and ceilf(before) != ceilf(_left):
			sounds.cue(&"heart")
		if _left <= 0.0:
			turn(false, 0.0)
	_ring.visible = memory and _hold > 0.0 and not story.busy
	_ring.position = hero.position + Vector3(0, 0.95, 0.4)
	_ring_look.set_shader_parameter("share", clampf(_left / maxf(_hold, 0.01), 0.0, 1.0))
	_ring_look.set_shader_parameter("hurry", 1.0 if _left < WARN else 0.0)


## Two in a memory made of sand: Eli, and the little one who was you.
func pair(at: float, small: float, way: float = 1.0, small_way: float = -1.0) -> Echo3D:
	echo.appear(at, way)
	var child := small_one()
	child.appear(small, small_way, 0.12)
	return child


## The child. Call it in build() as well, so that nothing is made in the middle of a scene.
func small_one() -> Echo3D:
	if _child == null:
		_child = camp.add_figure(0.56)
		_child.crumbled.connect(sounds.cue.bind(&"dissolve"))
	return _child


# --- the robot

## Walks to a bell and strikes it. Returns true while there is something to do.
func robot_rings(p: Pilot, b: Bell3D) -> bool:
	var gap := b.x - 0.8 - hero.position.x
	if hero.position.x > b.x and hero.position.x < b.x + 1.2:
		gap = b.x + 0.8 - hero.position.x
	if absf(gap) > 0.3:
		p._move(signf(gap) * (1.0 if absf(gap) > 1.2 else 0.5))
		await p._step()
		return true
	var to := signf(b.x - hero.position.x)
	if hero.facing != to:
		p._move(0.5 * to)
		await p._step(0.05)
	p._move(0.0)
	var was := _left
	await p._tap(&"attack")
	await p._step(0.45)
	return was != _left or true
