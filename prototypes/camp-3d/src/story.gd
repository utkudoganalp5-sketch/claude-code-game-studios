class_name Story
extends Node
## Runs the chapter: places one after another, tracks to read, falls and new tries, the title and the end.

const SAVE := "user://camp3d.cfg"
const PLACES: Dictionary[String, GDScript] = {"camp": preload("res://src/place_camp.gd"), "well": preload("res://src/place_well.gd"), "rest": preload("res://src/place_rest.gd"), "court": preload("res://src/place_court.gd"),
	"road": preload("res://src/place_road.gd"), "market": preload("res://src/place_market.gd"), "guard": preload("res://src/place_guard.gd"), "weigh": preload("res://src/place_weigh.gd"),
	"evening": preload("res://src/place_evening.gd"), "bottom": preload("res://src/place_bottom.gd"), "street": preload("res://src/place_street.gd"), "lid": preload("res://src/place_lid.gd"), "voice": preload("res://src/place_voice.gd"),
	"gale": preload("res://src/place_gale.gd"), "line": preload("res://src/place_line.gd"), "roofs": preload("res://src/place_roofs.gd"), "windgate": preload("res://src/place_windgate.gd"), "storm": preload("res://src/place_storm.gd")}
const NIGHT: Array[String] = ["road", "market", "guard", "weigh"]
## The first well: dark too, but under another sky.
const WELL: Array[String] = ["bottom", "street", "lid", "voice"]
## The places a chapter opens in, with a scene of their own.
const OPENING: Array[String] = ["evening", "camp", "road", "bottom", "gale", "storm"]
## Seconds without getting further before the last hint comes back.
const STUCK := 15.0

var camp: Camp3D
var sounds := Sounds.new()
var screen := Screen.new()
var pilot: Pilot
var data: Dictionary
var place: Place3D
var place_name: String = ""
var over: bool = false
## A scene has the player.
var busy: bool = true
var near: String = "" ## the tracks within reach

var _read: Dictionary[String, bool] = {}
var _tracks: Dictionary[String, Tracks3D] = {}
var _walls: Dictionary[String, Course.Block] = {}
var _told: Dictionary[String, bool] = {}
var _back: int = 0
var _open: String = "" ## the tracks being read
var _last_hint: String = ""
var _best: float = -INF
var _idle: float = 0.0
var _run: int = 0


func _init(scene: Camp3D) -> void:
	camp = scene


func _ready() -> void:
	InputActions.register()
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	add_child(sounds)
	screen.sounds = sounds
	add_child(screen)
	screen.picked.connect(_picked)
	screen.chosen.connect(choose)
	var hero := camp.hero
	hero.sounded.connect(sounds.cue)
	hero.stepped.connect(func(_at: Vector3, _left: bool, hard: float) -> void: sounds.cue(&"step" if hard > 0.4 else &"soft"))
	hero.noise_made.connect(func(at: float, reach: float) -> void:
		for foe: Husk3D in camp.foes:
			foe.hear(at, reach * place.hearing()))
	hero.health_changed.connect(screen.wound)
	hero.died.connect(_died)
	title()


# --- places

func title() -> void:
	_run += 1
	over = false
	_load("court")
	scene(true, false)
	(place as PlaceCourt).pose()
	var mine := _run
	await _ready_behind_black()
	if mine != _run:
		return
	var first := OS.has_feature("web") and _run == 1 # the page has shown the name already
	screen.fade(0.0, 0.05 if first else 2.2)
	var entries: Array[Array] = [[&"play", "Play"], [&"next", "Chapter 2"], [&"third", "Chapter 3"], [&"fourth", "Chapter 4"], [&"watch", "Watch it play"]]
	if _saved() != "camp":
		entries[0][1] = "Start over"
		entries.push_front([&"go_on", "Continue"])
	screen.title(entries, first)
	if first: # the page's own picture goes when this one is there
		await _wait(0.25)
		JavaScriptBridge.eval("window.gameReady && window.gameReady()")


func _picked(what: StringName) -> void:
	if what == &"resume":
		screen.close_pause()
		return
	if get_tree().paused:
		screen.close_pause()
	screen.card("", "")
	screen.menu([])
	if what != &"skip":
		stop_robot()
	match what:
		&"title":
			title()
		&"skip":
			screen.quiet()
			screen.close_reading()
			go("camp")
		&"next":
			go("road")
		&"third":
			go("bottom")
		&"fourth":
			go("gale")
		&"go_on":
			go(_saved())
		_:
			if what == &"watch":
				pilot = Pilot.new(self)
				add_child(pilot)
			go("evening")


## Starts play, for the tools that watch it.
func start(robot: bool) -> void:
	_picked(&"watch" if robot else &"play")


## Fades over into a place.
func go(to: String) -> void:
	_run += 1
	scene(true, false)
	over = false
	screen.fade(1.0, 0.5)
	var mine := _run
	await _wait(0.6)
	if mine != _run:
		return
	_load(to)
	await _ready_behind_black()
	if mine != _run:
		return
	camp.may_change = false
	if pilot == null and to not in ["evening", "camp"]:
		var file := ConfigFile.new()
		file.set_value("chapter", "place", to)
		file.save(SAVE)
	if to in OPENING:
		await place.enter()
	else:
		scene(false)
		place.enter()
	if mine == _run:
		screen.goal(data["places"][to]["goal"])


## Everything that costs time once: sounds unpacked, looks compiled, letters drawn.
func _ready_behind_black() -> void:
	var mine := _run
	await screen.warm()
	await sounds.warm(place_name)
	if mine == _run:
		await camp.warm()


func _saved() -> String:
	var file := ConfigFile.new()
	file.load(SAVE)
	var to := String(file.get_value("chapter", "place", "camp"))
	return to if PLACES.has(to) else "camp"


func _load(to: String) -> void:
	var about: Dictionary = data["places"][to]
	if place:
		place.free()
	place_name = to
	_read.clear()
	_told.clear()
	_tracks.clear()
	_walls.clear()
	_back = 0
	_best = -INF
	_open = ""
	_last_hint = ""
	camp.echo.visible = false
	camp.reading = INF
	camp.rise = 0.0
	camp.near_goal = 0.0
	camp.orbit_goal = 0.0
	screen.close_reading()
	sounds.storm(0.0)
	sounds.end_theme()
	camp.load_place(about.get("world", to), about["shafts"], to in NIGHT or to in WELL, to in WELL, about.get("page", INF), about.get("fine", 1.0))
	sounds.nightfall(to in NIGHT or to in WELL)
	camp.set_cloud(-999.0, 0.0)
	var start := Vector2(about["start"][0], about["start"][1])
	camp.course.solids.append(Rect2(start.x - 2.4, 0, 0.5, 9))
	camp.course.solids.append(Rect2(float(about["end"]) + 0.9, 0, 0.5, 9))
	for id: String in data["readings"]:
		var r: Dictionary = data["readings"][id]
		if r["place"] != to:
			continue
		var t := Tracks3D.new(r["marks"], r["x"], Camp3D.grain)
		camp.here.add_child(t)
		_tracks[id] = t
		for m: Array in r["marks"]:
			if int(m[3]) < 3:
				camp.press(Vector3(float(r["x"]) + m[0], 0, m[1]), 1.0, 1.0)
		if r.has("wall"):
			_walls[id] = camp.course.add(Rect2(r["wall"], 0, 0.3, 9))
	camp.show_prints()
	place = PLACES[to].new(self)
	add_child(place)
	place.build()
	camp.hero.revive(start)
	camp.settle()


## Listens to a Husk. Returns it.
func meet(foe: Husk3D) -> Husk3D:
	foe.sounded.connect(func(what: StringName) -> void:
		if absf(foe.position.x - camp.hero.position.x) > 13.0:
			return
		sounds.cue(what)
		if what == &"thud" and once("dark"):
			hint("echo_dark" if place is PlaceVoice else "fight")
		elif what == &"growl" and foe.bait == null and once("arm"):
			hint("through"))
	foe.slipped.connect(func() -> void: hint("counter"))
	return foe


## The camera and the hands: a scene takes them, play gives them back.
func scene(on: bool, with_bars: bool = true) -> void:
	busy = on
	camp.hero.awake = not on
	if on:
		camp.hero.velocity.x = 0.0
	screen.play_mode(not on)
	if on:
		screen.hint("", "")
	else:
		camp.hero.stroll(INF)
	screen.bars(on and with_bars)
	if not on:
		camp.release(1.1)
	_idle = 0.0


func once(what: String) -> bool:
	if _told.has(what):
		return false
	_told[what] = true
	return true


func hint(key: String) -> void:
	var h: Array = data["hints"][key]
	screen.hint(h[0], h[1])
	if key not in ["counter", "through"]:
		_last_hint = key
	_idle = 0.0


func is_read(id: String) -> bool:
	return _read.has(id)


## The nearest tracks still unread, or "".
func next_reading() -> String:
	for id: String in _tracks:
		if not _read.has(id):
			return id
	return ""


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false, true).timeout


# --- play

func _physics_process(delta: float) -> void:
	screen.rate.text = camp.rate_text
	if place == null:
		return
	var hero := camp.hero
	var x := hero.position.x
	var angry := false
	for foe: Husk3D in camp.foes:
		if foe.can_be_hit() and foe.brain.state != SusuzBrain.State.DORMANT and not (foe.restless and foe.brain.state == SusuzBrain.State.SEARCH) and foe.bait == null and absf(foe.position.x - x) < 9.0:
			angry = true
	sounds.mood(1.0 if angry else 0.0, absf(x - Camp3D.FIRE.x) if place_name == "camp" else 99.0, delta)
	if hero.position.y < -3.2:
		hero.lose()
	place.tick(delta)
	if busy:
		screen.controls.trace_near = false
		near = ""
		return
	camp.near_goal = 0.16 if angry and camp.rise == 0.0 else 0.0
	near = ""
	for id: String in _tracks:
		if not _read.has(id) and absf(x - float(data["readings"][id]["x"])) < 1.7 and hero.grounded and not angry:
			near = id
	screen.controls.trace_near = near != ""
	if near != "":
		if once("near" + near):
			hint("near")
		if Input.is_action_just_pressed(&"interact"):
			_open_reading(near)
			return
	for id: String in _walls:
		if not _read.has(id) and x > float(data["readings"][id]["wall"]) - 0.5 and once("wall" + id):
			hint("unread")
	var about: Dictionary = data["places"][place_name]
	for g: Array in about["guide"]:
		if x > g[0] and once("guide%s" % g[0]):
			hint(g[1])
	var backs: Array = about["back"]
	while hero.grounded and _back + 1 < backs.size() and x >= backs[_back + 1][0] and hero.position.y > float(backs[_back + 1][1]) - 0.2:
		_back += 1
	_mind_the_stuck(x, angry, delta)
	if x > about["end"] and about["next"] != "":
		go(about["next"])


## Whoever gets no further hears the last hint again.
func _mind_the_stuck(x: float, angry: bool, delta: float) -> void:
	if x > _best + 0.8:
		_best = x
		_idle = 0.0
	_idle += delta
	if _idle > STUCK and _last_hint != "":
		var id := next_reading()
		if id != "" and x > float(data["readings"][id]["x"]) + 1.7 and not angry:
			hint("unread")
		else:
			hint(_last_hint)


func _died() -> void:
	var mine := _run
	await _wait(1.0)
	screen.fade(1.0, 0.45)
	await _wait(0.6)
	if mine != _run:
		return
	camp.may_change = true
	camp.fit_sharpness()
	var at: Array = data["places"][place_name]["back"][_back]
	for foe: Husk3D in camp.foes:
		if foe.can_be_hit():
			foe.reset()
	camp.hero.revive(Vector2(at[0], at[1]))
	place.restore(at[0])
	camp.settle()
	await get_tree().process_frame
	await get_tree().process_frame
	camp.may_change = false
	screen.fade(0.0, 0.5)


# --- tracks

func _open_reading(id: String) -> void:
	var mine := _run
	var r: Dictionary = data["readings"][id]
	var t := _tracks[id]
	var at: float = r["x"]
	_open = id
	scene(true, false)
	screen.hint("", "")
	camp.hero.facing = 1.0
	camp.hero.kneel = true
	camp.reading = at
	sounds.cue(&"gust")
	t.show_part(0.0, 1.15)
	camp.puff(Vector3(at, 0, 0.42), 0.6)
	await _wait(1.0)
	if mine != _run:
		return
	screen.open_reading(r["title"])
	var count: int = (r["marks"] as Array).size()
	for i: int in count:
		var k := i
		t.create_tween().tween_method(func(f: float) -> void: t.show_part(k + f, 1.15), 0.0, 1.0, 0.15)
		if i % 2 == 0:
			sounds.cue(&"soft")
		await _wait(0.15)
		if mine != _run:
			return
	t.show_part(99.0, 1.15)
	for c: Array in r["clues"]:
		await _wait(0.45)
		if mine != _run:
			return
		screen.add_clue(get_viewport().get_camera_3d().unproject_position(Vector3(at + c[0], 0.0, c[1])), c[2])
	await _wait(0.5)
	if mine != _run:
		return
	screen.offer(r["options"])


func choose(which: int) -> void:
	if _open == "":
		return
	var id := _open
	var r: Dictionary = data["readings"][id]
	if which != int(r["correct"]):
		sounds.cue(&"wrong")
		screen.refuse(which, r["no"][which])
		return
	var mine := _run
	_open = ""
	_read[id] = true
	sounds.cue(&"chime")
	screen.answer(r["truth"])
	_tracks[id].fade(1.6, 0.0, 3.4)
	if _walls.has(id):
		_walls[id].solid = false
	await _wait(4.6)
	if mine != _run:
		return
	screen.close_reading()
	screen.bars(true)
	camp.hero.kneel = false
	camp.reading = INF
	if data["readings"][id].has("memory"):
		camp.hero.stroll(maxf(float(data["readings"][id]["x"]) - 1.75, float(data["places"][place_name]["start"][0]) - 0.6))
	place.answered(id)


# --- the end, and the robot

func finish() -> void:
	over = true
	stop_robot()
	var file := ConfigFile.new()
	file.set_value("chapter", "place", {"court": "road", "weigh": "bottom", "voice": "gale"}.get(place_name, "camp"))
	file.save(SAVE)
	screen.bars(false)
	screen.play_mode(false)
	if place_name == "court":
		screen.card("End of chapter 1", "He sold his shadow for you. Now you know what it cost.")
		screen.menu([[&"next", "On to chapter 2"], [&"title", "Title screen"]])
	elif place_name == "weigh":
		screen.card("End of chapter 2", "The voice that called him was yours.")
		screen.menu([[&"third", "On to chapter 3"], [&"title", "Title screen"]])
	elif place_name == "voice":
		screen.card("End of chapter 3", "He promised to find your tracks before the wind did. Now you read his.")
		screen.menu([[&"fourth", "On to chapter 4"], [&"title", "Title screen"]])
	else:
		screen.card("End of chapter 4", "He held the gate for people whose names he never knew.")
		screen.menu([[&"title", "Title screen"], [&"play", "Play again"]])


func stop_robot() -> void:
	if pilot:
		pilot.stop()
		pilot = null


func _input(event: InputEvent) -> void:
	if pilot and event is InputEventScreenTouch and event.pressed: # whoever touches takes over
		stop_robot()
		screen.hint("move", "Your turn.", 2.0)
