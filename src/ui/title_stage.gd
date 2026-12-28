class_name TitleStage
extends Node2D
## The picture behind the title: the camp on the morning Eli was gone, the hero at the dying
## fire, and one line of tracks leading away. Once the story has ended, Eli stands there again.

## How the tracks run: where they start, how far apart, how many.
@export var tracks_from: float = 80.0
@export var step: float = 34.0
@export var steps: int = 26

@onready var _hero: SilhouetteRig = $Hero
@onready var _eli: SilhouetteRig = $Eli


## home: whether Eli is back.
func show_story(home: bool) -> void:
	_eli.visible = home
	_hero.facing = 1.0
	_hero.reset_scarf()
	queue_redraw()


func _draw() -> void:
	for i: int in steps:
		var far := i / float(steps)
		var at := Vector2(tracks_from + i * step, 1.0 - WorldGround.swell(tracks_from + i * step) + (1.5 if i % 2 else 4.5))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 7.5, Color(0.1, 0.05, 0.12, 0.9 * (1.0 - far)))
		draw_circle(Vector2(-9.0, 0.0), 4.0, Color(0.1, 0.05, 0.12, 0.9 * (1.0 - far)))
	draw_set_transform(Vector2.ZERO)
