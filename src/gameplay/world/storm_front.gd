class_name StormFront
extends Node2D
## The wall of the storm. It comes from the left at a runner's pace and takes whoever it reaches.
## Far behind, it hurries; close behind, it holds back a little, so the chase stays tight.

signal caught

@export var speed: float = 196.0
## Extra pace for every pixel beyond the comfortable gap.
@export var hurry: float = 0.16
@export var gap_wanted: float = 520.0
@export var fastest: float = 330.0

var hero: Player
var running: bool = false
var _clock: float = 0.0


## Starts the wall this far behind the hero.
func start(behind: float) -> void:
	global_position = Vector2(hero.global_position.x - behind, hero.global_position.y)
	reset_physics_interpolation()
	running = true
	visible = true


func stop() -> void:
	running = false


func vanish() -> void:
	running = false
	visible = false


## How fast the wall comes when the hero is so far ahead.
func pace(gap: float) -> float:
	return clampf(speed + (gap - gap_wanted) * hurry, speed * 0.88, fastest)


func _physics_process(delta: float) -> void:
	_clock += delta
	if not running or hero == null:
		return
	var gap := hero.global_position.x - global_position.x
	global_position.x += pace(gap) * delta
	global_position.y = lerpf(global_position.y, hero.global_position.y, delta)
	if gap < 24.0 and hero.state != Player.State.DEAD:
		caught.emit()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var body := Color("1c1119")
	for layer: int in 4:
		var line := PackedVector2Array()
		var ahead := 70.0 - layer * 62.0
		for i: int in 23:
			var y := 520.0 - i * 60.0
			line.append(Vector2(ahead + sin(i * 0.9 + _clock * (3.0 + layer)) * 26.0 + sin(i * 2.3 - _clock * 5.0 + layer * 2.0) * 17.0 - pow(absf(y + 60.0) / 300.0, 2.0) * 46.0, y))
		line.append(Vector2(-1900, -860))
		line.append(Vector2(-1900, 520))
		draw_colored_polygon(line, Color(Color("8a5a48").lerp(body, layer / 3.0), 0.42 + 0.17 * layer))
	for i: int in 26: # what it carries
		var turn := _clock * (2.6 + fmod(i * 0.37, 1.0) * 2.0) + i * 1.7
		var at := Vector2(-30.0 + cos(turn) * (60.0 + i * 3.0), 420.0 - fmod(i * 97.0 + _clock * 160.0, 1100.0))
		draw_line(at, at + Vector2(16, -9).rotated(turn), Color(1.0, 0.78, 0.52, 0.5), 3.0)
