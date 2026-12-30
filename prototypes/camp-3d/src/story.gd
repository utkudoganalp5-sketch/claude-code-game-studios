class_name Story
extends CanvasLayer
## What happens at the camp: wake, read the tracks, follow Eli in the sand, meet the first Husk.
## Also everything drawn over the picture.

const TRACKS := Vector2(-2.6, -0.15)
const HUSK_AT := Vector2(18.9, 1.0)
const END := 27.6
const SPEAKERS: Dictionary[String, Color] = {"You": Color("63d8d4")}
const OPTIONS: Array[String] = ["He ran away", "He sat with me, then slipped away", "Someone dragged him off"]
const WHY_NOT: Array[String] = ["Someone running away doesn't kneel by a bed for hours.", "", "There is only one pair of feet here."]
const TRUTH := "Eli sat by your bed for three days. When your fever broke, he slipped away, quietly, so you could sleep."

var camp: Camp3D
var sounds := Sounds.new()
var controls := TouchControls.new()
var pilot: Pilot
## True once the tracks are read.
var read: bool = false
var over: bool = false
var choices: Array[Button] = []

var _line := Label.new()
var _who := Label.new()
var _hint := Label.new()
var _title := Label.new()
var _sub := Label.new()
var _rate := Label.new()
var _fade := ColorRect.new()
var _wound := TextureRect.new()
var _menu := VBoxContainer.new()
var _clues: Array[Label] = []
var _told: Dictionary[String, bool] = {}
var _hint_tween: Tween
var _line_tween: Tween
var _line_id: int = 0
var _back := Vector2(-2.9, 0.0)
var _wall := Rect2(1.6, 0.0, 0.3, 6.0)
var _theme := Theme.new()


func _init(scene: Camp3D) -> void:
	camp = scene


func _ready() -> void:
	InputActions.register()
	camp.course.solids.append(_wall)
	camp.course.solids.append(Rect2(-7.5, 0, 0.5, 6))
	camp.course.solids.append(Rect2(28.4, 0, 0.5, 6))
	add_child(sounds)
	_draw_over()
	var hero := camp.hero
	hero.sounded.connect(sounds.cue)
	hero.stepped.connect(func(_at: Vector3, _left: bool, hard: float) -> void: sounds.cue(&"step" if hard > 0.4 else &"soft"))
	hero.noise_made.connect(camp.husk.hear)
	hero.health_changed.connect(func(share: float) -> void: create_tween().tween_property(_wound, "modulate:a", (1.0 - share) * 1.1, 0.25))
	hero.died.connect(_died)
	var husk := camp.husk
	husk.sounded.connect(_husk_sounded)
	husk.slipped.connect(func() -> void: hint("It stumbles! Strike now."))
	husk.gone.connect(func() -> void:
		if not over:
			_later(1.6, func() -> void: say("This used to be a person.")))
	camp.echo.crumbled.connect(func() -> void:
		sounds.cue(&"gust")
		hint("The sand holds his shape only in the light. Go on, up the ruins.", 5.0))
	_wake(false)


func _process(delta: float) -> void:
	_rate.text = camp.rate_text
	var hero := camp.hero
	var angry := camp.husk.visible and camp.husk.brain.state not in [SusuzBrain.State.DORMANT, SusuzBrain.State.DISSOLVE]
	sounds.mood(1.0 if angry else 0.0, absf(hero.position.x - Camp3D.FIRE.x), delta)
	camp.near_goal = 0.16 if angry and hero.awake else camp.near_goal if not hero.awake else 0.0
	if not hero.awake or over:
		controls.trace_near = false
		return
	var x := hero.position.x
	controls.trace_near = not read and x > TRACKS.x - 0.9 and x < TRACKS.y + 0.9
	if controls.trace_near:
		if _once("near"):
			hint("Tap the footprint to read the tracks.")
		if Input.is_action_just_pressed(&"interact"):
			_read_tracks()
	if not read and x > 1.2 and _once("wall"):
		hint("Read the tracks by the bed first.")
	if x > 9.6 and _once("jump"):
		hint("The arrow jumps. Hold it to jump higher.")
	if x > 14.2 and camp.husk.can_be_hit() and _once("husk"):
		hint("A Husk sleeps in the shade. Walk softly, or lure it out into the sun.", 6.0)
	if x > 23.2 and _once("gate"):
		hint("Too low to walk under. Roll.")
	if x > 11.0 and hero.grounded:
		_back = Vector2(11.0, 0.0) if x < 23.0 else Vector2(23.0, 0.0)
	if x > END:
		_finish()


func _once(what: String) -> bool:
	if _told.has(what):
		return false
	_told[what] = true
	return true


func _later(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds, true, true).timeout.connect(what)


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, true, true).timeout


## Puts everything back. begin: straight into play, else the title waits.
func _wake(begin: bool) -> void:
	_told.clear()
	over = false
	if read:
		read = false
		camp.course.solids.append(_wall)
	camp.tell(TRACKS.x, TRACKS.y, 0.35)
	camp.echo.visible = false
	camp.husk.reset(HUSK_AT)
	camp.hero.revive(Vector2(-2.9, 0.0))
	_back = Vector2(-2.9, 0.0)
	camp.hero.awake = false
	camp.near_goal = 0.75
	camp.orbit_goal = 0.35
	controls.visible = false
	_title.text = "" if begin else "BEFORE THE WIND"
	_sub.text = "" if begin else "The camp, in 3D"
	_menu.visible = not begin
	if begin:
		_open()
	else:
		create_tween().tween_property(_fade, "color:a", 0.0, 1.2)


func _open() -> void:
	_menu.visible = false
	_title.text = ""
	_sub.text = ""
	create_tween().tween_property(_fade, "color:a", 0.0, 0.8)
	await say("This morning, the fever is gone. And so is Eli.")
	camp.near_goal = 0.0
	camp.orbit_goal = 0.0
	await say("Eli? Eli! Where are you?", "You")
	camp.hero.awake = true
	controls.visible = true
	hint("Left thumb: walk. Push further to run.")


func _read_tracks() -> void:
	var hero := camp.hero
	hero.awake = false
	hero.facing = 1.0
	controls.visible = false
	camp.reading = (TRACKS.x + TRACKS.y) * 0.5
	hint("")
	sounds.cue(&"gust")
	await _wait(0.9)
	for side: float in [-0.13, 0.13]: # knees, pressed deep
		for k: int in 3:
			camp.press(Vector3(TRACKS.x + 0.08 + k * 0.05, 0.0, 0.42 + side), 1.0, 1.0)
	camp.show_prints()
	camp.puff(Vector3(TRACKS.x + 0.1, 0, 0.42), 0.6)
	_glow(1.3, 0.5)
	for i: int in 5:
		await _wait(0.16)
		camp.press(Vector3(TRACKS.x + 0.55 + i * 0.4, 0.0, 0.40 + (0.08 if i % 2 else -0.08)), 1.0, 0.8)
		camp.show_prints()
		sounds.cue(&"soft")
	await _wait(0.3)
	_place(_clues[0], Vector3(TRACKS.x + 0.1, 0.0, 0.85), "Knees, pressed deep:\nhe sat here for hours")
	_place(_clues[1], Vector3(TRACKS.x + 1.6, 0.0, 0.85), "Small, careful steps")
	_title.text = "Tracks by your bed"
	_sub.text = "What happened here?"
	for b: Button in choices:
		b.visible = true
		b.disabled = false


func _place(clue: Label, at: Vector3, text: String) -> void:
	clue.text = text
	clue.reset_size()
	clue.position = get_viewport().get_camera_3d().unproject_position(at) - Vector2(clue.size.x * 0.5, 0)
	clue.visible = true


func _glow(to: float, seconds: float) -> void:
	create_tween().tween_method(func(k: float) -> void: camp.tell(TRACKS.x, TRACKS.y, k), 0.35, to, seconds)


func _choose(which: int) -> void:
	if WHY_NOT[which] != "":
		choices[which].disabled = true
		sounds.cue(&"wrong")
		_sub.text = WHY_NOT[which]
		return
	read = true
	sounds.cue(&"chime")
	for b: Button in choices:
		b.visible = false
	for clue: Label in _clues:
		clue.visible = false
	_title.text = ""
	_sub.text = TRUTH
	camp.course.solids.erase(_wall)
	camp.echo.rise(TRACKS.x + 1.9, 11.7)
	await _wait(1.0)
	camp.reading = INF
	await _wait(3.6)
	_sub.text = ""
	_glow(0.0, 1.0)
	controls.visible = true
	camp.hero.awake = true
	await say("Then he walked east, and was careful not to wake you.")
	hint("Follow him.", 3.0)


func _husk_sounded(what: StringName) -> void:
	sounds.cue(what)
	if what == &"thud" and _once("dark"):
		hint("The shade protects it. Fight it in the sunlight.")
	elif what == &"growl" and _once("arm"):
		hint("Arms up? Roll through it, then strike.")


func _died() -> void:
	await _wait(0.9)
	create_tween().tween_property(_fade, "color:a", 1.0, 0.5)
	await _wait(0.7)
	if camp.husk.can_be_hit():
		camp.husk.reset(HUSK_AT)
	camp.hero.revive(_back)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)


func _finish() -> void:
	over = true
	camp.hero.awake = false
	controls.visible = false
	hint("")
	create_tween().tween_property(_fade, "color:a", 0.72, 1.4)
	await _wait(1.2)
	_title.text = "To be continued"
	_sub.text = "End of the 3D trial"
	_menu.visible = true


## Shows and speaks a line, and waits until it is said.
func say(text: String, who: String = "") -> void:
	_line_id += 1
	var mine := _line_id
	var long := maxf(1.8, sounds.speak(text) + 0.35)
	_line.text = text
	_who.text = who
	_who.modulate = SPEAKERS.get(who, Color.WHITE)
	if _line_tween:
		_line_tween.kill()
	_line_tween = create_tween().set_parallel()
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.25)
	await _wait(long)
	if mine == _line_id:
		_line_tween = create_tween()
		_line_tween.tween_property(_line, "modulate:a", 0.0, 0.3)
		_who.text = ""


func hint(text: String, seconds: float = 4.5) -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint.text = text
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.3)
	_hint_tween.tween_interval(seconds)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.7)


## Starts play, by a player or by the robot.
func start(robot: bool) -> void:
	if _title.text == "":
		return
	stop_robot()
	if robot:
		pilot = Pilot.new(self)
		add_child(pilot)
	if over or _told.size() > 0:
		_wake(true)
	else:
		_open()


func stop_robot() -> void:
	if pilot:
		pilot.stop()
		pilot = null


func _input(event: InputEvent) -> void:
	if pilot and event is InputEventScreenTouch and event.pressed: # whoever touches takes over
		stop_robot()
		hint("Your turn.", 2.0)


func _draw_over() -> void:
	var face := load("res://ui/marcellus.ttf") as Font
	_theme.default_font = face
	_wound.texture = _edge()
	_wound.modulate.a = 0.0
	_wound.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.color = Color(0.03, 0.015, 0.03, 1.0)
	for full: Control in [_wound, _fade, controls]:
		full.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(full)
	_text(_line, 30, 1.0, -112.0)
	_text(_who, 20, 1.0, -158.0)
	_text(_hint, 26, 0.0, 96.0)
	_text(_title, 50, 0.0, 128.0)
	_text(_sub, 26, 0.0, 196.0)
	_line.anchor_left = 0.24
	_line.anchor_right = 0.74
	_line.offset_top = -124.0
	_line.offset_bottom = -30.0
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.modulate.a = 0.0
	_hint.modulate.a = 0.0
	_rate.theme = _theme
	_rate.modulate.a = 0.45
	_rate.add_theme_font_size_override(&"font_size", 16)
	_rate.position = Vector2(16, 12)
	add_child(_rate)
	for i: int in 2:
		var clue := Label.new()
		clue.theme = _theme
		clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clue.add_theme_font_size_override(&"font_size", 24)
		clue.add_theme_color_override(&"font_color", Color("ffd9a0"))
		clue.add_theme_constant_override(&"outline_size", 8)
		clue.add_theme_color_override(&"font_outline_color", Color(0.08, 0.03, 0.04, 0.8))
		clue.visible = false
		add_child(clue)
		_clues.append(clue)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 18)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -132.0
	row.offset_bottom = -44.0
	add_child(row)
	for i: int in OPTIONS.size():
		var b := _button(OPTIONS[i], Vector2(372, 88), 22)
		b.visible = false
		b.pressed.connect(_choose.bind(i))
		row.add_child(b)
		choices.append(b)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override(&"separation", 18)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.offset_left = -150.0
	_menu.offset_right = 150.0
	_menu.offset_top = -290.0
	_menu.offset_bottom = -70.0
	add_child(_menu)
	for robot: bool in [false, true]:
		var b := _button("Watch it play" if robot else "Play", Vector2(300, 84), 30)
		b.pressed.connect(start.bind(robot))
		_menu.add_child(b)


func _text(label: Label, size: int, down: float, at: float) -> void:
	label.theme = _theme
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.anchor_left = 0.12
	label.anchor_right = 0.88
	label.anchor_top = down
	label.anchor_bottom = down
	label.offset_top = at
	label.offset_bottom = at + size * 1.5
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_constant_override(&"outline_size", 8)
	label.add_theme_color_override(&"font_outline_color", Color(0.08, 0.03, 0.04, 0.75))
	add_child(label)


func _button(text: String, size: Vector2, letters: int) -> Button:
	var b := Button.new()
	b.theme = _theme
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", letters)
	for look: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.10, 0.05, 0.09, 0.82 if look != &"disabled" else 0.4)
		if look == &"pressed":
			box.bg_color = Color(0.45, 0.22, 0.12, 0.9)
		box.border_color = Color(1.0, 0.78, 0.5, 0.65 if look != &"disabled" else 0.15)
		box.set_border_width_all(2)
		box.set_corner_radius_all(14)
		b.add_theme_stylebox_override(look, box)
	return b


func _edge() -> Texture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.6, 0.04, 0.02, 0.0), Color(0.6, 0.04, 0.02, 0.0), Color(0.6, 0.04, 0.02, 0.8)])
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = ramp
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 1.0)
	return t
