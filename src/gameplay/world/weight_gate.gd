class_name WeightGate
extends Node2D
## A pressure stone and the slab gate it lifts. It falls again when the weight leaves.
## The node sits on the pressure stone.

signal sounded(cue: StringName)

@export var gate_offset: float = 360.0
@export var height: float = 250.0
@export var open_rate: float = 1.1
@export var close_rate: float = 0.55
@export var reach: float = 46.0

var hero: Player
var holder: SandHolder
var opened: float = 0.0
var _pressed: bool = false
var _slab: AnimatableBody2D


func _ready() -> void:
	_slab = AnimatableBody2D.new()
	_slab.sync_to_physics = false
	_slab.position = Vector2(gate_offset, 0)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(40, height)
	shape.shape = box
	shape.position.y = -height * 0.5
	_slab.add_child(shape)
	add_child(_slab)


func reset() -> void:
	opened = 0.0


func _physics_process(delta: float) -> void:
	var was := _pressed
	_pressed = _is_pressed()
	if _pressed and not was:
		sounded.emit(&"stone")
	var beneath := absf(hero.global_position.x - _slab.global_position.x) < 46.0 and hero.global_position.y > global_position.y - height
	var before := opened
	if _pressed:
		opened = minf(1.0, opened + open_rate * delta)
	elif not beneath: # it never crushes anyone
		opened = maxf(0.0, opened - close_rate * delta)
	if opened != before:
		_slab.position.y = -ease(opened, -1.8) * (height - 30.0)
		if before == 0.0 or opened == 0.0:
			sounded.emit(&"gate")
	if OnScreen.near(self):
		queue_redraw()


func _is_pressed() -> bool:
	return (hero.is_on_floor() and _on_stone(hero)) or (holder.is_solid() and _on_stone(holder))


func _on_stone(body: Node2D) -> bool:
	return absf(body.global_position.x - global_position.x) < reach and absf(body.global_position.y - global_position.y) < 24.0


func _draw() -> void:
	var rim := Color(1.0, 0.76, 0.44, 0.9)
	var ink := Color("241a30")
	_draw_trigger(ink, rim)
	# A groove runs to the gate and lights up as it opens, so cause and effect are seen.
	draw_line(Vector2(reach, 9), Vector2(gate_offset - 30.0, 9), Color(1.0, 0.76, 0.44, 0.25), 4.0)
	draw_line(Vector2(reach, 9), Vector2(lerpf(reach, gate_offset - 30.0, opened), 9), Color(1.0, 0.85, 0.5), 4.0)
	draw_rect(Rect2(gate_offset - 44, -height - 260, 88, 268), Color("1a1226"))
	var top := _slab.position + Vector2(-20, -height)
	draw_rect(Rect2(top, Vector2(40, height)), ink)
	draw_rect(Rect2(top, Vector2(40, height)), Color(rim, 0.45), false, 2.5)
	for ring: float in [15.0, 8.0]:
		draw_arc(_slab.position + Vector2(0, -height * 0.5), ring, 0, TAU, 20, rim, 2.0)


func _draw_trigger(ink: Color, rim: Color) -> void:
	var sink := 5.0 if _pressed else 0.0
	draw_rect(Rect2(-reach, -8.0 + sink, reach * 2.0, 14.0), ink)
	draw_line(Vector2(-reach, -8.0 + sink), Vector2(reach, -8.0 + sink), rim, 3.0)
