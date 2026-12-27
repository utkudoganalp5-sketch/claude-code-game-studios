class_name ChapterCamp
extends Chapter
## Chapter 1, the Camp: pushed stones, a weight gate, sleepers under the wind, and the lure.
## Laid out by tools/level/chapter_1_layout.py.

@onready var _lure: SandLure = $Lure
@onready var _lure_goal: Marker2D = $LureGoal
@onready var _holder: SandHolder = $Holder
@onready var _gate: WeightGate = $Gate
@onready var _gusts: GustZone = $Gusts
@onready var _stones: Node2D = $Stones
@onready var _watch: Marker2D = $WatchPoint


func _level_ready() -> void:
	_lure.called.connect(_on_noise)
	_lure.ended.connect(_refresh_targets)
	_holder.is_lit = _is_lit
	_gate.hero = player
	_gate.holder = _holder
	_gate.sounded.connect(_play_near.bind(_gate))
	for stone: PushStone in _stones.get_children():
		stone.sounded.connect(sounds.play)


func _level_restore() -> void:
	for stone: PushStone in _stones.get_children():
		stone.reset()
	_gate.reset()
	_holder.sleep()
	_gusts.restart()
	_lure.visible = false
	_lure.set_physics_process(false)


func _level_targets() -> Array[Node2D]:
	return [_lure] if _lure.is_physics_processing() else []


func _level_hearing(at: Vector2) -> float:
	return _gusts.hearing_at(at.x)


func gust() -> float:
	return _gusts.strength if _gusts.holds(player.global_position.x) else 0.0


func _level_tick(x: float) -> void:
	if not _seen.has("first_susuz") and x >= _watch.global_position.x and player.is_on_floor():
		_seen["first_susuz"] = true
		if x < (_spawns.get_child(0) as Marker2D).global_position.x:
			_meet_susuz()


func _meet_susuz() -> void:
	_foes.process_mode = Node.PROCESS_MODE_DISABLED # it must still be asleep when play returns
	await cutscenes.play(data["cutscenes"]["first_susuz"])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_hint_once("quiet")


func _level_answered(spot: TraceSpot, right: bool) -> void:
	match spot.trace_id:
		"plate":
			_holder.walk(spot.global_position, _gate.global_position.x - (0.0 if right else 92.0))
			if not right: # he waits in the wrong place, so the trace stays open
				_reopen(spot)
				hint_wanted.emit(data["hints"]["plate_lie"])
		"lure":
			var goal := _lure_goal.global_position.x if right else player.global_position.x - 60.0
			var from := spot.global_position if right else Vector2(_lure_goal.global_position.x, player.global_position.y)
			_lure.run(from, goal)
			_refresh_targets()
