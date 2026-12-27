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

@export_file("*.json") var data_path: String = "res://assets/data/chapter_1.json"
@export var fall_y: float = 1150.0
@export var storm_from: float = 2800.0
@export var storm_to: float = 5200.0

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
@onready var _exit: Marker2D = $Exit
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
	cutscenes.caravan_wanted.connect(func() -> void: _caravan.moving = true)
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
	_lure.visible = false
	_lure.set_physics_process(false)
	for foe: Node in _foes.get_children():
		_foes.remove_child(foe)
		foe.queue_free()
	for mark: Marker2D in _spawns.get_children():
		if mark.global_position.x < here.x:
			continue
		var foe := SUSUZ.instantiate() as Susuz
		foe.position = mark.position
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
	if not _seen.has("first_susuz") and save.checkpoint >= 3 and x >= _watch.global_position.x and player.is_on_floor():
		_seen["first_susuz"] = true
		if x < (_spawns.get_child(0) as Marker2D).global_position.x:
			_meet_susuz()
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
		"bedside":
			await cutscenes.play(data["cutscenes"]["memory_right" if right else "memory_wrong"])
		"bridge":
			_bridge.wake(right)
			_hint_once("light")
		"lure":
			var goal := _lure_goal.global_position.x if right else player.global_position.x - 60.0
			var from := spot.global_position if right else Vector2(_lure_goal.global_position.x, player.global_position.y)
			_lure.run(from, goal)
			_refresh_targets()


func _on_noise(at: Vector2, radius: float) -> void:
	for foe: Susuz in _foes.get_children():
		foe.hear(at, radius)


func _on_struck(foe: Susuz, hurt: bool) -> void:
	camera.shake(8.0 if hurt else 3.0)
	if not hurt and foe.can_be_hit():
		_hint_once("fight")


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
	if lied and save.checkpoint <= 2:
		_bridge.awake = false
		_bridge.queue_redraw()
		for body: Node in _bridge.get_children():
			(body.get_child(0) as CollisionShape2D).set_deferred(&"disabled", true)
		hint_wanted.emit(data["hints"]["lie"])
