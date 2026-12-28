@tool
class_name SilhouetteRig
extends Node2D
## A figure drawn in code from a few pose values: the hero, Kerem, a Susuz or a sand shadow.
## The origin is between the feet; it looks right. Its owner sets the pose, it only draws.

enum Kind { HERO, KEREM, SUSUZ, SAND_KEREM, MERCHANT, COLLECTOR, WEIGHER, VILLAGER, SAND_CHILD, ECHO, SHADOW }
enum Pose { STAND, KNEEL, LIE }
## What a figure shows while it speaks: in the head, the back and the eyes.
enum Feeling { CALM, SAD, AFRAID, STERN, CRY }

const INK := Color("120d1c")
const TEAL := Color("2fb3b0")
const RED := Color("e0483a")
const SAND := Color("ffd58a")
const SCARF_POINTS := 8
## The middle of the curled body, and so the height it rolls at.
const BALL := Vector2(0, -26)
## How the head sinks (above 0) or draws back for each Feeling, and how high the hand comes.
const BOWS: Array[float] = [0.0, 0.34, -0.2, -0.08, 0.5]
const HANDS: Array[float] = [0.6, 0.35, 1.0, 0.8, 0.9]
## How much higher the hips are when standing still, on legs that are almost straight.
const TALLER := 4.2
## The hips' height on the move: a walk goes on long legs, a run on softer knees.
const WALK_HIP := 50.6
const RUN_HIP := 48.6
## The bones of a person's leg, how far the two may stretch, and the sole: toe length, ankle height.
const BONE := 24.0
const STRETCH := 46.4
const SOLE := Vector2(10, 5)
## How many moments of the cycle the hips look at, and how far to each side.
const SPREAD := 7
const SPREAD_WIDTH := 0.09
const HUSKS: Array[Kind] = [Kind.SUSUZ, Kind.WEIGHER, Kind.ECHO]
const ROBED: Array[Kind] = [Kind.MERCHANT, Kind.COLLECTOR]
## Sand and shadow have no lit side.
const FLAT: Array[Kind] = [Kind.SAND_KEREM, Kind.SAND_CHILD, Kind.SHADOW]
## The figures that wear a scarf.
const SCARVED: Array[Kind] = [Kind.HERO, Kind.KEREM, Kind.SAND_KEREM, Kind.SAND_CHILD, Kind.ECHO, Kind.SHADOW]

@export var kind: Kind = Kind.HERO
@export var facing: float = 1.0
var pose: Pose = Pose.STAND
var phase: float = 0.0       ## walk cycle, radians
var stride: float = 0.0      ## 0 still, 1 full run
var lean: float = 0.0
var airborne: float = 0.0    ## 0 grounded, 1 in the air
var rise: float = 0.0        ## -1 falling, 1 rising
var spin: float = 0.0        ## roll, radians
var crouch: float = 0.0
var swing: float = -1.0      ## staff or arm strike, 0..1; below 0 none
var windup: float = 0.0      ## Susuz arms raised, 0..1
var tuck: float = 0.0        ## curled into a ball, 0..1, for the roll
var push: float = 0.0        ## leaning on something heavy, 0..1
var jolt: float = 0.0        ## thrown back by a blow given or taken; it settles by itself
var talk: float = 0.0        ## how far the mouth is open
var feeling: Feeling = Feeling.CALM
var glow: float = 0.0        ## light burning through a Susuz, 0..1
var fade: float = 1.0        ## 1 whole, 0 gone; it crumbles upward
var has_staff: bool = true
var wind: float = 1.0
## The light behind every figure; the chapter sets it as day and night change.
static var rim: Color = Color("ffb870")
## Which way the sun stands, on the screen. The sky sets it.
static var sun: Vector2 = Vector2(-0.88, -0.47)

## How far below the feet the ground is, while in the air. Its owner keeps it.
var over_ground: float = 0.0
## Whether it throws a shadow on the sand.
var casts: bool = true
## The merchant sold his own shadow long before he bought anybody's. True once he has it again.
var redeemed: bool = false
@export var has_lamp: bool = false

var _scarf: PackedVector2Array = PackedVector2Array()
var _scarf_old: PackedVector2Array = PackedVector2Array()
var _clock: float = 0.0
var _limb := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _neck := Vector2(0, -80)
var _joint: Vector2
var _lit_pass: bool = false
var _side: float = 1.0
var _bow: float = 0.0
var _gesture: float = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_side = move_toward(_side, signf(facing), delta * 14.0)
	if is_visible_in_tree() and OnScreen.near(self):
		queue_redraw()


# With the body's steps, so the cloth and the figure are interpolated as one.
func _physics_process(delta: float) -> void:
	jolt = move_toward(jolt, 0.0, delta * 4.5)
	_bow = lerpf(_bow, BOWS[feeling] + 0.07 * talk, 1.0 - exp(-delta * 5.0))
	_gesture = lerpf(_gesture, HANDS[feeling] if talk > 0.0 else 0.0, 1.0 - exp(-delta * 4.0))
	if kind in SCARVED and is_visible_in_tree():
		_move_scarf(minf(delta, 0.033))


## Puts the scarf back at the neck, after the figure was moved somewhere else at once.
func reset_scarf() -> void:
	_scarf.clear()
	_side = signf(facing)


## How it stands and moves right now, for whoever will do the same later.
func snapshot() -> PackedFloat32Array:
	return [facing, phase, stride, lean, airborne, rise, spin, crouch, swing, tuck, push]


## Takes on what snapshot gave.
func take(how: PackedFloat32Array) -> void:
	facing = how[0]
	phase = how[1]
	stride = how[2]
	lean = how[3]
	airborne = how[4]
	rise = how[5]
	spin = how[6]
	crouch = how[7]
	swing = how[8]
	tuck = how[9]
	push = how[10]


func height_scale() -> float:
	match kind:
		Kind.KEREM, Kind.SAND_KEREM:
			return 1.13 # the elder brother
		Kind.SAND_CHILD:
			return 0.55
	return 1.0


func _move_scarf(delta: float) -> void:
	var shape := global_transform
	var side := signf(facing) * height_scale()
	var root := shape * (_body_transform() * _neck * Vector2(side, height_scale()))
	if _scarf.size() != SCARF_POINTS or _scarf[0].distance_to(root) > 260.0:
		_scarf.resize(SCARF_POINTS)
		_scarf_old.resize(SCARF_POINTS)
		for i: int in SCARF_POINTS:
			_scarf[i] = root + Vector2(-7.0 * i * signf(facing), 2.0 * i)
			_scarf_old[i] = _scarf[i]
	var gust := -(70.0 + 90.0 * sin(_clock * 1.7) * sin(_clock * 0.6)) * wind
	for i: int in range(1, SCARF_POINTS):
		var now := _scarf[i]
		var push := Vector2(gust * 5.0, 380.0 + 260.0 * sin(_clock * 7.0 + i * 0.9) * wind)
		_scarf[i] = now + (now - _scarf_old[i]) * 0.9 + push * delta * delta
		_scarf_old[i] = now
	_scarf[0] = root
	for _pass: int in 3:
		for i: int in range(1, SCARF_POINTS):
			var gap := _scarf[i] - _scarf[i - 1]
			_scarf[i] = _scarf[i - 1] + gap.normalized() * minf(gap.length(), 7.5 * height_scale())
			_scarf[i].y = minf(_scarf[i].y, maxf(shape.origin.y - 3.0, root.y))


func _body_transform() -> Transform2D:
	if pose == Pose.LIE:
		return Transform2D(-PI * 0.5, Vector2(40, -9))
	if spin != 0.0:
		return Transform2D(0.0, BALL) * Transform2D(spin, Vector2.ZERO) * Transform2D(0.0, -BALL)
	return Transform2D.IDENTITY


func _draw() -> void:
	if fade <= 0.01:
		return
	var ink := INK
	var accent := TEAL
	match kind:
		Kind.KEREM:
			accent = RED
		Kind.SAND_KEREM:
			ink = Color(SAND, 0.9 * fade)
			accent = Color("ff9d5c", fade)
		Kind.SAND_CHILD:
			ink = Color(SAND, 0.9 * fade)
			accent = TEAL
		Kind.VILLAGER:
			accent = Color("8a4a3c")
		Kind.SHADOW:
			ink = Color("07040d")
			accent = Color("7a4ad0")
		Kind.ECHO:
			accent = RED
			ink = INK.lerp(Color("6b3a2c"), glow * 0.7)
		Kind.SUSUZ, Kind.WEIGHER:
			ink = INK.lerp(Color("6b3a2c"), glow * 0.7)
	ink.a *= fade
	_draw_shadow()
	if kind in SCARVED:
		_draw_scarf(Color(accent, fade))
	var size := Vector2(_way(), 1.0) * height_scale()
	if kind == Kind.SAND_KEREM or kind == Kind.SAND_CHILD: # a dark edge, so sand reads against a golden sky
		var edge := Color(0.3, 0.12, 0.1, fade)
		for i: int in 6:
			draw_set_transform_matrix(Transform2D(0.0, Vector2.from_angle(i * TAU / 6.0) * 2.4) * Transform2D(0.0, Vector2.ZERO).scaled(size))
			_draw_person(edge, edge)
	if kind not in [Kind.SAND_KEREM, Kind.SAND_CHILD, Kind.ECHO]: # light catches the side turned to the sun
		draw_set_transform_matrix(Transform2D(0.0, sun * 2.3 if LookSteps.has(8) else Vector2(-1.7, -1.3)) * _figure())
		_lit_pass = true
		var edge := Color(Color("9a6cff") if kind == Kind.SHADOW else rim, 0.85 * fade)
		_draw_kind(edge, edge)
		_lit_pass = false
	draw_set_transform_matrix(_figure())
	_draw_kind(ink, Color(accent, fade))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_kind(ink: Color, accent: Color) -> void:
	match kind:
		Kind.SUSUZ:
			_draw_susuz(ink)
		Kind.MERCHANT, Kind.COLLECTOR:
			_draw_robed(ink)
		Kind.ECHO: # the same body again and again, each fainter, as a voice comes back
			for i: int in [3, 2, 1]:
				var back := Vector2(-15.0 * i - 7.0 * sin(_clock * 1.7 + i), -3.0 * i)
				draw_set_transform_matrix(Transform2D(0.0, back * Vector2(signf(facing), 1.0)) * _figure())
				_draw_susuz(Color(0.22, 0.62, 0.62, (0.34 - 0.08 * i) * fade))
			draw_set_transform_matrix(_figure())
			_draw_susuz(ink)
		Kind.WEIGHER:
			_draw_susuz(ink)
			_draw_scales(ink)
		_:
			_draw_person(ink, accent)


## A limb of two bones from a to b, its joint bent towards the side given by bend.
func _limb_to(a: Vector2, b: Vector2, bone: float, bend: float, from_width: float, to_width: float, ink: Color) -> void:
	var gap := b - a
	var reach := minf(gap.length(), bone * 1.98)
	var dir := gap.normalized() if gap.length() > 0.01 else Vector2.DOWN
	var out := sqrt(maxf(0.0, bone * bone - reach * reach * 0.25))
	var joint := a + dir * reach * 0.5 + dir.orthogonal() * out * bend
	var tip := a + dir * reach
	_joint = joint
	_taper(a, joint, from_width, lerpf(from_width, to_width, 0.45), ink)
	_taper(joint, tip, lerpf(from_width, to_width, 0.45), to_width, ink)


func _taper(a: Vector2, b: Vector2, wa: float, wb: float, ink: Color) -> void:
	var side := (b - a).orthogonal().normalized()
	draw_circle(a, wa * 0.5, ink)
	draw_circle(b, wb * 0.5, ink)
	if (b - a).length() > 0.5:
		_cloth([a + side * wa * 0.5, b + side * wb * 0.5, b - side * wb * 0.5, a - side * wa * 0.5], ink)


## A filled shape with a lit and a dark side, so a body reads as round.
func _cloth(shape: PackedVector2Array, ink: Color, strength: float = 1.0) -> void:
	if _lit_pass or not LookSteps.has(2) or kind in FLAT:
		draw_colored_polygon(shape, ink)
		return
	var middle := Vector2.ZERO
	for at: Vector2 in shape:
		middle += at / shape.size()
	var light := Vector2(sun.x * signf(facing), sun.y)
	var bright := ink.lerp(Color(rim, ink.a), 0.34 * strength)
	var shades := PackedColorArray()
	for at: Vector2 in shape:
		shades.append(ink.lerp(bright, clampf((at - middle).normalized().dot(light) * 0.75 + 0.1, 0.0, 1.0)))
	draw_polygon(shape, shades)


## The body's shadow on the sand: legs, trunk and head, thrown away from the sun, and a soft
## dark spot where the feet touch.
func _draw_shadow() -> void:
	if not casts or (kind == Kind.MERCHANT and not redeemed) or kind in [Kind.SAND_KEREM, Kind.SAND_CHILD] or pose == Pose.LIE or fade < 0.3:
		return
	var near := clampf(1.0 - over_ground / 190.0, 0.0, 1.0) * fade
	if near <= 0.0:
		return
	var tall := (126.0 if kind in ROBED else 116.0 if kind in HUSKS else 97.0) * height_scale() * (1.0 - 0.35 * maxf(crouch, 1.0 if spin != 0.0 or pose == Pose.KNEEL else 0.0))
	var base := Vector2(0, over_ground + 2.0)
	if LookSteps.has(6):
		var slant := CastShadow.lean(sun)
		var on := func(x: float, height: float) -> Vector2: return base + Vector2(x * signf(facing) + slant * (height + over_ground), height * CastShadow.DROP * 1.9)
		var dark := Color(0.02, 0.01, 0.05, 0.8 * near)
		var thin := Color(dark, dark.a * 0.3)
		var hip := tall * 0.48
		if kind in ROBED:
			draw_polygon([on.call(-22, 0), on.call(22, 0), on.call(16, tall * 0.7), on.call(-14, tall * 0.7)], [dark, dark, thin, thin])
		else:
			for i: int in 2:
				var foot := _foot(i).x * height_scale()
				draw_polygon([on.call(foot - 5, 0), on.call(foot + 9, 0), on.call(4, hip), on.call(-5, hip)], [dark, dark, Color(dark, dark.a * 0.6), Color(dark, dark.a * 0.6)])
			draw_polygon([on.call(-10, hip), on.call(9, hip), on.call(12, tall * 0.8), on.call(5, tall), on.call(-7, tall), on.call(-10, tall * 0.8)], [Color(dark, dark.a * 0.6), Color(dark, dark.a * 0.6), thin, Color(thin, 0), Color(thin, 0), thin])
	if LookSteps.has(7):
		var wide := (30.0 if kind in ROBED else 25.0) * height_scale() * (0.6 + 0.4 * near)
		draw_texture_rect(DustPuff.texture(), Rect2(base + Vector2(-wide, -5), Vector2(wide * 2.0, 12)), false, Color(0, 0, 0.02, near))
		draw_texture_rect(DustPuff.texture(), Rect2(base + Vector2(-wide * 0.7, -3), Vector2(wide * 1.4, 8)), false, Color(0, 0, 0.02, near))


## Moves the walk cycle on by a distance on the ground, so a planted foot stays where it is.
func advance(distance: float) -> void:
	var legs := _legs()
	phase += absf(distance) / (_size_now() * _cycle(legs)) * TAU


## Ground covered by both steps of a cycle, for legs that reach so far.
func _cycle(reach: float) -> float:
	return 2.0 * reach / _duty()


## The share of a cycle a foot is on the ground: long in a walk, short in a run.
func _duty() -> float:
	return lerpf(0.61, 0.42, _running())


## 0 while one foot is always down, 1 once both leave the ground between steps.
func _running() -> float:
	return smoothstep(0.55, 1.0, stride)


## How far before and behind the hip a foot lands.
func _legs() -> float:
	var run := clampf(stride, 0.0, 1.0)
	return lerpf(11.0, 31.0, run) if kind in [Kind.SUSUZ, Kind.WEIGHER, Kind.ECHO] else lerpf(18.0, 26.0, run)


func _size_now() -> float:
	return height_scale()


## Where a foot is in its cycle and how it is tipped: x, y and, in z, the angle of the sole.
## Below 0 the toe is up, as the heel strikes; above 0 the heel is up, as the toe pushes off.
func step_at(cycle: float) -> Vector3:
	var run := _running()
	var reach := _legs()
	var duty := _duty()
	var u := fposmod(cycle, 1.0)
	if u < duty:
		var t := u / duty
		return Vector3(reach * (1.0 - 2.0 * t), 0.0, -0.42 * (1.0 - smoothstep(0.0, 0.2, t)) + 0.8 * smoothstep(0.55, 1.0, t))
	var s := (u - duty) / (1.0 - duty)
	var lift := lerpf(6.5, 18.0, run) * sin(PI * pow(s, 0.8))
	return Vector3(lerpf(-reach, reach, smoothstep(-0.1, 1.05, s)), -lift, lerpf(0.8 + 0.5 * run, -0.42, smoothstep(0.1, 0.9, s)))


func _foot(i: int) -> Vector3:
	var rest := Vector3(6.0 - 13.0 * i, 0.0, 0.0)
	var tuck := Vector3(15.0 - 27.0 * i, -20.0 + 16.0 * i + 8.0 * i * minf(0.0, rise), 0.15 + 0.5 * i)
	return rest.lerp(step_at(phase / TAU + 0.5 * i), smoothstep(0.02, 0.22, stride)).lerp(tuck, airborne)


## Where the ankle is over a foot that stands on its heel or its toe.
func _ankle(foot: Vector3, sole: Vector2) -> Vector2:
	if foot.z < 0.0:
		return Vector2(foot.x - 4.0, foot.y) + Vector2(4, -sole.y).rotated(foot.z)
	return Vector2(foot.x + sole.x, foot.y) + Vector2(-sole.x, -sole.y).rotated(foot.z)


## How high the hips can be with both planted legs still reaching the ground. They ride over
## the straight leg like a pendulum, and sink a little while the weight changes feet.
## The dip is spread over the moments around it, so a landing foot never tugs at the body.
func hip_height(at_x: float) -> float:
	var sum := 0.0
	for i: int in SPREAD:
		sum += _reachable(at_x, phase / TAU + (i / float(SPREAD - 1) - 0.5) * 2.0 * SPREAD_WIDTH)
	return sum / SPREAD


func _reachable(at_x: float, cycle: float) -> float:
	var best := lerpf(WALK_HIP, RUN_HIP, _running()) + _bob(cycle * TAU)
	for i: int in 2:
		if fposmod(cycle + 0.5 * i, 1.0) < _duty():
			var ankle := _ankle(step_at(cycle + 0.5 * i), SOLE)
			var side := at_x + 2.0 - 4.0 * i - ankle.x
			best = minf(best, sqrt(maxf(0.0, STRETCH * STRETCH - side * side)) - ankle.y)
	return best


## One leg down to its sole. Returns nothing; the foot turns on heel or toe.
func _leg(hip: Vector2, foot: Vector3, bone: float, wide: Vector2, sole: Vector2, ink: Color) -> void:
	var base := Vector2(foot.x, foot.y)
	var toe := base + Vector2(sole.x, 0)
	var ankle := _ankle(foot, sole)
	if foot.z < 0.0:
		toe = base + Vector2(-4, 0) + Vector2(sole.x + 4.0, 0).rotated(foot.z)
	_limb_to(hip, ankle, bone, 1.0, wide.x, wide.y, ink)
	if LookSteps.has(2) and not _lit_pass and kind in [Kind.HERO, Kind.KEREM]: # cloth wound round the shin
		var dir := (_joint - ankle).normalized()
		for i: int in 3:
			var at := ankle + dir * (4.0 + i * 5.0)
			draw_line(at - dir.orthogonal() * (wide.y * 0.5 + i * 0.5), at + dir.orthogonal() * (wide.y * 0.5 + i * 0.5) + dir * 1.6, Color(0.36, 0.28, 0.3, fade), 1.5)
	var down := Vector2(0, sole.y - 1.0).rotated(foot.z)
	draw_colored_polygon([ankle + Vector2(-wide.y * 0.62, -1).rotated(foot.z), ankle + Vector2(wide.y * 0.55, -1).rotated(foot.z), toe + Vector2(0, -3).rotated(foot.z), toe, ankle + down + Vector2(-wide.y * 0.7, 1).rotated(foot.z)], ink)


## How the hips rise and sink: highest over a planted leg in a walk, in flight in a run.
func _bob(at: float) -> float:
	var run := _running()
	return cos(2.0 * (at - TAU * lerpf(0.31, 0.46, run))) * lerpf(1.2, 2.6, run) * smoothstep(0.02, 0.22, stride) * (1.0 - airborne)


func _draw_person(ink: Color, accent: Color) -> void:
	var run := clampf(stride, 0.0, 1.0)
	var low := maxf(crouch, 1.0 if pose == Pose.KNEEL else 0.0)
	var breath := sin(_clock * 2.1) * 0.9 * (1.0 - run)
	var hip := Vector2(-3.0 * low + 1.5 * run, -47.0 - TALLER * (1.0 - airborne))
	hip.y = lerpf(hip.y, -hip_height(hip.x), smoothstep(0.02, 0.3, stride) * (1.0 - airborne))
	hip.y = lerpf(hip.y, -29.0, low)
	# The staff's blow comes from the legs: weight back, then through and low.
	var back_swing := smoothstep(0.0, 0.2, swing) * (1.0 - smoothstep(0.22, 0.38, swing))
	var through := smoothstep(0.22, 0.42, swing) * (1.0 - smoothstep(0.68, 1.0, swing))
	var strain := push * (sin(_clock * 31.0) * 0.5 if stride < 0.1 else 0.0)
	hip += Vector2(-5.0 * back_swing + 8.0 * through - 21.0 * push + strain, 6.0 * through + 7.0 * push)
	hip = hip.lerp(BALL + Vector2(-15, 7), tuck)
	var tilt := lean + 0.02 + 0.08 * _running() * (1.0 - airborne) + 0.35 * low - 0.24 * back_swing + 0.34 * through + 0.44 * push - 0.3 * jolt + 0.2 * _bow * (1.0 - low)
	tilt = lerpf(tilt, 1.0, tuck)
	var up := Vector2(sin(tilt), -cos(tilt))
	var chest := hip + up * lerpf(35.0 + breath, 23.0, tuck)
	_neck = chest + up * 5.0
	for i: int in [1, 0]:
		var foot := _foot(i)
		if pose == Pose.KNEEL:
			foot = Vector3(13.0 - 35.0 * i, -2.0 * i, 0.9 * i)
		foot.x += (13.0 - 25.0 * i) * through - 16.0 * push
		if push > 0.0 and stride < 0.1: # planted wide against a weight that will not move
			foot.x += (4.0 - 14.0 * i) * push
		foot = foot.lerp(Vector3(BALL.x + 5.0 - 6.0 * i, BALL.y + 17.0 - 3.0 * i, 0.5), tuck)
		_leg(hip + Vector2(2.0 - 4.0 * i, 0), foot, BONE, Vector2(12.0, 6.5), SOLE, ink)
	var back := up.orthogonal() * -1.0
	var flare := (9.0 * run + 5.0 * airborne + 2.0 * sin(_clock * 3.0 + 1.0) * wind) * (1.0 - tuck)
	var hem := 1.0 - 0.7 * tuck # drawn in, so nothing drags
	if LookSteps.has(2): # a cloak behind, that lags and fills with the wind
		var trail := flare * 1.5 + 4.0 * sin(_clock * 2.3) * wind + 6.0 * absf(lean)
		_cloth([chest + Vector2(-3, -5), chest + Vector2(-10, 1), chest.lerp(hip, 0.55) + Vector2(-13 - trail * 0.35, 0), hip + Vector2(-13 - trail, (14 - trail * 0.3) * hem),
			hip + Vector2(-9 - trail * 0.8, (22 - trail * 0.42) * hem), hip + Vector2(-5 - trail * 0.4, 18 * hem), hip + Vector2(0, 22 * hem), hip + Vector2(3, 6)], ink, 0.8)
	_cloth([
		chest + Vector2(-7, -2), chest + Vector2(6, -3), chest + Vector2(9, 9), hip + Vector2(8, 4),
		hip + Vector2(11, 17 * hem), hip + Vector2(1, 14 * hem), hip + Vector2(-9 - flare, (19 - flare * 0.4) * hem), hip + Vector2(-10, 0), chest + Vector2(-9.5, 10),
	], ink)
	var nod := up.rotated(_bow * (1.0 - tuck) + 1.15 * tuck)
	var head := _neck + nod * 12.0 + Vector2(1.5, 0)
	draw_circle(head, 10.2, ink)
	draw_colored_polygon([head + Vector2(-9, -5), head + Vector2(-2, -12.5), head + Vector2(8, -9), head + Vector2(11, -3), head + Vector2(13.5, 2.5), head + Vector2(9.5, 4), head + Vector2(6, 10), head + Vector2(-7, 9)], ink)
	draw_colored_polygon([head + Vector2(-8, -7), head + Vector2(-15, -3), head + Vector2(-12, 2), head + Vector2(-8, 3)], ink) # the knot of the head wrap
	if not _lit_pass and kind in [Kind.HERO, Kind.KEREM, Kind.VILLAGER]:
		_draw_features(head, chest, hip)
	elif not _lit_pass and kind == Kind.SHADOW: # two pale eyes, and nothing else
		for x: float in [4.4, 9.4]:
			draw_circle(head + Vector2(x, -1), 1.9, Color(0.93, 0.88, 1.0, fade * (0.75 + 0.25 * sin(_clock * 3.0))))
	_taper(_neck + back * 6.0, _neck - back * 6.5, 8.0, 7.0, accent)
	_draw_arms(ink, chest, run, low, through)


## What shows when the camera comes near: a face under the wrap, a belt, a fold of cloth.
func _draw_features(head: Vector2, chest: Vector2, hip: Vector2) -> void:
	var skin := Color(0.5, 0.29, 0.2, fade)
	draw_colored_polygon([head + Vector2(3.5, -4), head + Vector2(10.4, -3), head + Vector2(12.4, 1.8), head + Vector2(9.6, 3.2), head + Vector2(8.6, 6.6), head + Vector2(3.0, 6.2), head + Vector2(1.4, 1)], skin)
	var dark := Color(0.08, 0.04, 0.07, fade)
	var shut := fmod(_clock + float(kind) * 1.3, 3.7) < 0.12 or feeling == Feeling.CRY
	if shut:
		draw_line(head + Vector2(5.6, -0.2), head + Vector2(8.8, -0.3), dark, 1.2)
	else:
		var wide := 1.5 if feeling == Feeling.AFRAID else 1.1
		draw_circle(head + Vector2(7.3, -0.7), wide + 0.5, Color(0.93, 0.86, 0.76, fade))
		draw_circle(head + Vector2(7.8, -0.7), 1.0, dark)
	var worry := 1.1 if feeling in [Feeling.SAD, Feeling.AFRAID, Feeling.CRY] else -0.9 if feeling == Feeling.STERN else 0.0
	draw_line(head + Vector2(5.0, -2.9 + worry * 0.4), head + Vector2(9.4, -3.1 - worry), dark, 1.3)
	draw_line(head + Vector2(6.8, 4.4), head + Vector2(9.2, 4.2), Color(0.3, 0.1, 0.1, fade), 1.0 + 2.4 * talk)
	if feeling == Feeling.CRY:
		var run_down := fmod(_clock * 0.9, 1.0)
		draw_circle(head + Vector2(7.6, 0.6 + run_down * 6.0), 0.9, Color(0.8, 0.92, 1.0, fade * (1.0 - run_down)))
	var cloth := Color(0.2, 0.14, 0.27, fade)
	draw_colored_polygon([chest + Vector2(1, 0), chest + Vector2(6.5, 1), chest + Vector2(7.5, 9), hip + Vector2(6, 2), hip + Vector2(1, 1)], cloth)
	draw_line(hip + Vector2(-9, -1), hip + Vector2(8, 2), Color(0.42, 0.26, 0.16, fade), 3.0)
	if not LookSteps.has(2):
		return
	var light := cloth.lerp(Color(rim, fade), 0.3)
	draw_polyline([head + Vector2(-7.5, 4), head + Vector2(-5, -4), head + Vector2(2, -8.5), head + Vector2(9, -5.5)], light, 1.3, true) # folds of the wrap
	draw_polyline([head + Vector2(-8.5, -1), head + Vector2(-3, -8), head + Vector2(3, -10.5)], light, 1.1, true)
	draw_line(chest + Vector2(5.5, 3), hip + Vector2(3, 0), light, 1.2, true)
	draw_line(chest + Vector2(3, 6), hip + Vector2(0, 0), Color(cloth.darkened(0.45), fade), 1.4, true)
	draw_circle(hip + Vector2(4.5, 1.2), 2.1, Color(0.85, 0.6, 0.32, fade)) # buckle
	if kind == Kind.HERO: # a bag on its strap
		draw_line(chest + Vector2(-5, -1), hip + Vector2(6, -6), Color(0.34, 0.2, 0.13, fade), 2.2, true)
		_cloth([hip + Vector2(-11, -5), hip + Vector2(-1, -4), hip + Vector2(0, 7), hip + Vector2(-10, 8)], Color(0.3, 0.18, 0.12, fade), 1.2)
		draw_line(hip + Vector2(-11, -1), hip + Vector2(-1, 0), Color(0.5, 0.32, 0.18, fade), 1.4)


func _draw_arms(ink: Color, chest: Vector2, run: float, low: float, through: float) -> void:
	var shoulder := chest + Vector2(0, 4)
	# Arms go against the legs, and fold as the pace grows.
	var sway := cos(phase - 0.25) * lerpf(14.0, 19.0, _running()) * smoothstep(0.02, 0.5, stride)
	var hand := shoulder + Vector2(13.0 - sway * 0.75, 29.0 - 7.0 * run - maxf(0.0, -sway) * 0.3)
	var other := shoulder + Vector2(-3.0 + sway, 30.0 - 6.0 * run - maxf(0.0, sway) * 0.55)
	if low > 0.5:
		hand = shoulder + Vector2(26, 22)
		other = shoulder + Vector2(18, 30)
	var staff := deg_to_rad(-84.0 + 5.0 * run + 5.0 * _running())
	if _gesture > 0.01 and low < 0.5: # the free hand speaks along
		other = other.lerp(shoulder + Vector2(19.0 + 3.0 * talk, 12.0 - 5.0 * sin(_clock * 2.7) - 4.0 * talk), _gesture)
	if tuck > 0.0:
		hand = hand.lerp(BALL + Vector2(14, 7), tuck)
		other = other.lerp(BALL + Vector2(10, 11), tuck)
		staff = lerp_angle(staff, -2.5, tuck)
	if push > 0.0: # both palms on it, elbows bent, and the staff on the back
		hand = hand.lerp(Vector2(15.0, shoulder.y + 5.0), push)
		other = other.lerp(Vector2(15.0, shoulder.y + 19.0), push)
	if swing >= 0.0:
		var arc := ease(clampf((swing - 0.22) / 0.4, 0.0, 1.0), 0.45)
		var angle := lerpf(-2.5, 0.75, arc)
		if swing < 0.22:
			angle = lerpf(-1.4, -2.5, smoothstep(0.0, 1.0, swing / 0.22))
		angle += 0.35 * smoothstep(0.62, 0.8, swing) * (1.0 - smoothstep(0.8, 1.0, swing)) - 0.6 * jolt # it carries on, or springs back
		angle = lerpf(angle, -1.36, smoothstep(0.84, 1.0, swing))
		hand = shoulder + Vector2.from_angle(angle) * 25.0
		other = shoulder + Vector2.from_angle(angle + 0.25) * 17.0
		staff = angle + 0.12
		if arc > 0.02 and through > 0.0 and not _lit_pass: # the air it cuts: broad at the staff, nothing behind
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			var shades := PackedColorArray()
			var late := 1.0 - smoothstep(0.5, 0.78, swing)
			for i: int in 13:
				var share := i / 12.0
				var a := lerpf(lerpf(-2.38, staff, 1.0 - late), staff, share)
				outer.append(shoulder + Vector2.from_angle(a) * 92.0)
				inner.append(shoulder + Vector2.from_angle(a) * lerpf(91.0, 56.0, share * share))
				shades.append(Color(1.0, 0.92, 0.76, 0.5 * share * share * late * fade))
			for i: int in 12:
				draw_primitive([outer[i], outer[i + 1], inner[i + 1]], [shades[i], shades[i + 1], Color(shades[i + 1], 0.0)], [])
				draw_primitive([outer[i], inner[i + 1], inner[i]], [shades[i], Color(shades[i + 1], 0.0), Color(shades[i], 0.0)], [])
	_limb_to(shoulder, other, 17.0, -1.0, 8.0, 5.5, ink)
	if has_staff and kind in [Kind.HERO, Kind.SHADOW] and pose != Pose.LIE:
		var dir := Vector2.from_angle(staff)
		if push > 0.5:
			dir = Vector2.from_angle(-2.0)
			_taper(shoulder + Vector2(-4, 34), shoulder + Vector2(-4, 34) + dir * 80.0, 4.0, 5.0, ink)
			draw_arc(shoulder + Vector2(-4, 34) + dir * 85.0, 7.0, -4.4, -0.4, 12, ink, 4.0, true)
		elif tuck > 0.5:
			_taper(BALL + Vector2(-16, 14), BALL + Vector2(-4, -24), 4.0, 5.0, ink)
		else:
			_taper(hand - dir * 26.0, hand + dir * 60.0, 4.0, 5.0, ink)
			draw_arc(hand + dir * 65.0 + dir.orthogonal() * 4.0, 7.0, staff - 2.4, staff + 1.6, 12, ink, 4.0, true)
	_limb_to(shoulder, hand, 17.0, -1.0, 8.5, 6.0, ink)
	if LookSteps.has(2) and not _lit_pass and kind in [Kind.HERO, Kind.KEREM, Kind.VILLAGER]:
		draw_circle(hand, 2.9, Color(0.5, 0.29, 0.2, fade))
		if has_lamp:
			draw_line(hand, hand + Vector2(2, 9), INK, 1.6)
			draw_rect(Rect2(hand + Vector2(-4, 9), Vector2(12, 16)), INK)
			draw_rect(Rect2(hand + Vector2(-1.5, 12), Vector2(7, 10)), Color(1.0, 0.8, 0.46, fade))
			draw_texture_rect(DustPuff.texture(), Rect2(hand + Vector2(-44, -30), Vector2(92, 92)), false, Color(1.0, 0.7, 0.36, 0.8 * fade))
		var cuff := hand.lerp(_joint, 0.32)
		var over := (hand - _joint).orthogonal().normalized() * 3.6
		draw_line(cuff - over, cuff + over, Color(0.42, 0.26, 0.16, fade), 2.2)


func _draw_scarf(accent: Color) -> void:
	if _scarf.size() != SCARF_POINTS:
		return
	var inverse := global_transform.affine_inverse()
	for i: int in range(1, SCARF_POINTS):
		var width := lerpf(8.5, 4.0, i / float(SCARF_POINTS)) * height_scale()
		_taper(inverse * _scarf[i - 1], inverse * _scarf[i], width, width - 0.6, accent)


func _draw_susuz(ink: Color) -> void:
	var run := clampf(stride, 0.0, 1.0)
	var low := maxf(crouch, 1.0 if pose == Pose.KNEEL else 0.0)
	var shiver := sin(_clock * 23.0) * 1.2 * (glow + windup)
	var hip := Vector2(-4.0 + shiver - 12.0 * jolt, -60.0 + 34.0 * low - _bob(phase) * 1.2)
	var tilt := lean + 0.42 + 0.5 * low - 0.5 * windup - 0.75 * jolt
	var up := Vector2(sin(tilt), -cos(tilt))
	var chest := hip + up * 46.0
	if kind == Kind.ECHO:
		_neck = chest + up * 6.0
	for i: int in [1, 0]:
		_leg(hip, _foot(i), 32.0, Vector2(9.5, 4.5), Vector2(14, 5), ink)
	_cloth([chest + Vector2(-9, -6), chest + Vector2(9, -7), chest + Vector2(12, 9), hip + Vector2(5, 0), hip + Vector2(-5, 2), chest + Vector2(-13, 10)], ink)
	for i: int in 5: # torn cloth hanging from the back
		var root := chest.lerp(hip, i / 5.0) + Vector2(-9, 2)
		var blow := sin(_clock * 2.4 + i * 1.3) * 5.0 * wind
		_cloth([root + Vector2(0, -6), root + Vector2(5, 6), root + Vector2(-15 - blow - i * 2.0, 26 + i * 3.0)], ink)
	var head := chest + up * 14.0 + Vector2(9, 5)
	_cloth([head + Vector2(-12, 3), head + Vector2(-11, -9), head + Vector2(-1, -15), head + Vector2(10, -9), head + Vector2(17, 3), head + Vector2(11, 13), head + Vector2(2, 9), head + Vector2(-6, 12)], ink)
	if LookSteps.has(2) and not _lit_pass: # dried out: ribs, and a cracked mask
		var bone := ink.lerp(Color(rim, ink.a), 0.4)
		for i: int in 4:
			var at := chest.lerp(hip, 0.14 + i * 0.15)
			draw_line(at + Vector2(-5 + i, 1), at + Vector2(8 - i * 1.5, 4), bone, 1.5, true)
		draw_polyline([head + Vector2(-9, -6), head + Vector2(-3, -8), head + Vector2(0, -3), head + Vector2(4, -7)], bone, 1.2, true)
		draw_line(head + Vector2(3, 6), head + Vector2(11, 7), bone, 1.2, true)
	if not _lit_pass:
		draw_line(head + Vector2(5, -1), head + Vector2(12, 2), Color(1.0, 0.72, 0.4, fade * (0.55 + 0.45 * windup)), 3.0) # one slit where eyes were
	var raise := windup * (1.0 - ease(clampf(swing, 0.0, 1.0), 0.4))
	for i: int in [1, 0]:
		var hang := chest + Vector2(20.0 - 9.0 * i + -cos(phase + PI * i) * 14.0 * run, 58.0 - 30.0 * low)
		var high := chest + Vector2(-6.0 + 22.0 * i, -52.0)
		var hit := chest + Vector2(66.0 - 9.0 * i, 26.0)
		var hand := hang.lerp(high, raise)
		if swing >= 0.0:
			hand = high.lerp(hit, ease(clampf(swing, 0.0, 1.0), 0.4))
		_limb_to(chest + Vector2(2, 0), hand, 38.0, -1.0, 7.0, 3.5, ink)
		var out := (hand - chest).normalized()
		for claw: float in [-0.45, 0.0, 0.45]:
			draw_line(hand, hand + out.rotated(claw) * 13.0, ink, 2.6, true)
	if glow > 0.02 and not _lit_pass: # the light burns out through the cracks
		var fire := Color(1.0, 0.75, 0.35, glow * fade)
		draw_polyline([chest + Vector2(-5, -3), chest + Vector2(3, 5), chest + Vector2(-2, 13), hip + Vector2(1, -8)], fire, 2.6, true)
		draw_polyline([chest + Vector2(8, -2), chest + Vector2(3, 5)], fire, 2.0, true)
		draw_polyline([head + Vector2(-5, -9), head + Vector2(0, -3), head + Vector2(-3, 5)], fire, 2.0, true)


## Someone of the caravan: a long robe that hides the feet, and what they carry. The merchant
## has a turban and a lamp; a Collector a wide hat, no face, and a hook on a pole.
func _draw_robed(ink: Color) -> void:
	var run := clampf(stride, 0.0, 1.0)
	var bob := absf(sin(phase)) * 3.0 * run + sin(_clock * 1.6) * 0.8
	var blow := (sin(_clock * 2.0) * 3.0 + 9.0 * run) * wind
	var neck := Vector2(4.0 + 7.0 * windup - 16.0 * jolt, -98.0 - bob + 4.0 * jolt)
	var sway := sin(phase) * 7.0 * run
	_cloth([
		neck + Vector2(-7, 0), neck + Vector2(7, 0), neck + Vector2(20, 13), Vector2(17, -48), Vector2(24 + sway, 0),
		Vector2(4 + sway * 0.4, -3), Vector2(-20 - blow, 1), Vector2(-36 - blow * 2.0, -7), Vector2(-19, -50), neck + Vector2(-20, 13)], ink)
	if LookSteps.has(2) and not _lit_pass: # folds, a sash and a hem
		var fold := ink.lerp(Color(rim, ink.a), 0.3)
		for i: int in 4:
			var from := neck.lerp(Vector2(0, -48), 0.45) + Vector2(-9 + i * 7, 0)
			draw_line(from, Vector2(-24 - blow + i * 14 + sway * 0.5, -4), fold, 1.3, true)
		var trim := Color(0.62, 0.42, 0.2, fade) if kind == Kind.MERCHANT else Color(0.36, 0.24, 0.6, fade)
		draw_line(Vector2(-18.5, -51), Vector2(16.5, -47), trim, 4.0, true)
		draw_polyline([Vector2(-34 - blow * 2.0, -9), Vector2(-20 - blow, -2), Vector2(4 + sway * 0.4, -6), Vector2(23 + sway, -3)], trim, 2.2, true)
	var head := neck + Vector2(3, -13) + Vector2(3.0 * talk, 1.5 * talk + 8.0 * maxf(0.0, _bow))
	draw_circle(head, 10.5, ink)
	if kind == Kind.MERCHANT:
		draw_set_transform_matrix(_figure() * Transform2D(0.0, head + Vector2(-2, -8)).scaled_local(Vector2(1.25, 0.72)))
		draw_circle(Vector2.ZERO, 14.0, ink)
		draw_set_transform_matrix(_figure())
		draw_colored_polygon([head + Vector2(3, 2), head + Vector2(15, 5), head + Vector2(9, 24), head + Vector2(-3, 12)], ink) # beard
		draw_line(head + Vector2(-9, -9), head + Vector2(9, -12), Color("d99a4a", fade), 2.5)
	else:
		draw_colored_polygon([head + Vector2(-31, -2), head + Vector2(-11, -9), head + Vector2(-5, -27), head + Vector2(8, -25), head + Vector2(13, -9), head + Vector2(33, 1), head + Vector2(0, 2)], ink)
		for i: int in 5: # beads hang where a face would be
			draw_line(head + Vector2(-2 + i * 4, 1), head + Vector2(-1 + i * 4 + sin(_clock * 3.0 + i) * 1.5, 17), Color(0.62, 0.42, 1.0, 0.85 * fade), 1.6)
	var shoulder := neck + Vector2(9, 11)
	var hand := shoulder.lerp(shoulder + Vector2(30, 14), 0.75 + 0.25 * windup) + Vector2(sway * 0.4 + 5.0 * _gesture, 8.0 - 14.0 * windup - _gesture * (9.0 + 4.0 * sin(_clock * 2.3)))
	_limb_to(shoulder, hand, 19.0, -1.0, 13.0, 6.0, ink)
	if kind == Kind.MERCHANT:
		draw_line(hand, hand + Vector2(3, 15), ink, 2.0)
		draw_circle(hand + Vector2(3, 24), 17.0, Color(1.0, 0.7, 0.35, 0.16 * fade))
		draw_rect(Rect2(hand + Vector2(-4, 14), Vector2(14, 19)), ink)
		draw_rect(Rect2(hand + Vector2(-1, 18), Vector2(8, 11)), Color(1.0, 0.78, 0.42, fade))
	else:
		var dir := Vector2.from_angle(lerpf(-1.35, 0.55, windup))
		_taper(hand - dir * 45.0, hand + dir * 62.0, 4.5, 4.0, ink)
		draw_arc(hand + dir * 62.0 + dir.orthogonal() * -11.0, 11.0, dir.angle() - 0.4 * PI, dir.angle() + 0.62 * PI, 14, ink, 4.0, true)


func _way() -> float:
	return _side if absf(_side) > 0.3 else 0.3 * signf(facing)


func _figure() -> Transform2D:
	return Transform2D(0.0, Vector2.ZERO).scaled(Vector2(_way(), 1.0) * height_scale()) * _body_transform()


## The Weigher carries its balance across the shoulders; the pans swing with it.
func _draw_scales(ink: Color) -> void:
	var low := maxf(crouch, 1.0 if pose == Pose.KNEEL else 0.0)
	var middle := Vector2(6.0, -116.0 + 44.0 * low)
	var tip := sin(_clock * 1.3 + phase) * 0.1 + 0.16 * windup
	var arm := Vector2.from_angle(tip) * 52.0
	_taper(middle - arm, middle + arm, 5.0, 5.0, ink)
	for side: float in [-1.0, 1.0]:
		var end := middle + arm * side
		var pan := end + Vector2(sin(_clock * 1.9 + side) * 5.0 - 8.0 * stride, 34)
		draw_line(end, pan + Vector2(-13, 0), ink, 1.6)
		draw_line(end, pan + Vector2(13, 0), ink, 1.6)
		draw_colored_polygon([pan + Vector2(-16, 0), pan + Vector2(16, 0), pan + Vector2(9, 7), pan + Vector2(-9, 7)], ink)
		draw_circle(pan + Vector2(0, -6), 5.5, Color(0.62, 0.42, 1.0, 0.8 * fade))
