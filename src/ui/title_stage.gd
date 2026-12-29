class_name TitleStage
extends Node2D
## The picture behind the title: the camp on the morning Eli was gone, the hero at the dying
## fire, and one line of tracks leading away. Once the story has ended, Eli is there again, and
## who still has a shadow shows how it ended.

## How the tracks run: where they start, how far apart, how many.
@export var tracks_from: float = 80.0
@export var step: float = 34.0
@export var steps: int = 26

## Where the found animals stand, and how far apart.
@export var toys_from: float = -92.0
@export var toys_step: float = 29.0
@export var toys_size: float = 0.55

## Where the name stands once the wind has let it be.
@export var name_box: Rect2 = Rect2(170, 24, 130, 36)

var _toys: Array = []
var _name: Array[PackedVector2Array] = []

@onready var _shelf: Node2D = $Toys
@onready var _hero: SilhouetteRig = $Hero
@onready var _eli: SilhouetteRig = $Eli


## ending: how the story ended last, or "" while it has not. Given: he reads the tracks of someone
## he can't see. Stayed: he listens. All read: they stand together, whole.
func show_story(ending: String) -> void:
	_eli.visible = ending != ""
	_eli.casts = ending != "stay"
	_eli.facing = 1.0 if ending != "stay" else -1.0
	_eli.pose = SilhouetteRig.Pose.KNEEL if ending == "give" else SilhouetteRig.Pose.STAND
	_hero.casts = ending != "give"
	_hero.facing = 1.0
	_hero.reset_scarf()
	queue_redraw()


func _ready() -> void:
	_shelf.draw.connect(_draw_toys)
	_shelf.draw.connect(func() -> void: SandName.paint(_shelf, _name, 2.6))


## The carved animals dug out so far, set up in the sand.
func show_keepsakes(ids: Array) -> void:
	_toys = ids
	_shelf.queue_redraw()


## The new name, in the sand before the two of them. Empty for nothing.
func show_name(written: Array) -> void:
	_name = SandName.from_data(written).fitted(name_box)
	_shelf.queue_redraw()


func _draw() -> void:
	for i: int in steps:
		var far := i / float(steps)
		var at := Vector2(tracks_from + i * step, 1.0 - WorldGround.swell(tracks_from + i * step) + (1.5 if i % 2 else 4.5))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 7.5, Color(0.1, 0.05, 0.12, 0.9 * (1.0 - far)))
		draw_circle(Vector2(-9.0, 0.0), 4.0, Color(0.1, 0.05, 0.12, 0.9 * (1.0 - far)))
	draw_set_transform(Vector2.ZERO)


## In front of the ground, small, in a line from the hero to the fire and past it.
func _draw_toys() -> void:
	for i: int in _toys.size():
		var x := toys_from - i * toys_step
		Keepsake.paint(_shelf, _toys[i], Vector2(x, 4.0 - WorldGround.swell(x)), 1.0, toys_size)
