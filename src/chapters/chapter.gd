class_name Chapter
extends Node2D
## What every chapter shares: hero, traces, light, foes, cutscenes, checkpoints and the way out.
## A chapter extends it and fills in the _level hooks. Design: design/gdd/game-concept.md.

signal trace_near(on: bool)
signal trace_wanted(trace: TraceData)
signal hint_wanted(text: String)
signal died
signal checkpoint_reached(index: int)
signal goal_changed(text: String)
## The story is over, in one of its ways.
signal ended(ending: String)
signal finished(remembered: int, total: int)

const DIGGER := preload("res://src/gameplay/enemies/digger.tscn")
const SUSUZ := preload("res://src/gameplay/enemies/susuz.tscn")

@export_file("*.json") var data_path: String = "res://assets/data/chapter_1.json"
## The trace that wakes the bridge.
@export var bridge_trace: String = "bridge"
## 1 when the chapter plays by night. A chapter may change it as it goes.
@export var night: float = 0.0
## 1 at the bottom of a well.
@export var deep: float = 0.0
## 1 in the city under the desert.
@export var buried: float = 0.0
## 1 in the palace of mirrors.
@export var palace: float = 0.0
@export var boss_tuning: SusuzTuning
## Names its cutscenes and its hint in the chapter's data.
@export var boss_name: String = "giant"
@export var fall_y: float = 1150.0
@export var storm_from: float = 6400.0
@export var storm_to: float = 14500.0

## The world slows for an instant when a blow is rolled through: how much, and for how long.
const SLIP_SCALE := 0.35
const SLIP_TIME := 0.24
## How far back an unread trace still counts as the way on.
const UNREAD_REACH := 900.0
## How far before an obstacle its own hint begins to count.
const AHEAD := 200.0
const FIRST_KEEPSAKE := "Eli carved this."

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
var _fires: Array[WorldProp] = []
var _ending: bool = false
var _dying: bool = false
var _goal: String = ""
var _hints := HintKeeper.new()
var _mercy := Mercy.new()
var _boss: Susuz
var _ramp_home: float = 0.0

@onready var player: Player = $Player
@onready var camera: FollowCamera = $Camera
@onready var cutscenes: CutscenePlayer = $Cutscenes
@onready var _bridge: SandBridge = $Bridge
@onready var _foes: Node2D = $Foes
@onready var _spawns: Node2D = $Spawns
@onready var _checkpoints: Node2D = $Checkpoints
@onready var _caravan: Caravan = $Caravan
@onready var _waves: Node2D = $Waves
@onready var _exit: Marker2D = $Exit
@onready var _arena: Marker2D = $ArenaLine
@onready var _ramp: WorldGround = $Ramp
@onready var _slabs: Node2D = $Slabs


func _enter_tree() -> void: # before the ground is built
	WorldGround.litter = WorldGround.Litter.PALACE if palace > 0.5 else WorldGround.Litter.CITY if buried > 0.5 else WorldGround.Litter.DESERT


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
	camera.target = player
	cutscenes.player = player
	cutscenes.camera = camera
	cutscenes.ghost = $Ghost
	cutscenes.other = $Other
	cutscenes.sounds = sounds
	cutscenes.sky_mood = func() -> float: return backdrop.mood
	cutscenes.cue_wanted.connect(_on_cue)
	backdrop.night = night
	backdrop.deep = deep
	backdrop.buried = buried
	backdrop.palace = palace
	for slab: CrumbleSlab in _slabs.get_children():
		slab.hero = player
		slab.sounded.connect(sounds.play)
	_ramp_home = _ramp.position.y
	for prop: Node in $Scenery.get_children():
		if prop is WorldProp and (prop as WorldProp).kind == WorldProp.Kind.FIRE:
			_fires.append(prop as WorldProp)
	player.dusted.connect(_on_dusted)
	for entry: Dictionary in data.get("keepsakes", []):
		if entry["id"] not in save.keepsakes:
			_bury(entry)
	_level_ready()
	player.slipped.connect(_on_slipped)
	player.barred.connect(_hint_once.bind("through"))
	player.noise_made.connect(_on_noise)
	player.sounded.connect(sounds.play)
	player.struck.connect(_on_struck)
	player.died.connect(_on_player_died)
	player.health_changed.connect(func(now: int, full: int) -> void:
		if now < full:
			camera.shake(9.0)
			Input.vibrate_handheld(60))


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _bury(entry: Dictionary) -> void:
	var toy := Keepsake.new()
	toy.id = entry["id"]
	toy.hero = player
	toy.position = Vector2(entry["x"], entry["y"])
	toy.found.connect(_on_keepsake)
	add_child(toy)


func _on_keepsake(id: String) -> void:
	if save.keepsakes.is_empty():
		hint_wanted.emit(FIRST_KEEPSAKE)
	save.keepsakes.append(id)
	save.store()
	sounds.play(&"chime", -3.0)
	Input.vibrate_handheld(35)


## A blow rolled through at the last moment: the world holds its breath, and the foe stands open.
func _on_slipped() -> void:
	_hint_once("counter")
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = SLIP_SCALE
	sounds.play(&"gust", -8.0)
	Input.vibrate_handheld(20)
	await get_tree().create_timer(SLIP_TIME, false, false, true).timeout
	Engine.time_scale = 1.0


## Starts at the saved checkpoint; the first one opens with its cutscene.
func begin() -> void:
	_restore()
	if save.checkpoint == 0:
		if data["cutscenes"].has("prologue"):
			await cutscenes.play(data["cutscenes"]["prologue"])
		await cutscenes.play(data["cutscenes"]["opening"])
		if data["hints"].get("move", "") != "":
			hint_wanted.emit(data["hints"]["move"])


func _is_lit(point: Vector2) -> bool:
	return LightShaft.any_contains(_shafts, point)


func _restore() -> void:
	_dying = false
	save.checkpoint = clampi(save.checkpoint, 0, _checkpoints.get_child_count() - 1)
	player.spare_health = _mercy.spare_health(save.checkpoint)
	var here := (_checkpoints.get_child(save.checkpoint) as Marker2D).global_position
	player.revive(here)
	camera.following = true
	camera.snap()
	_near = null
	trace_near.emit(false)
	for id: String in _spots:
		_spots[id].done = _spots[id].global_position.x < here.x or (id == bridge_trace and _bridge.awake and _bridge.truthful)
	for shaft: LightShaft in _shafts:
		shaft.restart()
	for slab: CrumbleSlab in _slabs.get_children():
		slab.reset()
	for mark: Marker2D in $Hints.get_children():
		if mark.global_position.x < here.x - 200.0:
			_seen[String(mark.name).to_lower()] = true
	for aside: Dictionary in data.get("barks", []):
		if float(aside["x"]) < here.x - 100.0:
			_seen[aside["text"]] = true
	_sink_ramp(here.x < _exit.global_position.x - 400.0)
	_boss = null
	for wave: Node in _waves.get_children():
		wave.queue_free()
	for foe: Node in _foes.get_children():
		_foes.remove_child(foe)
		foe.queue_free()
	for mark: Marker2D in _spawns.get_children():
		if mark.global_position.x < here.x:
			continue
		var digs := mark.name.begins_with("Digger")
		var foe := (DIGGER if digs else SUSUZ).instantiate() as Susuz
		if digs:
			(foe as Digger).sand = Color(_dust_tint().darkened(0.35), 1.0)
		foe.position = mark.position
		if boss_tuning and mark.name == &"Boss":
			foe.tuning = boss_tuning
			foe.shook.connect(_on_shook)
			foe.gone.connect(_on_boss_gone)
			_boss = foe
		foe.tuning = _mercy.soften(foe.tuning, save.checkpoint)
		foe.is_lit = _is_lit
		if foe != _boss and not digs:
			foe.brain_woke.connect(_hint_once.bind("fight"))
		foe.sounded.connect(_on_foe_sounded)
		_foes.add_child(foe)
	_level_restore()
	_refresh_targets()


func _refresh_targets() -> void:
	var targets: Array[Node2D] = [player]
	targets.append_array(_level_targets())
	for foe: Susuz in _foes.get_children():
		foe.targets = targets


func _physics_process(delta: float) -> void:
	var x := player.global_position.x
	backdrop.mood = cutscenes.mood_held if cutscenes.mood_held >= 0.0 else smoothstep(storm_from, storm_to, x)
	SilhouetteRig.rim = backdrop.rim()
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
	if _hints.current() == "fight" and not is_hunted():
		_hints.drop("fight")
	if _hints.tick(delta, x):
		_help()
	if goal() != _goal:
		_goal = goal()
		goal_changed.emit(_goal)
	_murmur(x)
	_level_tick(x)
	if _dying or _ending or cutscenes.playing:
		return
	if _boss and _boss.brain.state in [SusuzBrain.State.DORMANT, SusuzBrain.State.SEARCH] and x >= _arena.global_position.x and player.is_on_floor():
		_meet_boss()
	if x >= _exit.global_position.x and player.is_on_floor() and not _ending:
		_finish()


## What someone says on the way, without stopping the play.
func _murmur(x: float) -> void:
	for aside: Dictionary in data.get("barks", []):
		if x < float(aside["x"]) or _seen.has(aside["text"]) or sounds.is_speaking() or is_hunted():
			continue
		_seen[aside["text"]] = true
		var seconds := maxf(2.2, sounds.speak(aside["text"]) + 0.5)
		cutscenes.line_wanted.emit(aside["text"], seconds)
		return


func _hint_once(id: String) -> void:
	if not _seen.has(id):
		_seen[id] = true
		if data["hints"].get(id, "") != "":
			if _hints.offer(id, player.global_position.x):
				hint_wanted.emit(data["hints"][id])


## Says a hint now, and keeps it in mind for whoever stays stuck.
func _hint_now(id: String) -> void:
	_hints.offer(id, player.global_position.x)
	hint_wanted.emit(data["hints"][id])


## Everything that could help here, the likeliest first.
func _guidance() -> Array[String]:
	var x := player.global_position.x
	var place := ""
	for entry: Dictionary in data["guide"]:
		if x + AHEAD >= float(entry["x"]):
			place = entry["hint"]
	var unread := ""
	for spot: TraceSpot in _spots.values():
		if not spot.done and not is_hunted() and x - spot.global_position.x > 60.0 and x - spot.global_position.x < UNREAD_REACH:
			unread = "unread_near"
	var all: Array[String] = []
	for id: String in [_level_guide(), _hints.current(), unread, place]:
		if data["hints"].get(id, "") != "" and data["hints"][id] not in all:
			all.append(data["hints"][id])
	return all


## Helps whoever is stuck, each time with the next thing that could help. With nothing to say,
## the goal shows again.
func _help() -> void:
	var all := _guidance()
	if all.is_empty():
		goal_changed.emit(goal())
	else:
		hint_wanted.emit(all[maxi(0, _hints.turn - 1) % all.size()])


func _meet_boss() -> void:
	if _seen.has("boss_met"):
		_boss.brain.go(SusuzBrain.State.CHASE)
		return
	_seen["boss_met"] = true
	_foes.process_mode = Node.PROCESS_MODE_DISABLED
	await cutscenes.play(data["cutscenes"][boss_name])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_boss.brain.go(SusuzBrain.State.CHASE)
	_hint_once(boss_name)


func _on_boss_gone() -> void:
	_boss = null
	await get_tree().create_timer(2.8, false).timeout
	if not _dying and player.state != Player.State.DEAD:
		await cutscenes.play(data["cutscenes"][boss_name + "_down"])


func _on_shook(at: Vector2) -> void:
	camera.shake(12.0)
	DustPuff.make(_waves, at, 26, _dust_tint(), 90.0)
	for way: float in [-1.0, 1.0]:
		var wave := Shockwave.new()
		wave.way = way
		wave.hero = player
		_waves.add_child(wave)
		wave.global_position = at + Vector2(way * 120.0, 0)
		wave.reset_physics_interpolation()


## Hides the way out under the arena's sand, or lets it rise.
func _sink_ramp(down: bool) -> void:
	if down:
		_ramp.position.y = _ramp_home + RAMP_DEPTH
		return
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(_ramp, "position:y", _ramp_home, 1.7).set_trans(Tween.TRANS_SINE)


func _on_cue(cue: String) -> void:
	if cue == boss_name:
		_foes.process_mode = Node.PROCESS_MODE_INHERIT # it rises while everyone watches
		_boss.brain.go(SusuzBrain.State.SEARCH)
		sounds.play(&"quake")
		camera.shake(10.0)
		return
	match cue:
		"caravan":
			_caravan.moving = true
		"ramp":
			_sink_ramp(false)
			sounds.play(&"gate")
			camera.shake(12.0)
		"jars", "whisper":
			sounds.play(StringName(cue))
		_: # a cue that only sounds
			sounds.play(StringName(cue))


func _dust_tint() -> Color:
	return Color(0.95, 0.72, 0.46, 0.5).lerp(Color(0.6, 0.66, 0.85, 0.42), night).lerp(Color(0.86, 0.78, 0.66, 0.45), buried).lerp(Color(0.72, 0.8, 0.9, 0.4), palace)


func _on_dusted(at: Vector2, amount: int) -> void:
	DustPuff.make(_waves, at, amount, _dust_tint())


## How loud the nearest camp fire is here.
func fire_db() -> float:
	var near := INF
	for fire: WorldProp in _fires:
		near = minf(near, absf(fire.global_position.x - player.global_position.x))
	return SoundBank.SILENT if near > 900.0 else -9.0 - near / 28.0


## True while something is after the hero; the music follows it.
func is_hunted() -> bool:
	for foe: Susuz in _foes.get_children():
		if foe.can_be_hit() and foe.brain.state not in [SusuzBrain.State.DORMANT, SusuzBrain.State.SEARCH]:
			return true
	return false


# What a chapter adds.
func _level_ready() -> void:
	pass


func _level_restore() -> void:
	pass


func _level_tick(_x: float) -> void:
	pass


## Whatever else the Susuz may hunt now.
func _level_targets() -> Array[Node2D]:
	return []


## What is left of a noise made at a place, 0..1.
func _level_hearing(_at: Vector2) -> float:
	return 1.0


## The hint that fits this very moment, or "".
func _level_guide() -> String:
	return ""


func _level_answered(_spot: TraceSpot, _right: bool) -> void:
	pass


## The traces of this chapter, in order.
func trace_ids() -> Array:
	return _traces.keys()


## What the hero is after here.
func goal() -> String:
	var now: String = data["goals"][0]["text"]
	for entry: Dictionary in data["goals"]:
		if player.global_position.x >= float(entry["x"]):
			now = entry["text"]
	return now


func _finish() -> void:
	_ending = true
	await cutscenes.play(data["cutscenes"]["ending"])
	finished.emit(save.kept(trace_ids()), _traces.size())


func _on_spot_reached(spot: TraceSpot) -> void:
	_near = spot
	trace_near.emit(true)


## Lets a trace be read again, at once if the hero still stands on it.
func _reopen(spot: TraceSpot) -> void:
	spot.done = false
	if spot.overlaps_body(player):
		_on_spot_reached(spot)


func _on_spot_left(spot: TraceSpot) -> void:
	if spot == _near:
		_near = null
		trace_near.emit(false)


## What the hero believes at first sight. The first belief is the one Eli's memory keeps.
func believe(trace: TraceData, choice: int) -> void:
	var right := choice == trace.correct
	if not save.readings.has(trace.id):
		save.readings[trace.id] = right
	if right:
		save.learn(trace.id)
	save.store()
	sounds.play(&"chime" if right else &"wrong", -4.0)


## The hero goes on with this reading, and the sand with him.
func answer(trace: TraceData, choice: int) -> void:
	var right := choice == trace.correct
	var spot := _spots[trace.id]
	spot.done = true
	_on_spot_left(spot)
	if trace.id == bridge_trace:
		_bridge.wake(right)
		_hint_once("light" if data["hints"].has("light") else "bridge")
	var memory := "memory_%s_%s" % [trace.id, "right" if right else "wrong"]
	if data["cutscenes"].has(memory):
		await cutscenes.play(data["cutscenes"][memory])
	_level_answered(spot, right)


func _on_noise(at: Vector2, radius: float) -> void:
	radius *= _level_hearing(at)
	for foe: Susuz in _foes.get_children():
		foe.hear(at, radius)


func _on_struck(foe: Susuz, hurt: bool) -> void:
	camera.kick(Vector2(player.facing * (7.0 if hurt else 3.0), 1.5))
	camera.shake(4.0 if hurt else 1.5)
	if not hurt and foe.can_be_hit():
		_hint_once("fight")


func _play_near(cue: StringName, source: Node2D) -> void:
	_on_foe_sounded(cue, source.global_position)


## The wind the hero stands in, 0..1.
func gust() -> float:
	return 0.0


func _on_foe_sounded(cue: StringName, at: Vector2) -> void:
	sounds.play(cue, -clampf(at.distance_to(player.global_position) / 45.0, 0.0, 30.0))


func _on_player_died() -> void:
	_dying = true
	_mercy.note(save.checkpoint)
	died.emit()
	SandBurst.make(player, Vector2(0, -45), Vector2(16, 42), 80)


## Back to the last checkpoint, once the screen is dark.
func retry() -> void:
	var lied := _bridge.awake and not _bridge.truthful
	_restore()
	if lied and player.global_position.x < _bridge.global_position.x:
		_bridge.sleep()
		if data["hints"].get("lie", "") != "":
			_hint_now("lie")
			return
	_hints.after_death(player.global_position.x)
	_help()
