class_name ChapterWell
extends Chapter
## Chapter 3, the First Well: bells that make the place remember. In the memory bridges stand,
## the sun shines and the Susuz are people; when the bell dies away it is all gone again.
## Laid out by tools/level/chapter_3_layout.py.

## Seconds the change takes to be seen; what is solid changes at once.
@export var turn_time: float = 0.45
## From here on the bell can be heard dying away.
@export var warn_time: float = 3.0
## Seconds of silence before the sand Kerem rings again.
@export var ringer_pause: float = 3.0

var _memory: bool = false
var _hold: float = 0.0
var _left: float = 0.0
var _shown: float = 0.0
var _quiet: float = 0.0
var _clock: Node2D
var _ringer_goal: float = 0.0

@onready var _bells: Node2D = $Bells
@onready var _raft: EraRaft = $Raft
@onready var _raft_bell: MemoryBell = $Bells/Cistern
@onready var _stone: PushStone = $Stone
@onready var _holder: SandHolder = $Holder
@onready var _bell_line: Marker2D = $BellLine
@onready var _street_line: Marker2D = $StreetLine
@onready var _then_scenery: Node2D = $SceneryThen
@onready var _now_scenery: Node2D = $SceneryNow


func _level_ready() -> void:
	for bell: MemoryBell in _bells.get_children():
		bell.rung.connect(_on_rung)
	_stone.sounded.connect(sounds.play)
	_holder.is_lit = func(_point: Vector2) -> bool: return true
	_clock = Node2D.new()
	_clock.z_index = 5
	_clock.draw.connect(_draw_clock)
	add_child(_clock)


func _level_restore() -> void:
	_holder.sleep()
	_stone.reset()
	_raft.restart()
	_turn(false, 0.0)
	_shown = 0.0
	_show()


## Whether the well remembers now.
func is_memory() -> bool:
	return _memory


func _on_rung(bell: MemoryBell) -> void:
	_quiet = 0.0
	_play_near(&"bell" if bell.hold == 0.0 else &"bell_small", bell)
	if bell.hold > 0.0:
		_turn(true, bell.hold)
	else:
		_turn(not _memory, 0.0)
	if _memory and not _seen.has("village"):
		_seen["village"] = true
		if player.global_position.x < 1700.0:
			await cutscenes.play(data["cutscenes"]["village"])
			_hint_once("era")


## Turns the time. seconds is how long the memory lasts, 0 for ever.
func _turn(memory: bool, seconds: float) -> void:
	_hold = seconds
	_left = seconds
	if memory == _memory and is_inside_tree() and _shown == float(memory):
		return
	_memory = memory
	for piece: Node in get_tree().get_nodes_in_group(&"era"):
		if is_ancestor_of(piece):
			piece.call(&"set_era", memory)
			if piece is EraBlock and (piece as EraBlock).is_here:
				_free_hero((piece as EraBlock).box())
	_stone.held = not memory
	for foe: Susuz in _foes.get_children():
		if foe != _boss:
			foe.remember(memory)


## Nobody is walled in by the past: the nearest way out is taken.
func _free_hero(box: Rect2) -> void:
	var at := player.global_position
	if not box.grow_individual(15.0, 0.0, 15.0, 0.0).intersects(Rect2(at - Vector2(1, 84), Vector2(2, 83))):
		return
	if at.y - box.position.y < 44.0:
		at.y = box.position.y - 1.0
	else:
		at.x = box.position.x - 18.0 if at.x < box.get_center().x else box.end.x + 18.0
	player.global_position = at


func _physics_process(delta: float) -> void:
	super(delta)
	if _dying or cutscenes.playing or _ending:
		return
	if _memory and _hold > 0.0:
		var before := _left
		_left -= delta
		if _left < warn_time and ceilf(before) != ceilf(_left):
			sounds.play(&"bell_small", -14.0)
		if _left <= 0.0:
			_turn(false, 0.0)
			sounds.play(&"forget", -3.0)
	_ring_for_hero(delta)


## The sand Kerem rings the cistern's bell again and again, for whoever waits on the raft.
func _ring_for_hero(delta: float) -> void:
	if not _holder.visible or absf(_holder.global_position.x - _raft_bell.global_position.x) > 70.0 or absf(player.global_position.x - _raft_bell.global_position.x) > 900.0:
		return
	_quiet = 0.0 if _memory else _quiet + delta
	if _quiet > ringer_pause:
		_raft_bell.strike(_holder.global_position)


func _process(delta: float) -> void:
	if _shown != float(_memory):
		_shown = move_toward(_shown, float(_memory), delta / turn_time)
		_show()
	_clock.position = player.position + Vector2(0, -45)
	_clock.visible = _memory and _hold > 0.0
	if _clock.visible:
		_clock.queue_redraw()


func _show() -> void:
	night = 1.0 - _shown
	backdrop.night = night
	_then_scenery.modulate.a = _shown
	_now_scenery.modulate.a = 1.0 - _shown


## A ring of light round the hero that closes as the bell dies away.
func _draw_clock() -> void:
	if _hold <= 0.0:
		return
	var share := clampf(_left / _hold, 0.0, 1.0)
	var pulse := 0.6 + 0.4 * sin(_left * 11.0) if _left < warn_time else 1.0
	_clock.draw_arc(Vector2.ZERO, 74.0, -PI * 0.5, -PI * 0.5 + TAU * share, 56, Color(1.0, 0.86, 0.5, 0.75 * pulse), 4.0, true)
	_clock.draw_arc(Vector2.ZERO, 74.0, 0, TAU, 56, Color(1.0, 0.86, 0.5, 0.13), 2.0, true)


func _level_tick(x: float) -> void:
	if not player.is_on_floor():
		return
	# A memory brought along ends where the street begins: its own bells are short.
	if _memory and _hold == 0.0 and x >= _street_line.global_position.x and x < _street_line.global_position.x + 260.0:
		_turn(false, 0.0)
		sounds.play(&"forget")
	if x >= _bell_line.global_position.x and not _seen.has("bell_met"):
		_seen["bell_met"] = true
		if x < _bell_line.global_position.x + 260.0 and not _memory:
			await cutscenes.play(data["cutscenes"]["bell"])
			_hint_once("bell")
	elif x >= _street_line.global_position.x and not _seen.has("street_met"):
		_seen["street_met"] = true
		if x < _street_line.global_position.x + 260.0 and not _memory:
			await cutscenes.play(data["cutscenes"]["people"])
			_hint_once("people")


func _level_answered(spot: TraceSpot, right: bool) -> void:
	if spot.trace_id != "storm":
		return
	_holder.walk(spot.global_position, _raft_bell.global_position.x - (46.0 if right else 260.0))
	hint_wanted.emit(data["hints"]["storm" if right else "storm_lie"])
	if not right: # he stands lost in the wrong place, so the trace stays open
		_reopen(spot)


## It throws the light off each time it finds its feet again.
func _on_boss_changed(from: SusuzBrain.State, _to: SusuzBrain.State) -> void:
	if from == SusuzBrain.State.STAGGER and _memory:
		_turn(false, 0.0)
		sounds.play(&"forget")


func _meet_boss() -> void:
	if not _boss.brain.changed.is_connected(_on_boss_changed):
		_boss.brain.changed.connect(_on_boss_changed)
	_turn(false, 0.0)
	super()


func _on_cue(cue: String) -> void:
	match cue:
		"remember":
			_turn(true, 0.0)
			sounds.play(&"bell")
		"forget":
			_turn(false, 0.0)
			sounds.play(&"forget")
		"crack":
			sounds.play(&"crumble")
		_:
			super(cue)
