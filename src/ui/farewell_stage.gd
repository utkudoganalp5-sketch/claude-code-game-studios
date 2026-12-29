class_name FarewellStage
extends Node2D
## The last picture of the world: two brothers walk away over the dunes, and the tracks they leave.
## Who throws a shadow, and who walks ahead, tells how the story ended.

@export var walk_speed: float = 84.0
@export var camera_speed: float = 63.0
## The merchant is in more of a hurry: somebody small is waiting.
@export var merchant_haste: float = 1.35
@export var stride: float = 0.45
@export var print_every: float = 30.0

var _prints: Array[Vector2] = []
var _next: Dictionary[SilhouetteRig, float] = {}

@onready var _hero: SilhouetteRig = $Hero
@onready var _eli: SilhouetteRig = $Eli
@onready var _merchant: SilhouetteRig = $Merchant
@onready var _camera: Camera2D = $Camera
@onready var _trail: Node2D = $Trail


func _ready() -> void:
	_trail.draw.connect(_draw_trail)


func show_ending(ending: String) -> void:
	_hero.casts = ending != "give"
	_eli.casts = ending != "stay"
	_merchant.visible = ending == "all"
	_merchant.redeemed = true
	if ending == "give": # he walks on, and does not know who follows
		_eli.position.x += 110.0
	for who: SilhouetteRig in [_hero, _eli, _merchant]:
		who.stride = stride
		who.reset_scarf()
		_next[who] = who.position.x


func _process(delta: float) -> void:
	_camera.position.x += camera_speed * delta
	for who: SilhouetteRig in _next:
		if not who.visible:
			continue
		var step := walk_speed * delta * (merchant_haste if who == _merchant else 1.0)
		who.position.x += step
		who.advance(step)
		if who.position.x >= _next[who]:
			_next[who] += print_every
			_prints.append(Vector2(who.position.x - 12.0, 3.0 + fposmod(_prints.size() * 2.7, 4.0)))
			_trail.queue_redraw()


func _draw_trail() -> void:
	for at: Vector2 in _prints:
		_trail.draw_set_transform(at + Vector2(0.0, -WorldGround.swell(at.x)), 0.0, Vector2(1.0, 0.32))
		_trail.draw_circle(Vector2.ZERO, 6.5, Color(0.1, 0.05, 0.12, 0.8))
		_trail.draw_circle(Vector2(-8.0, 0.0), 3.8, Color(0.1, 0.05, 0.12, 0.8))
	_trail.draw_set_transform(Vector2.ZERO)
