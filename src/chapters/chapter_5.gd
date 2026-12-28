class_name ChapterPalace
extends Chapter
## Chapter 5, the Palace of Mirrors: the hero's shadow comes loose, first helps, then hunts, and
## must be beaten in its own footsteps. Eli waits at the end. Laid out by
## tools/level/chapter_5_layout.py.

var _won: bool = false
var _duel: bool = false
var _caught: int = 0 ## how often the light took hold of the shadow

@onready var _shade: ShadowSelf = $Shade
@onready var _plates: Node2D = $Plates
@onready var _mirrors: Node2D = $Mirrors
@onready var _lock: LightLock = $Lock
@onready var _way: LightLock = $Way
@onready var _loose_line: Marker2D = $LooseLine
@onready var _chase_line: Marker2D = $ChaseLine
@onready var _refuge: Marker2D = $Refuge
@onready var _duel_lights: Array[LightShaft] = [$Shafts/DuelA, $Shafts/DuelB]
@onready var _extra_lamp: LightShaft = $Shafts/Extra
@onready var _eli: SilhouetteRig = $Eli


func _level_ready() -> void:
	_shade.hero = player
	_shade.is_lit = _is_lit
	_shade.sounded.connect(_play_near.bind(_shade))
	_shade.struck.connect(_on_shade_struck)
	_shade.beaten.connect(_on_shade_beaten)
	_shade.caught.connect(_on_shade_caught)
	_shade.shrugged.connect(_on_shade_shrugged)
	for plate: ShadePlate in _plates.get_children():
		plate.hero = player
		plate.shade = _shade
		plate.sounded.connect(_play_near.bind(plate))
	for mirror: LightMirror in _mirrors.get_children():
		mirror.is_lit = _is_lit
		mirror.turned.connect(sounds.play.bind(&"mirror"))
		_shafts.append(mirror)
	_lock.hero = player
	_lock.is_lit = _is_lit
	_lock.sounded.connect(_play_near.bind(_lock))
	_way.hero = player
	_way.is_lit = func(_point: Vector2) -> bool: return _won
	_way.sounded.connect(_play_near.bind(_way))
	for glass: MirrorGlass in $Glass.get_children():
		glass.hero = player


func _level_restore() -> void:
	var x := player.global_position.x
	for gate: WeightGate in _plates.get_children() + [_lock, _way]:
		gate.reset()
	_won = x > _way.global_position.x
	_duel = false
	_shade.leave()
	_shade.gentle = _mercy.ease_at(save.checkpoint)
	player.rig.casts = _won or x < _loose_line.global_position.x or not save.truths.has("double")
	if not player.rig.casts and x < _chase_line.global_position.x:
		_shade.start(ShadowSelf.Mode.FOLLOW)
	_light_duel(0)
	_extra_lamp.out = not save.truths.has("between")


func is_hunted() -> bool:
	return _shade.mode in [ShadowSelf.Mode.HUNT, ShadowSelf.Mode.DUEL] or super()


func _level_tick(x: float) -> void:
	if not player.is_on_floor():
		return
	if x >= 2090.0 and x < 2300.0:
		_scene_once("gallery", "mirror")
	elif x >= _chase_line.global_position.x and x < _refuge.global_position.x and _shade.mode != ShadowSelf.Mode.HUNT:
		_shade.leave()
		player.rig.casts = false
		await _scene_once("hostile", "hostile")
		_shade.start(ShadowSelf.Mode.HUNT)
	elif x >= _arena.global_position.x and x < _way.global_position.x and not _duel and not _won:
		_duel = true
		await _scene_once("shadow", "shadow")
		_shade.start(ShadowSelf.Mode.DUEL)
		_light_duel(0)


## A short scene the first time the hero comes by, and its hint after it.
func _scene_once(scene: String, hint: String) -> void:
	if _seen.has(scene):
		return
	_seen[scene] = true
	_foes.process_mode = Node.PROCESS_MODE_DISABLED
	await cutscenes.play(data["cutscenes"][scene])
	_foes.process_mode = Node.PROCESS_MODE_INHERIT
	_hint_once(hint)


## Which lights still burn after so many blows.
func _light_duel(hits: int) -> void:
	_duel_lights[0].out = hits == 1
	_duel_lights[1].out = hits == 2
	for light: LightShaft in _duel_lights:
		light.beckons = _duel and not _won


func _level_guide() -> String:
	if _shade.mode != ShadowSelf.Mode.DUEL:
		return ""
	return "shadow_moved" if _shade.hits > 0 and _hints.turn % 2 == 1 else "shadow"


## The light holds it: the moment to strike, told until the first blow lands.
func _on_shade_caught() -> void:
	_caught += 1
	if _shade.hits == 0 and (_caught <= 2 or _caught % 4 == 0) and not sounds.is_speaking():
		hint_wanted.emit(data["hints"]["shadow_now"])


func _on_shade_shrugged() -> void:
	if not _seen.has("shrugged"):
		_seen["shrugged"] = true
		hint_wanted.emit(data["hints"]["shadow_dark"])


func _on_shade_struck(left: int) -> void:
	camera.shake(12.0)
	_light_duel(3 - left)
	if left == 2:
		hint_wanted.emit(data["hints"]["shadow_moved"])


func _on_shade_beaten() -> void:
	camera.shake(16.0)
	sounds.play(&"dissolve")
	_duel_lights[0].out = false
	_duel_lights[1].out = false
	for light: LightShaft in _duel_lights:
		light.beckons = false
	await get_tree().create_timer(1.2, false).timeout
	if not _dying and player.state != Player.State.DEAD:
		await cutscenes.play(data["cutscenes"]["shadow_down"])


func _on_cue(cue: String) -> void:
	match cue:
		"loose":
			player.rig.casts = false
			sounds.play(&"forget")
			SandBurst.make(self, player.global_position + Vector2(0, -20), Vector2(26, 20), 50)
		"turn", "rise":
			sounds.play(&"growl")
			camera.shake(8.0)
		"home":
			player.rig.casts = true
			sounds.play(&"chime")
			SandBurst.make(self, player.global_position + Vector2(0, -20), Vector2(30, 24), 70)
		"open":
			_won = true
			camera.shake(6.0)
		"lamp":
			_eli.facing = -1.0
		"merchant":
			var merchant := cutscenes.other
			merchant.global_position = Vector2(_eli.global_position.x + 230.0, _eli.global_position.y)
			merchant.facing = -1.0
			merchant.fade = 0.0
			merchant.visible = true
			create_tween().tween_property(merchant, "fade", 1.0, 1.4)
			sounds.play(&"whisper")
		_:
			super(cue)


func _level_answered(spot: TraceSpot, right: bool) -> void:
	match spot.trace_id:
		"double":
			if right:
				await cutscenes.play(data["cutscenes"]["follow"])
				_shade.start(ShadowSelf.Mode.FOLLOW)
				_hint_once("plate")
			else:
				_hint_now("plate_lie")
				_reopen(spot)
		"between":
			_extra_lamp.out = not save.truths.has("between")
