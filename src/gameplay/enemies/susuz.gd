class_name Susuz
extends CharacterBody2D
## A Susuz: a body that sold its shadow. Deaf to soft steps, deadly in the dark, weak in light.
## SusuzBrain decides; this moves, strikes and poses. Design: game-concept.md, Combat.

signal gone
## It heard something and gets up.
signal brain_woke
signal shook(at: Vector2)
signal sounded(cue: StringName, at: Vector2)

@export var tuning: SusuzTuning
@export var facing: float = -1.0

## Seconds it stands still when a blow lands.
const HOLD := 0.075
## Up to here its body and arms reach: over the highest jump.
const BODY_HEIGHT := 150.0

var brain: SusuzBrain
## Set by the chapter: takes a point in the world, returns whether it is lit.
var is_lit: Callable = func(_point: Vector2) -> bool: return false
## What it hunts, the nearest first: the hero, or a sand shadow that lures it.
var targets: Array[Node2D] = []

## In a memory it is still whoever it was, and does no harm.
var _human: bool = false
var _heard: bool = false
var _heard_at: float = 0.0
var _hold: float = 0.0
var _hit_done: bool = false
var _arm_was_up: bool = false

@onready var rig: SilhouetteRig = $Rig


func _ready() -> void:
	add_to_group(&"susuz")
	brain = _make_brain()
	brain.changed.connect(_on_brain_changed)
	rig.pose = SilhouetteRig.Pose.KNEEL
	rig.crouch = 1.0
	rig.facing = facing
	rig.kind = tuning.look
	rig.scale = Vector2.ONE * tuning.size
	if tuning.size != 1.0:
		var shape := $Shape as CollisionShape2D
		var capsule := (shape.shape as CapsuleShape2D).duplicate() as CapsuleShape2D
		capsule.height *= tuning.size
		capsule.radius *= tuning.size
		shape.shape = capsule
		shape.position.y *= tuning.size


func _make_brain() -> SusuzBrain:
	return SusuzBrain.new(tuning)


## A noise in the world; it hears it when inside the radius.
func hear(at: Vector2, radius: float) -> void:
	if not _human and global_position.distance_to(at) <= radius:
		_heard = true
		_heard_at = at.x


func can_be_hit() -> bool:
	return brain.state != SusuzBrain.State.DISSOLVE and not _human


## Whether somebody at a point can't get past it.
func bars_way(feet: Vector2, rolling: bool) -> bool:
	return not _human and brain.bars_way(rolling) and absf(feet.y - global_position.y) < BODY_HEIGHT


## Turns it into the person it was, or back.
func remember(on: bool) -> void:
	if on == _human or brain.state == SusuzBrain.State.DISSOLVE:
		return
	_human = on
	_heard = false
	set_physics_process(not on)
	set_collision_layer_value(3, not on)
	rig.kind = SilhouetteRig.Kind.VILLAGER if on else tuning.look
	rig.glow = 0.0
	if on:
		rig.pose = SilhouetteRig.Pose.STAND
		rig.crouch = 0.0
		rig.stride = 0.0
		rig.windup = 0.0
		rig.swing = -1.0
	SandBurst.make(self, Vector2(0, -50), Vector2(16, 48), 40)


## A staff blow from a point. Returns whether it hurt: only light lets it.
func take_hit(from: Vector2) -> bool:
	var lit: bool = is_lit.call(global_position + Vector2(0, -50))
	var hurt := brain.take_hit(lit)
	rig.jolt = 1.0 if hurt else 0.35
	_hold = HOLD
	velocity.x = signf(global_position.x - from.x) * (tuning.knockback_lit if hurt else tuning.knockback_dark)
	sounded.emit(&"burn" if hurt else &"thud", global_position)
	_heard_at = from.x
	return hurt


func _physics_process(delta: float) -> void:
	if _hold > 0.0: # the blow lands before anything moves again
		_hold -= delta
		return
	var target := _nearest_target()
	var distance := INF if target == null else global_position.distance_to(target.global_position)
	if tuning.bars_way and target and absf(target.global_position.y - global_position.y) < BODY_HEIGHT:
		distance = absf(target.global_position.x - global_position.x) # it never walks under a jump
	var lit: bool = is_lit.call(global_position + Vector2(0, -50))
	brain.tick(delta, _heard, distance)
	_heard = false
	var speed := 0.0
	match brain.state:
		SusuzBrain.State.SEARCH:
			var gap := _heard_at - global_position.x
			if absf(gap) > 24.0:
				facing = signf(gap)
				speed = tuning.search_speed
		SusuzBrain.State.CHASE:
			if target:
				_heard_at = target.global_position.x
				facing = signf(target.global_position.x - global_position.x)
			speed = tuning.chase_speed
		SusuzBrain.State.STRIKE:
			_strike(target)
	if lit:
		speed *= tuning.lit_speed_scale
	if is_on_floor() and not _floor_ahead():
		speed = 0.0
		if brain.is_off_balance(): # it never stumbles over an edge
			velocity.x = 0.0
	velocity.x = move_toward(velocity.x, facing * speed, 900.0 * delta)
	velocity.y += tuning.gravity * delta
	move_and_slide()
	_pose(delta, lit)


func _nearest_target() -> Node2D:
	var best: Node2D = null
	for node: Node2D in targets:
		if not is_instance_valid(node) or not node.visible or (node is Player and (node as Player).state == Player.State.DEAD):
			continue
		# A lure in the light is worth more than the hero in the dark.
		if node is SandLure:
			return node
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best


func _floor_ahead() -> bool:
	var from := global_position + Vector2(facing * 30.0, -10.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 70), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _strike(target: Node2D) -> void:
	if _hit_done or target is not Player:
		return
	var gap := target.global_position - global_position
	if absf(gap.y) < tuning.strike_height and gap.x * facing > -16.0 and absf(gap.x) < tuning.strike_reach:
		var hero := target as Player
		if _is_walled(target):
			return
		if hero.is_rolling_clear():
			_hit_done = true
			brain.opening = tuning.off_balance
			rig.jolt = 0.8
			velocity.x = facing * tuning.stumble
			hero.slipped.emit()
			return
		_hit_done = hero.take_hit(global_position)


## A wall between the two takes the blow.
func _is_walled(target: Node2D) -> bool:
	var up := Vector2(0, -64)
	var look := PhysicsRayQueryParameters2D.create(global_position + up, target.global_position + up, 1)
	return not get_world_2d().direct_space_state.intersect_ray(look).is_empty()


func _on_brain_changed(from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	match to:
		SusuzBrain.State.SEARCH:
			if from == SusuzBrain.State.DORMANT:
				sounded.emit(&"wake", global_position)
				brain_woke.emit()
		SusuzBrain.State.WINDUP:
			sounded.emit(&"growl", global_position)
		SusuzBrain.State.STRIKE:
			_hit_done = false
			sounded.emit(&"swing", global_position)
			if tuning.shockwave:
				sounded.emit(&"quake", global_position)
				shook.emit(global_position)
		SusuzBrain.State.DISSOLVE:
			set_collision_layer_value(3, false)
			sounded.emit(&"dissolve", global_position)
			var grains := SandBurst.make(self, Vector2(0, -60) * tuning.size, Vector2(20, 55) * tuning.size, int(90 * tuning.size))
			grains.finished.connect(grains.queue_free)
			gone.emit()


func _pose(delta: float, lit: bool) -> void:
	var state := brain.state
	if tuning.bars_way and brain.is_arm_up() and not _arm_was_up: # now there is room to roll through
		DustPuff.sparks(get_parent().get_parent(), global_position + Vector2(-facing * 6.0, -112.0), facing)
		sounded.emit(&"swing", global_position)
	_arm_was_up = brain.is_arm_up()
	var down := state == SusuzBrain.State.DORMANT
	rig.facing = facing
	rig.pose = SilhouetteRig.Pose.STAND
	rig.crouch = move_toward(rig.crouch, 1.0 if down else 0.55 if state == SusuzBrain.State.STAGGER else 0.0, delta * (1.2 if down else 2.4))
	rig.stride = move_toward(rig.stride, clampf(absf(velocity.x) / tuning.chase_speed, 0.0, 1.0), delta * 4.0)
	rig.advance(delta * velocity.x)
	rig.windup = clampf(brain.time_in_state / tuning.windup_time * 1.4, 0.0, 1.0) if state == SusuzBrain.State.WINDUP else 0.0
	rig.swing = clampf(brain.time_in_state / tuning.strike_time, 0.0, 1.0) if state == SusuzBrain.State.STRIKE else 1.0 if state == SusuzBrain.State.RECOVER and brain.time_in_state < 0.3 else -1.0
	var burning := 1.0 if state in [SusuzBrain.State.STAGGER, SusuzBrain.State.DISSOLVE] else 0.6 if lit else 0.0
	burning = maxf(burning, 0.55 * (1.0 - brain.health / float(tuning.health))) # wounds stay lit
	rig.glow = move_toward(rig.glow, burning, delta * 3.0)
	if state == SusuzBrain.State.DISSOLVE:
		rig.fade = maxf(0.0, 1.0 - brain.time_in_state / tuning.dissolve_time)
		if rig.fade <= 0.0:
			set_physics_process(false)
			visible = false
