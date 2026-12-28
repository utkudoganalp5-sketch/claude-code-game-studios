class_name ChapterWind
extends Chapter
## Chapter 6, Before the Wind: the walk home with an Eli who doesn't know the hero, by the light
## of his lamp, and the choice at the scales. Laid out by tools/level/chapter_6_layout.py.

## How many truths of the whole game it takes before the last tracks can be read.
const ENOUGH := 20
const LAST_TRACE := "all"
## The merchant's own, which only shows after that one.
const HIS_TRACE := "his"
const LAST: Array[String] = [LAST_TRACE, HIS_TRACE]
## The walk starts in the dark; between these places the day breaks.
const DAWN := Vector2(5000, 8300)

var _choosing: bool = false
var _over: bool = false
var _raised: Array[SilhouetteRig] = []
var _girl: SilhouetteRig

@onready var _eli: Companion = $Eli
@onready var _lamp: LampLight = $Eli/Lamp
@onready var _wind: GreatWind = $Wind
@onready var _bridge_line: Marker2D = $BridgeLine
@onready var _plaza: Marker2D = $Plaza
@onready var _give: ChoiceMark = $Give
@onready var _stay: ChoiceMark = $Stay


func _level_ready() -> void:
	_eli.hero = player
	_eli.casts = false # sold
	_shafts.append(_lamp)
	cutscenes.cast["eli"] = _eli
	_wind.hero = player
	_wind.bitten.connect(player.take_hit)
	for mark: ChoiceMark in [_give, _stay]:
		mark.hero = player
	_give.chosen.connect(_end_with.bind("give"))
	_stay.chosen.connect(_end_with.bind("stay"))


func _level_restore() -> void:
	_wind.restart()
	_set_night(1.0 - smoothstep(DAWN.x, DAWN.y, player.global_position.x))
	player.wind = 0.0
	player.rig.casts = true
	player.rig.fade = 1.0
	_eli.join(player.global_position + Vector2(-60, 2))
	_eli.following = true
	_lamp.out = false
	_close_choice()
	for id: String in LAST:
		_spots[id].done = true
	_bridge.wake(true)
	cutscenes.score = &""
	if player.global_position.x > _arena.global_position.x:
		_sink_ramp(false)


func _set_night(share: float) -> void:
	night = share
	backdrop.night = share


func gust() -> float:
	return _wind.strength if _wind.holds(player.global_position.x) else 0.0


## The story's own marks, without the last two, which no chapter counts.
func trace_ids() -> Array:
	return _traces.keys().filter(func(id: String) -> bool: return id not in LAST)


func _can_read_last() -> bool:
	return save.truths.filter(func(id: String) -> bool: return id not in LAST).size() >= ENOUGH


func _level_tick(x: float) -> void:
	_set_night(1.0 - smoothstep(DAWN.x, DAWN.y, x))
	_blow_lamp()
	if _choosing:
		return
	if x >= _bridge_line.global_position.x and x < _bridge_line.global_position.x + 120.0:
		_scene_once("bridge", "bridge")
	elif x >= 3900.0 and x < 4100.0:
		_scene_once("sleepers", "sleepers")
	elif x >= _wind.global_position.x - 130.0 and x < _wind.global_position.x + 200.0:
		_scene_once("wind", "gust")
	elif x >= _plaza.global_position.x and player.is_on_floor():
		_offer()


## The wind puts the lamp out unless a wall stands before it; when it rests, he lights it again.
func _blow_lamp() -> void:
	if _boss:
		return
	var at := _eli.global_position.x
	var blown := _wind.holds(at) and _wind.strength > 0.45 and not _wind.shelters(at)
	if blown and not _lamp.out:
		_lamp.out = true
		sounds.play(&"dissolve", -10.0)
	elif _lamp.out and _wind.strength < 0.15:
		_lamp.out = false
		sounds.play(&"chime", -14.0)


func _scene_once(scene: String, hint: String) -> void:
	if _seen.has(scene) or not player.is_on_floor():
		return
	_seen[scene] = true
	_foes.process_mode = Node.PROCESS_MODE_DISABLED
	await cutscenes.play(data["cutscenes"][scene])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_hint_once(hint)


func _offer() -> void:
	_choosing = true
	_eli.following = false
	if not _seen.has("bargain"):
		_seen["bargain"] = true
		await cutscenes.play(data["cutscenes"]["bargain"])
	_open_choice()


func _open_choice() -> void:
	_give.open = true
	_stay.open = true
	var last := _can_read_last()
	_spots[LAST_TRACE].done = not last
	_hint_now("choose_all" if last else "choose")


func _close_choice() -> void:
	_choosing = false
	_give.open = false
	_stay.open = false


func _end_with(ending: String) -> void:
	if _over:
		return
	_over = true
	_ending = true
	_close_choice()
	for id: String in LAST:
		_spots[id].done = true
	for figure: SilhouetteRig in _raised: # the sand he called up lies down again
		create_tween().tween_property(figure, "fade", 0.0, 1.0)
	_raised.clear()
	await cutscenes.play(data["cutscenes"]["ending_" + ending])
	ended.emit(ending)


func _level_answered(spot: TraceSpot, right: bool) -> void:
	if spot.trace_id not in LAST:
		return
	if right and spot.trace_id == LAST_TRACE:
		_give.open = true
		_stay.open = true
		_reopen(_spots[HIS_TRACE])
		_hint_now("choose_last")
	elif right:
		_over = true
		_ending = true
		ended.emit("all")
	elif spot.trace_id == LAST_TRACE:
		_open_choice()
		_reopen(spot)
	else:
		_give.open = true
		_stay.open = true
		_reopen(spot)


func answer(trace: TraceData, choice: int) -> void:
	if trace.id in LAST:
		_close_choice()
		_choosing = true
	super(trace, choice)


func _on_cue(cue: String) -> void:
	match cue:
		"lamp_out":
			_lamp.out = true
			_eli.following = false
			_eli.pose = SilhouetteRig.Pose.KNEEL
			sounds.play(&"dissolve")
		"lamp_on":
			_lamp.out = false
			_eli.join(player.global_position + Vector2(-60, 0))
			_eli.following = true
			sounds.play(&"chime")
		"give":
			_give_shadow()
		"restore":
			_restore_eli()
		"fading":
			create_tween().tween_property(player.rig, "fade", 0.0, 5.0)
		"rise1":
			_raise(10280.0, SilhouetteRig.Kind.SAND_KEREM, SilhouetteRig.Pose.KNEEL)
		"rise2":
			_raise(10500.0, SilhouetteRig.Kind.SAND_KEREM)
			_raise(10540.0, SilhouetteRig.Kind.SAND_CHILD)
		"rise3":
			_raise(10040.0, SilhouetteRig.Kind.SAND_KEREM, SilhouetteRig.Pose.KNEEL)
		"rise4":
			for x: float in [9880.0, 9960.0, 10220.0, 10600.0, 10680.0]:
				_raise(x, SilhouetteRig.Kind.SAND_KEREM)
			camera.shake(6.0)
		"settle": # the sand he called up makes room, until it is needed
			for figure: SilhouetteRig in _raised:
				create_tween().tween_property(figure, "fade", 0.0, 1.2)
		"girl":
			_raise(10865.0, SilhouetteRig.Kind.SAND_CHILD)
			_girl = _raised.pop_back()
			_girl.facing = -1.0
			cutscenes.cast["merchant"].facing = 1.0
		"his_shadow":
			cutscenes.cast["merchant"].redeemed = true
			SandBurst.make(self, cutscenes.cast["merchant"].global_position + Vector2(0, -50), Vector2(24, 50), 110)
			sounds.play(&"bell")
		"girl_goes":
			create_tween().tween_property(_girl, "fade", 0.0, 1.2)
		"embrace":
			_embrace()
		"camp":
			for figure: SilhouetteRig in _raised:
				figure.queue_free()
			_raised.clear()
			player.rig.pose = SilhouetteRig.Pose.STAND
		_:
			super(cue)


## A figure of sand, for something he once did.
func _raise(x: float, kind: SilhouetteRig.Kind, how: SilhouetteRig.Pose = SilhouetteRig.Pose.STAND) -> void:
	var figure := SilhouetteRig.new()
	figure.kind = kind
	figure.pose = how
	add_child(figure)
	figure.global_position = Vector2(x, player.global_position.y)
	figure.facing = signf(_eli.global_position.x - x)
	figure.fade = 0.0
	figure.reset_physics_interpolation()
	figure.reset_scarf()
	create_tween().tween_property(figure, "fade", 1.0, 1.2)
	SandBurst.make(self, figure.global_position + Vector2(0, -40), Vector2(18, 40), 60)
	sounds.play(&"whisper", -6.0)
	_raised.append(figure)


## The hero's shadow gets up and walks over to him.
func _give_shadow() -> void:
	player.rig.casts = false
	sounds.play(&"forget")
	_raise(player.global_position.x, SilhouetteRig.Kind.SHADOW)


## Whatever holds his memory walks into him, and he casts a shadow again.
func _restore_eli() -> void:
	for figure: SilhouetteRig in _raised:
		figure.pose = SilhouetteRig.Pose.STAND
		figure.fade = maxf(figure.fade, 0.9)
		var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(figure, "global_position:x", _eli.global_position.x, 2.2).set_trans(Tween.TRANS_SINE)
		tween.tween_property(figure, "fade", 0.0, 0.6).set_delay(1.8)
		figure.facing = signf(_eli.global_position.x - figure.global_position.x)
	await get_tree().create_timer(2.0, false).timeout
	_eli.casts = true
	SandBurst.make(self, _eli.global_position + Vector2(0, -40), Vector2(26, 44), 110)
	sounds.play(&"bell")
	camera.shake(8.0)


func _embrace() -> void:
	var side := signf(player.global_position.x - _eli.global_position.x)
	await cutscenes._figure_walk(_eli, player.global_position.x - side * 21.0, 1.5)
	_eli.facing = side
	player.rig.facing = -side
	_eli.pose = SilhouetteRig.Pose.KNEEL
	sounds.play(&"heart")
