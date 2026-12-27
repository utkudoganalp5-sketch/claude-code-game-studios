class_name Chapter
extends Node2D
## Chapter 1, the Camp: wires hero, traces, light, foes, cutscenes and checkpoints together.
## Design: design/gdd/game-concept.md, MVP Definition. Layout lives in chapter_1.tscn.

signal trace_near(on: bool)
signal trace_wanted(trace: TraceData)
signal hint_wanted(text: String)
signal died
signal checkpoint_reached(index: int)
signal finished(remembered: int, total: int)

const SUSUZ := preload("res://src/gameplay/enemies/susuz.tscn")
const GIANT := preload("res://assets/data/giant_tuning.tres")

@export_file("*.json") var data_path: String = "res://assets/data/chapter_1.json"
@export var fall_y: float = 1150.0
@export var storm_from: float = 6400.0
@export var storm_to: float = 14500.0

## How far below the arena floor the way out waits.
const RAMP_DEPTH := 230.0

var save: SaveStore
var sounds: SoundBank
var backdrop: Backdrop
var data: Dictionary
var _shafts: Array[LightShaft] = []
var _spots: Dictionary[String, TraceSpot] = {}
var _traces: Dictionary[String, TraceData] = {}
var _near: TraceSpot
var _seen: Dictionary[String, bool] = {}
var _ending: bool = false
var _dying: bool = false
var _giant: Susuz
var _ramp_home: float = 0.0

@onready var player: Player = $Player
@onready var camera: FollowCamera = $Camera
@onready var cutscenes: CutscenePlayer = $Cutscenes
@onready var _bridge: SandBridge = $Bridge
@onready var _lure: SandLure = $Lure
@onready var _foes: Node2D = $Foes
@onready var _spawns: Node2D = $Spawns
@onready var _checkpoints: Node2D = $Checkpoints
@onready var _caravan: Caravan = $Caravan
@onready var _lure_goal: Marker2D = $LureGoal
@onready var _waves: Node2D = $Waves
@onready var _exit: Marker2D = $Exit
@onready var _arena: Marker2D = $ArenaLine
@onready var _holder: SandHolder = $Holder
@onready var _gate: WeightGate = $Gate
@onready var _gusts: GustZone = $Gusts
@onready var _ramp: WorldGround = $Ramp
@onready var _stones: Node2D = $Stones
@onready var _slabs: Node2D = $Slabs
@onready var _watch: Marker2D = $WatchPoint


## Gives the chapter what it shares with the rest of the game. Call before adding it.
func setup(progress: SaveStore, bank: SoundBank, sky: Backdrop) -> void:
	save = progress
	sounds = bank
	backdrop = sky


func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	for entry: Dictionary in data["traces"]:
		_traces[entry["id"]] = TraceData.from_dict(entry)
	for node: Node in $Shafts.get_children():
		_shafts.append(node as LightShaft)
	for node: Node in $Traces.get_children():
		var spot := node as TraceSpot
		_spots[spot.trace_id] = spot
		spot.reached.connect(_on_spot_reached)
		spot.left.connect(_on_spot_left)
	_bridge.is_lit = _is_lit
	_lure.called.connect(_on_noise)
	_lure.ended.connect(_refresh_targets)
	camera.target = player
	cutscenes.player = player
	cutscenes.camera = camera
	cutscenes.ghost = $Ghost
	cutscenes.cue_wanted.connect(_on_cue)
	_holder.is_lit = _is_lit
	_gate.hero = player
	_gate.holder = _holder
	_gate.sounded.connect(_play_near.bind(_gate))
	for stone: PushStone in _stones.get_children():
		stone.sounded.connect(sounds.play)
	for slab: CrumbleSlab in _slabs.get_children():
		slab.hero = player
		slab.sounded.connect(sounds.play)
	_ramp_home = _ramp.position.y
	player.noise_made.connect(_on_noise)
	player.sounded.connect(sounds.play)
	player.struck.connect(_on_struck)
	player.died.connect(_on_player_died)
	player.health_changed.connect(func(now: int, full: int) -> void:
		if now < full:
			camera.shake(9.0))


## Starts at the saved checkpoint; the first one opens with its cutscene.
func begin() -> void:
	_restore()
	if save.checkpoint == 0:
		await cutscenes.play(data["cutscenes"]["opening"])
		hint_wanted.emit(data["hints"]["move"])


func _is_lit(point: Vector2) -> bool:
	return LightShaft.any_contains(_shafts, point)


func _restore() -> void:
	_dying = false
	var here := (_checkpoints.get_child(save.checkpoint) as Marker2D).global_position
	player.revive(here)
	camera.following = true
	camera.snap()
	_near = null
	trace_near.emit(false)
	for id: String in _spots:
		_spots[id].done = _spots[id].global_position.x < here.x or (id == "bridge" and _bridge.awake and _bridge.truthful)
	for shaft: LightShaft in _shafts:
		shaft.restart()
	for stone: PushStone in _stones.get_children():
		stone.reset()
	for slab: CrumbleSlab in _slabs.get_children():
		slab.reset()
	for mark: Marker2D in $Hints.get_children():
		if mark.global_position.x < here.x - 200.0:
			_seen[String(mark.name).to_lower()] = true
	_gate.reset()
	_holder.sleep()
	_gusts.restart()
	_sink_ramp(here.x < _exit.global_position.x - 400.0)
	_giant = null
	_lure.visible = false
	_lure.set_physics_process(false)
	for wave: Node in _waves.get_children():
		wave.queue_free()
	for foe: Node in _foes.get_children():
		_foes.remove_child(foe)
		foe.queue_free()
	for mark: Marker2D in _spawns.get_children():
		if mark.global_position.x < here.x:
			continue
		var foe := SUSUZ.instantiate() as Susuz
		foe.position = mark.position
		if mark.name == &"Giant":
			foe.tuning = GIANT
			foe.shook.connect(_on_shook)
			foe.gone.connect(_on_giant_gone)
			_giant = foe
		foe.is_lit = _is_lit
		foe.sounded.connect(_on_foe_sounded)
		_foes.add_child(foe)
	_refresh_targets()


func _refresh_targets() -> void:
	var targets: Array[Node2D] = [player]
	if _lure.is_physics_processing():
		targets.append(_lure)
	for foe: Susuz in _foes.get_children():
		foe.targets = targets


func _physics_process(_delta: float) -> void:
	var x := player.global_position.x
	backdrop.mood = smoothstep(storm_from, storm_to, x)
	if _dying or _ending or cutscenes.playing:
		return
	if player.global_position.y > fall_y:
		player.die()
		return
	if Input.is_action_just_pressed(&"interact") and _near and player.is_on_floor():
		sounds.play(&"soft_step")
		trace_wanted.emit(_traces[_near.trace_id])
	for i: int in range(save.checkpoint + 1, _checkpoints.get_child_count()):
		if x >= (_checkpoints.get_child(i) as Marker2D).global_position.x and player.is_on_floor():
			save.checkpoint = i
			save.store()
			checkpoint_reached.emit(i)
	for mark: Node in $Hints.get_children():
		if x >= (mark as Marker2D).global_position.x:
			_hint_once(String(mark.name).to_lower())
	if not _seen.has("first_susuz") and x >= _watch.global_position.x and player.is_on_floor():
		_seen["first_susuz"] = true
		if x < (_spawns.get_child(0) as Marker2D).global_position.x:
			_meet_susuz()
	if _giant and _giant.brain.state in [SusuzBrain.State.DORMANT, SusuzBrain.State.SEARCH] and x >= _arena.global_position.x and player.is_on_floor():
		_meet_giant()
	if x >= _exit.global_position.x and player.is_on_floor() and not _ending:
		_finish()


func _hint_once(id: String) -> void:
	if not _seen.has(id):
		_seen[id] = true
		hint_wanted.emit(data["hints"][id])


func _meet_susuz() -> void:
	_foes.process_mode = Node.PROCESS_MODE_DISABLED # it must still be asleep when play returns
	await cutscenes.play(data["cutscenes"]["first_susuz"])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_hint_once("quiet")


func _meet_giant() -> void:
	if _seen.has("giant_met"):
		_giant.brain.go(SusuzBrain.State.CHASE)
		return
	_seen["giant_met"] = true
	_foes.process_mode = Node.PROCESS_MODE_DISABLED
	await cutscenes.play(data["cutscenes"]["giant"])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_giant.brain.go(SusuzBrain.State.CHASE)
	_hint_once("giant")


func _on_giant_gone() -> void:
	_giant = null
	await get_tree().create_timer(2.8, false).timeout
	if not _dying and player.state != Player.State.DEAD:
		await cutscenes.play(data["cutscenes"]["giant_down"])


func _on_shook(at: Vector2) -> void:
	camera.shake(12.0)
	for way: float in [-1.0, 1.0]:
		var wave := Shockwave.new()
		wave.way = way
		wave.hero = player
		_waves.add_child(wave)
		wave.global_position = at + Vector2(way * 120.0, 0)
		wave.reset_physics_interpolation()


func _on_cue(cue: String) -> void:
	match cue:
		"caravan":
			_caravan.moving = true
		"giant":
			_foes.process_mode = Node.PROCESS_MODE_INHERIT # it rises while everyone watches
			_giant.brain.go(SusuzBrain.State.SEARCH)
			sounds.play(&"quake")
			camera.shake(10.0)
		"ramp":
			_sink_ramp(false)
			sounds.play(&"gate")
			camera.shake(12.0)


## Hides the way out under the arena's sand, or lets it rise.
func _sink_ramp(down: bool) -> void:
	if down:
		_ramp.position.y = _ramp_home + RAMP_DEPTH
		return
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(_ramp, "position:y", _ramp_home, 1.7).set_trans(Tween.TRANS_SINE)


func _finish() -> void:
	_ending = true
	await cutscenes.play(data["cutscenes"]["ending"])
	var right := 0
	for id: String in _traces:
		right += int(save.readings.get(id, false))
	finished.emit(right, _traces.size())


func _on_spot_reached(spot: TraceSpot) -> void:
	_near = spot
	trace_near.emit(true)


func _on_spot_left(spot: TraceSpot) -> void:
	if spot == _near:
		_near = null
		trace_near.emit(false)


## What the hero believes happened. The first belief is the one Kerem's memory keeps.
func answer(trace: TraceData, choice: int) -> void:
	var right := choice == trace.correct
	if not save.readings.has(trace.id):
		save.readings[trace.id] = right
		save.store()
	var spot := _spots[trace.id]
	spot.done = true
	_on_spot_left(spot)
	sounds.play(&"chime" if right else &"wrong", -4.0)
	match trace.id:
		"bedside", "well", "caravan":
			await cutscenes.play(data["cutscenes"]["memory_%s_%s" % [trace.id, "right" if right else "wrong"]])
		"plate":
			_holder.walk(spot.global_position, _gate.global_position.x - (0.0 if right else 92.0))
			if not right: # he waits in the wrong place, so the trace stays open
				spot.done = false
				_on_spot_reached(spot)
				hint_wanted.emit(data["hints"]["plate_lie"])
		"bridge":
			_bridge.wake(right)
			_hint_once("light")
		"lure":
			var goal := _lure_goal.global_position.x if right else player.global_position.x - 60.0
			var from := spot.global_position if right else Vector2(_lure_goal.global_position.x, player.global_position.y)
			_lure.run(from, goal)
			_refresh_targets()


func _on_noise(at: Vector2, radius: float) -> void:
	radius *= _gusts.hearing_at(at.x)
	for foe: Susuz in _foes.get_children():
		foe.hear(at, radius)


func _on_struck(foe: Susuz, hurt: bool) -> void:
	camera.shake(8.0 if hurt else 3.0)
	if not hurt and foe.can_be_hit():
		_hint_once("fight")


func _play_near(cue: StringName, source: Node2D) -> void:
	_on_foe_sounded(cue, source.global_position)


## The wind the hero stands in, 0..1.
func gust() -> float:
	return _gusts.strength if _gusts.holds(player.global_position.x) else 0.0


func _on_foe_sounded(cue: StringName, at: Vector2) -> void:
	sounds.play(cue, -clampf(at.distance_to(player.global_position) / 45.0, 0.0, 30.0))


func _on_player_died() -> void:
	_dying = true
	died.emit()
	SandBurst.make(player, Vector2(0, -45), Vector2(16, 42), 80)


## Back to the last checkpoint, once the screen is dark.
func retry() -> void:
	var lied := _bridge.awake and not _bridge.truthful
	_restore()
	if lied and player.global_position.x < _bridge.global_position.x:
		_bridge.sleep()
		hint_wanted.emit(data["hints"]["lie"])
