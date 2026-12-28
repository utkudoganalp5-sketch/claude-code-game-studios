class_name MirrorGlass
extends Node2D
## The live picture in a standing mirror: the hero, the hero a moment too late, or somebody who
## once stood here. The node lies on a WorldProp of kind MIRROR.

enum Shows { HERO, LATE, ELI }

const NEAR := 330.0
const LATE_BY := 34

@export var shows: Shows = Shows.HERO

var hero: Player
var _rig: SilhouetteRig
var _past: Array[Array] = []
var _seen: float = 0.0


func _ready() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	z_index = -1
	_rig = SilhouetteRig.new()
	_rig.kind = SilhouetteRig.Kind.KEREM if shows == Shows.ELI else SilhouetteRig.Kind.HERO
	_rig.casts = false
	_rig.has_lamp = shows == Shows.ELI
	_rig.modulate = Color(0.78, 0.92, 1.0, 0.85)
	_rig.scale = Vector2.ONE * 0.96
	add_child(_rig)
	visible = false


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	var gap := hero.global_position.x - global_position.x
	visible = absf(gap) < NEAR and absf(hero.global_position.y - global_position.y) < 200.0
	if not visible:
		_past.clear()
		return
	if shows == Shows.ELI: # he looks out, then turns and goes on with his round
		_seen += delta * float(absf(gap) < 120.0)
		var gone := maxf(0.0, _seen - 1.1)
		_rig.facing = 1.0
		_rig.stride = clampf(gone * 2.0, 0.0, 0.5)
		_rig.advance(delta * 55.0 * _rig.stride * 2.0)
		_rig.position = Vector2(-8.0 + gone * 55.0, -12.0)
		_rig.fade = 1.0
		return
	_past.append([gap, hero.global_position.y - global_position.y, hero.rig.snapshot()])
	var back := LATE_BY if shows == Shows.LATE else 0
	while _past.size() > back + 1:
		_past.pop_front()
	var now: Array = _past[0]
	_rig.position = Vector2(float(now[0]) * 0.92, float(now[1]) - 12.0)
	_rig.take(now[2])


func _draw() -> void:
	var glass := PackedVector2Array([Vector2(-41, -16)])
	for i: int in 13:
		glass.append(Vector2(0, -209) + Vector2.from_angle(PI + i * PI / 12.0) * 41.0)
	glass.append(Vector2(41, -16))
	draw_colored_polygon(glass, Color(0.16, 0.24, 0.33, 0.96))
