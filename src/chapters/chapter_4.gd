class_name ChapterCity
extends Chapter
## Chapter 4, the Buried City: shelter from the great wind, shutters that lift, sleepers, and the
## run from the storm. Laid out by tools/level/chapter_4_layout.py.

## How far behind the hero the storm starts, at the first run and after a fall.
const LEAD := 640.0

## With nobody at the gate the storm is this much faster.
@export var lonely_storm: float = 1.07

var _shut: bool = false

@onready var _wind: GreatWind = $Wind
@onready var _shutters: Node2D = $Shutters
@onready var _held: WindShutter = $Shutters/Held
@onready var _holder: SandHolder = $Holder
@onready var _keeper: SandHolder = $Keeper
@onready var _front: StormFront = $Front
@onready var _front_speed: float = _front.speed
@onready var _chase_line: Marker2D = $ChaseLine
@onready var _gate: StormGate = $StormGate
@onready var _scarf: ScarfScrap = $Scarf


func _level_ready() -> void:
	_wind.hero = player
	_wind.bitten.connect(player.take_hit)
	for shutter: WindShutter in _shutters.get_children():
		shutter.hero = player
		shutter.sounded.connect(_play_near.bind(shutter))
	_held.holder = _holder
	_holder.is_lit = _is_lit
	_front.hero = player
	_front.caught.connect(player.die)


func _level_restore() -> void:
	_wind.restart()
	player.wind = 0.0
	for shutter: WindShutter in _shutters.get_children():
		shutter.reset()
	_holder.sleep()
	_keeper.sleep()
	_front.vanish()
	_scarf.visible = false
	_shut = false
	_gate.open()
	if player.global_position.x >= _chase_line.global_position.x:
		_run_storm()


func gust() -> float:
	if _front.running:
		return 1.0
	return _wind.strength if _wind.holds(player.global_position.x) else 0.0


func is_hunted() -> bool:
	return _front.running or super()


func _level_tick(x: float) -> void:
	if x >= _wind.global_position.x - 120.0 and x < _wind.global_position.x + 200.0:
		_scene_once("wind", "gust")
	elif x >= 4300.0 and x < 4600.0:
		_scene_once("sleepers", "sleepers")
	elif x >= _chase_line.global_position.x and not _front.running and not _shut and player.is_on_floor():
		_chase()
	elif x >= _gate.global_position.x + 60.0 and not _shut:
		_shut = true
		_front.stop()
		_gate.shut()
		sounds.play(&"gate")
		camera.shake(16.0)
		create_tween().tween_property(_front, "modulate:a", 0.0, 2.5)


## A short scene the first time the hero comes by, and its hint after it.
func _scene_once(scene: String, hint: String) -> void:
	if _seen.has(scene) or not player.is_on_floor():
		return
	_seen[scene] = true
	_foes.process_mode = Node.PROCESS_MODE_DISABLED
	await cutscenes.play(data["cutscenes"][scene])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_wind.restart()
	_hint_once(hint)


func _chase() -> void:
	await cutscenes.play(data["cutscenes"]["chase"])
	_run_storm()


func _run_storm() -> void:
	_front.modulate.a = 1.0
	_front.speed = _front_speed * (1.0 if save.truths.has("gate") else lonely_storm)
	_front.start(LEAD)
	if save.truths.has("gate"):
		_keeper.walk(_gate.global_position + Vector2(-34, 0), _gate.global_position.x - 30.0)


func _on_cue(cue: String) -> void:
	match cue:
		"storm":
			sounds.play(&"quake")
			camera.shake(10.0)
			_front.modulate.a = 1.0
			_front.start(LEAD + 260.0)
			_front.stop()
		"roar":
			sounds.play(&"quake")
			camera.shake(16.0)
		"scarf":
			_scarf.fall(player.global_position + Vector2(52, 0))
		_:
			super(cue)


func _level_answered(spot: TraceSpot, right: bool) -> void:
	if spot.trace_id != "shutter":
		return
	_holder.walk(spot.global_position, _held.global_position.x - (0.0 if right else 120.0))
	hint_wanted.emit(data["hints"]["shutter_right" if right else "shutter_lie"])
	if not right: # he waits in the wrong place, so the trace stays open
		_reopen(spot)
