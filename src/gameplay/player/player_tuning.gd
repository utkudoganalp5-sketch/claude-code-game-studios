class_name PlayerTuning
extends Resource
## Every number of the hero's movement and fight. Edited in assets/data/player_tuning.tres.
## Design: design/gdd/game-concept.md, Combat.

@export_group("Move")
@export var run_speed: float = 235.0
@export var sneak_speed: float = 95.0
@export var acceleration: float = 1500.0
@export var friction: float = 1900.0
@export var air_control: float = 0.65
@export_group("Jump")
@export var jump_velocity: float = 640.0
@export var gravity: float = 1550.0
@export var fall_gravity_scale: float = 1.25
@export var jump_cut: float = 0.5
@export var coyote_time: float = 0.11
@export var buffer_time: float = 0.13
@export_group("Roll")
@export var roll_speed: float = 400.0
@export var roll_time: float = 0.42
@export var roll_safe_time: float = 0.32
@export var roll_cooldown: float = 0.28
## How high the rolling body is, and how hard a roll into a body that won't give way throws it back.
@export var roll_height: float = 42.0
@export var bump_speed: float = 190.0
## How near a foe's middle the hero gets while it stands in the way.
@export var body_gap: float = 36.0
@export_group("Staff")
@export var attack_time: float = 0.44
@export var attack_hit_from: float = 0.13
@export var attack_hit_to: float = 0.27
@export var attack_reach: float = 92.0
@export var attack_step: float = 120.0
## Seconds the body stops when the staff wounds, when it meets something hard, and when hit.
@export var hold_hit: float = 0.075
@export var hold_hard: float = 0.045
@export var hold_hurt: float = 0.07
@export_group("Health")
@export var health: int = 2
@export var hurt_time: float = 0.5
@export var safe_after_hit: float = 1.1
@export var heal_after: float = 6.0
@export_group("Noise, in pixels heard")
@export var noise_run: float = 340.0
@export var noise_land: float = 260.0
@export var noise_attack: float = 300.0
