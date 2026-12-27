class_name ChapterRoad
extends Chapter
## Chapter 2, the Caravan Road: mirrors that turn moonlight, sun seals, and the Collectors.
## Laid out by tools/level/chapter_2_layout.py.

@export var kerem_turn_time: float = 0.6

@onready var _mirrors: Node2D = $Mirrors
@onready var _arena_mirrors: Array[LightMirror] = [$Mirrors/ArenaA, $Mirrors/ArenaB]
@onready var _collectors: Node2D = $Collectors
@onready var _locks: Node2D = $Locks
@onready var _holder: SandHolder = $Holder
@onready var _decoy_goal: Marker2D = $DecoyGoal
@onready var _decoy_dark: Marker2D = $DecoyDark
@onready var _collector_line: Marker2D = $CollectorLine
@onready var _market_line: Marker2D = $MarketLine


func _level_ready() -> void:
	_holder.is_lit = _is_lit
	for mirror: LightMirror in _mirrors.get_children():
		_shafts.append(mirror)
		mirror.is_lit = _is_lit
		mirror.turned.connect(_play_near.bind(&"mirror", mirror))
	for lock: LightLock in _locks.get_children():
		lock.is_lit = _is_lit
		lock.hero = player
		lock.sounded.connect(_play_near.bind(lock))
	for collector: Collector in _collectors.get_children():
		collector.is_lit = _is_lit
		collector.targets = [player, _holder]
		collector.sounded.connect(_on_foe_sounded)
		collector.began.connect(_on_pull_began)
		collector.took.connect(_on_took)


func _level_restore() -> void:
	_holder.sleep()
	for lock: LightLock in _locks.get_children():
		lock.reset()
	for collector: Collector in _collectors.get_children():
		collector.restart()
	if _boss:
		_boss.brain.changed.connect(_on_boss_changed)


func _level_tick(x: float) -> void:
	if x >= _collector_line.global_position.x and player.is_on_floor() and not _seen.has("collector_met"):
		_seen["collector_met"] = true
		if x < _collector_line.global_position.x + 300.0:
			await cutscenes.play(data["cutscenes"]["collector"])
			_hint_once("collector")
	elif x >= _market_line.global_position.x and player.is_on_floor() and not _seen.has("market_met"):
		_seen["market_met"] = true
		if x < _market_line.global_position.x + 300.0:
			cutscenes.play(data["cutscenes"]["market"])


func is_hunted() -> bool:
	for collector: Collector in _collectors.get_children():
		if collector.prey == player:
			return true
	return super()


func _on_pull_began(target: Node2D) -> void:
	if target == player:
		_hint_once("pull")


func _on_took(target: Node2D) -> void:
	if target == player:
		player.die()
		return
	_holder.sleep()
	_reopen(_spots["decoy"]) # a wasted decoy is never the end


func _level_answered(spot: TraceSpot, right: bool) -> void:
	if spot.trace_id != "decoy":
		return
	_holder.walk(spot.global_position, (_decoy_goal if right else _decoy_dark).global_position.x)
	hint_wanted.emit(data["hints"]["decoy" if right else "decoy_lie"])
	if not right:
		_reopen(spot)


## Each time it falls back it strikes the mirrors away, and the light must be won again.
func _on_boss_changed(_from: SusuzBrain.State, to: SusuzBrain.State) -> void:
	if to != SusuzBrain.State.RECOVER and to != SusuzBrain.State.CHASE:
		return
	if _from == SusuzBrain.State.STAGGER:
		for mirror: LightMirror in _arena_mirrors:
			mirror.turn_to(0)


func _on_cue(cue: String) -> void:
	if cue == "turn": # Kerem looks back, at the voice
		_caravan.halt()
	else:
		super(cue)
