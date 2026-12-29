class_name SusuzTuning
extends Resource
## Every number of a Susuz. Edited in assets/data/susuz_tuning.tres.
## Design: design/gdd/game-concept.md, Combat: dangerous in the dark, weak in the light.

@export var health: int = 3
## Drawn and collided this many times larger.
@export var size: float = 1.0
## A blow in the light staggers it only every so many hits; 1 is every hit.
@export var stagger_every: int = 1
@export var gravity: float = 1550.0
@export_group("Senses")
@export var sight_range: float = 150.0
@export var lose_range: float = 620.0
@export var search_time: float = 4.0
@export_group("Move")
@export var search_speed: float = 60.0
@export var chase_speed: float = 118.0
@export var lit_speed_scale: float = 0.45
@export_group("Strike")
@export var strike_range: float = 74.0
@export var strike_reach: float = 100.0
@export var windup_time: float = 0.62
@export var strike_time: float = 0.2
@export var recover_time: float = 0.85
## Seconds longer it stands open when the hero rolls through its blow.
@export var off_balance: float = 0.7
## How far its own missed blow throws it then, in pixels a second.
@export var stumble: float = 0.0
## Stands in the way: nobody walks or rolls through it until it lifts its arm to strike.
@export var bars_way: bool = false
## The part of the windup after which its raised arm leaves room to roll through.
@export_range(0.0, 1.0) var opens_at: float = 0.4
## How many wounds a blow makes while it is off balance.
@export var counter_wounds: int = 2
@export var strike_height: float = 80.0
## A strike also sends a ridge of sand along the ground.
@export var shockwave: bool = false
@export_group("Hit")
@export var stagger_time: float = 0.75
@export var knockback_lit: float = 210.0
@export var knockback_dark: float = 60.0
@export var dissolve_time: float = 1.3
## The figure it wears.
@export var look: SilhouetteRig.Kind = SilhouetteRig.Kind.SUSUZ
