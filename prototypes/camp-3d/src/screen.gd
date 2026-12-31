class_name Screen
extends CanvasLayer
## Everything drawn over the picture: words, hints, answers, the title and the pause.

signal chosen(which: int)
signal picked(what: StringName) ## play, go_on, watch, resume, again, title

const SPEAKERS: Dictionary[String, Color] = {"You": Color("63d8d4"), "Eli": Color("ff9d7a"), "The merchant": Color("c9a0ff"), "The Weigher": Color("c9a0ff"), "A voice": Color("9fd8ff")}
const INK := Color(0.075, 0.035, 0.07)
const GOLD := Color(1.0, 0.80, 0.52)

var controls := TouchControls.new()
var choices: Array[Button] = []
var rate := Label.new()
var sounds: Sounds

var _theme := Theme.new()
var _band := TextureRect.new()
var _line := Label.new()
var _who := Label.new()
var _hint := PanelContainer.new()
var _hint_text := Label.new()
var _hint_icon := HintIcon.new()
var _title := Label.new()
var _sub := Label.new()
var _name := Label.new()
var _motto := Label.new()
var _rule := TextureRect.new()
var _title_tweens: Array[Tween] = []
var _grit := CPUParticles2D.new()
var _goal := Label.new()
var _fade := ColorRect.new()
var _wound := TextureRect.new()
var _bars: Array[ColorRect] = []
var _menu := VBoxContainer.new()
var _row := HBoxContainer.new()
var _head := PanelContainer.new()
var _head_title := Label.new()
var _head_sub := Label.new()
var _pause := Button.new()
var _leave := Button.new()
var _clues: Array[Clue] = []
var _hint_tween: Tween
var _line_tween: Tween
var _goal_tween: Tween
var _line_id: int = 0
var _skip: bool = false
var _warm: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_theme.default_font = load("res://ui/marcellus.ttf")
	_wound.texture = _edge()
	_wound.modulate.a = 0.0
	_wound.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.color = Color(0.03, 0.015, 0.03, 1.0)
	_full(_wound)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.01, 0.02)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		add_child(bar)
		_bars.append(bar)
	_band.texture = _strip()
	_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_band.offset_top = -190.0
	_band.modulate.a = 0.0
	add_child(_band)
	_full(controls)
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	_label(_line, 30, 1.0, -132.0)
	_line.anchor_left = 0.24
	_line.anchor_right = 0.74
	_line.offset_bottom = -28.0
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.modulate.a = 0.0
	_label(_who, 21, 1.0, -164.0)
	_who.anchor_left = 0.24
	_who.anchor_right = 0.74
	_make_hint()
	_label(_goal, 24, 0.0, 26.0)
	_goal.modulate = Color(GOLD, 0.0)
	_full(_fade)
	_label(_title, 56, 0.0, 120.0)
	_label(_sub, 26, 0.0, 200.0)
	_make_title()
	_make_reading()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override(&"separation", 14)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.offset_left = -170.0
	_menu.offset_right = 170.0
	_menu.offset_top = -380.0
	_menu.offset_bottom = -50.0
	add_child(_menu)
	_dress(_pause, "II", Vector2(58, 50), 20)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.offset_left = -78.0
	_pause.offset_right = -20.0
	_pause.offset_top = 16.0
	_pause.offset_bottom = 66.0
	_pause.visible = false
	_pause.pressed.connect(_toggle_pause)
	add_child(_pause)
	_dress(_leave, "Skip", Vector2(96, 50), 20)
	_leave.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_leave.offset_top = 16.0
	_leave.offset_bottom = 66.0
	_leave.visible = false
	_leave.pressed.connect(func() -> void: picked.emit(&"skip"))
	add_child(_leave)
	rate.theme = _theme
	rate.modulate.a = 0.4
	rate.add_theme_font_size_override(&"font_size", 16)
	rate.position = Vector2(16, 12)
	add_child(rate)
	get_window().size_changed.connect(fit)
	fit()


## A call or another app: the game waits where it is.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready():
		controls.release()
		if _pause.visible and not get_tree().paused:
			_toggle_pause()


## Suits the words and buttons to the device: larger on a phone, and clear of its camera and corners.
func fit() -> void:
	var window := get_window()
	var long := maxf(window.size.x, window.size.y) / maxf(1.0, minf(window.size.x, window.size.y))
	window.content_scale_factor = 1.15 if long > 1.9 else 1.0
	var edge := Vector4.ZERO # left, top, right, bottom, in the picture's own points
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var k := get_viewport().get_visible_rect().size.x / maxf(1.0, window.size.x)
		edge = Vector4(safe.position.x, safe.position.y, window.size.x - safe.end.x, window.size.y - safe.end.y).max(Vector4.ZERO) * k
	controls.inset = Vector3(edge.x, edge.z, edge.w * 0.5)
	_pause.offset_left = -78.0 - edge.z
	_pause.offset_right = -20.0 - edge.z
	_leave.offset_left = -116.0 - edge.z
	_leave.offset_right = -20.0 - edge.z
	rate.position.x = 16.0 + edge.x
	_row.offset_left = maxf(0.0, edge.x)
	_row.offset_right = -maxf(0.0, edge.z)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not controls.visible and not get_tree().paused:
		_skip = true # a tap moves a scene on


## Draws all letters once in every size, under the black.
func warm() -> void:
	if _warm:
		return
	_warm = true
	var all := ""
	for i: int in range(33, 127):
		all += char(i)
	for size: int in [16, 21, 22, 24, 25, 26, 30, 40, 56]:
		for edge: int in [0, 7]:
			var l := Label.new()
			_letters(l, size)
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.add_theme_constant_override(&"outline_size", edge)
			l.text = all + "—’"
			add_child(l)
			move_child(l, 0)
			get_tree().create_timer(0.2, true).timeout.connect(l.queue_free)
	await get_tree().process_frame


# --- words

## Shows and speaks a line, and waits until it is said or tapped away.
func say(text: String, who: String = "", rest: float = 0.35) -> void:
	_line_id += 1
	var mine := _line_id
	var left := maxf(1.6, sounds.speak(text) + rest)
	_line.text = text
	_who.text = who
	_who.modulate = SPEAKERS.get(who, Color.WHITE)
	if _line_tween:
		_line_tween.kill()
	_line_tween = create_tween().set_parallel()
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.25)
	_line_tween.tween_property(_band, "modulate:a", 1.0, 0.25)
	_skip = false
	while left > 0.0 and not _skip and mine == _line_id:
		await get_tree().physics_frame
		if not get_tree().paused:
			left -= get_physics_process_delta_time()
	if _skip and not controls.visible:
		sounds.hush()
	if mine == _line_id:
		_line_tween = create_tween().set_parallel()
		_line_tween.tween_property(_line, "modulate:a", 0.0, 0.3)
		_line_tween.tween_property(_band, "modulate:a", 0.0, 0.4)
		_who.text = ""


## Ends the line that is being said.
func quiet() -> void:
	_line_id += 1
	_who.text = ""
	_line.modulate.a = 0.0
	_band.modulate.a = 0.0
	sounds.hush()


## A hint with the picture of its button.
func hint(icon: String, text: String, seconds: float = 5.0) -> void:
	if _hint_tween:
		_hint_tween.kill()
	if text == "":
		_hint_tween = create_tween()
		_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.2)
		return
	_hint_icon.show_icon(icon)
	_hint_text.text = text
	_hint.reset_size()
	var size := _hint.get_combined_minimum_size()
	_hint.position = Vector2((_hint.get_viewport_rect().size.x - size.x) * 0.5, 62.0)
	_hint.modulate.a = 0.0
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.35)
	_hint_tween.parallel().tween_property(_hint, "position:y", 78.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hint_tween.tween_interval(seconds)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.6)


func goal(text: String) -> void:
	if _goal_tween:
		_goal_tween.kill()
	_goal.text = "—  %s  —" % text
	_goal_tween = create_tween()
	_goal_tween.tween_property(_goal, "modulate:a", 1.0, 0.8)
	_goal_tween.tween_interval(3.6)
	_goal_tween.tween_property(_goal, "modulate:a", 0.0, 1.0)


func fade(to: float, seconds: float) -> void:
	create_tween().tween_property(_fade, "color:a", to, seconds)


func bars(on: bool) -> void:
	var high := 1.0 if on else 0.0
	create_tween().tween_property(_bars[0], "offset_bottom", 62.0 * high, 0.7).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_bars[1], "offset_top", -112.0 * high, 0.7).set_trans(Tween.TRANS_SINE)


func wound(share: float) -> void:
	create_tween().tween_property(_wound, "modulate:a", (1.0 - share) * 1.1, 0.25)


func card(title: String, sub: String) -> void:
	_title.text = title
	_sub.text = sub


# --- the title

## The name written by the wind, and a menu without boxes.
func title(entries: Array[Array], written: bool = false) -> void:
	card("", "")
	menu(entries, true)
	_name.visible = true
	_name.modulate.a = 1.0
	var look := _name.material as ShaderMaterial
	look.set_shader_parameter("wide", get_viewport().get_visible_rect().size)
	_stop_title()
	var t := create_tween()
	_title_tweens = [t]
	t.tween_method(func(k: float) -> void: look.set_shader_parameter("written", k), 0.0, 1.0, 0.05 if written else 3.4)
	_menu.modulate.a = 0.0
	_motto.modulate.a = 0.0
	_rule.modulate.a = 0.0
	var u := create_tween()
	_title_tweens.append(u)
	u.tween_interval(0.9 if written else 1.5)
	u.tween_property(_rule, "modulate:a", 1.0, 1.0)
	u.parallel().tween_property(_motto, "modulate:a", 1.0, 1.4)
	u.parallel().tween_property(_menu, "modulate:a", 1.0, 1.4)
	_grit.emitting = true
	_grit.position = Vector2(-40.0, 150.0)
	_grit.emission_rect_extents = Vector2(4.0, 90.0)


func _stop_title() -> void:
	for t: Tween in _title_tweens:
		t.kill()
	_title_tweens.clear()


func _leave_title() -> void:
	_stop_title()
	_name.visible = false
	_grit.emitting = false
	_menu.modulate.a = 1.0
	_motto.modulate.a = 0.0
	_rule.modulate.a = 0.0


func _make_title() -> void:
	_label(_name, 82, 0.0, 74.0)
	_name.anchor_left = 0.0
	_name.anchor_right = 1.0
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	var wide := FontVariation.new()
	wide.base_font = _theme.default_font
	wide.spacing_glyph = 13
	_name.add_theme_font_override(&"font", wide)
	_name.add_theme_constant_override(&"outline_size", 0)
	_name.text = "BEFORE THE WIND"
	_name.visible = false
	var look := ShaderMaterial.new()
	look.shader = load("res://src/title.gdshader")
	look.set_shader_parameter("grain", Camp3D.grain)
	_name.material = look
	_rule.texture = _thread()
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rule.anchor_left = 0.5
	_rule.anchor_right = 0.5
	_rule.offset_left = -260.0
	_rule.offset_right = 260.0
	_rule.offset_top = 192.0
	_rule.offset_bottom = 194.0
	_rule.modulate.a = 0.0
	add_child(_rule)
	_label(_motto, 25, 0.0, 206.0)
	_motto.text = "Read the tracks, before the wind takes them."
	_motto.modulate = Color(1.0, 0.90, 0.78, 0.0)
	_grit.amount = 90
	_grit.lifetime = 3.6
	_grit.emitting = false
	_grit.preprocess = 0.0
	_grit.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_grit.direction = Vector2(1, 0)
	_grit.spread = 7.0
	_grit.gravity = Vector2(30, 4)
	_grit.initial_velocity_min = 260.0
	_grit.initial_velocity_max = 620.0
	_grit.scale_amount_min = 1.0
	_grit.scale_amount_max = 2.6
	_grit.color = Color(1.0, 0.78, 0.45, 0.6)
	add_child(_grit)


func _thread() -> Texture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(GOLD, 0.0), Color(GOLD, 0.9), Color(GOLD, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = ramp
	t.height = 2
	t.width = 256
	return t


# --- menus

func menu(entries: Array[Array], bare: bool = false) -> void:
	if not bare:
		_leave_title()
	_menu.add_theme_constant_override(&"separation", 4 if bare else 14)
	for old: Node in _menu.get_children():
		_menu.remove_child(old)
		old.queue_free()
	for e: Array in entries:
		var b := Button.new()
		_dress(b, e[1], Vector2(320, 62 if bare else 76), 30 if bare else 28)
		if bare:
			_undress(b, e == entries[0])
		b.pressed.connect(func() -> void: picked.emit(e[0]))
		_menu.add_child(b)
	_menu.visible = not entries.is_empty()


func is_menu_open() -> bool:
	return _menu.visible


func play_mode(on: bool) -> void:
	controls.visible = on
	_pause.visible = on


func _toggle_pause() -> void:
	if get_tree().paused:
		close_pause()
		return
	controls.release()
	get_tree().paused = true
	_fade.color.a = 0.55
	card("Paused", "")
	menu([[&"resume", "Resume"], [&"again", "Start over"], [&"title", "Title screen"]])


func close_pause() -> void:
	get_tree().paused = false
	_fade.color.a = 0.0
	card("", "")
	menu([])


# --- reading

func open_reading(title: String) -> void:
	_head_title.text = title
	_head_title.visible = true
	_head_sub.text = "What happened here?"
	_head.visible = true
	_head.modulate.a = 0.0
	create_tween().tween_property(_head, "modulate:a", 1.0, 0.5)


## Points a note at a spot of the picture. Notes keep apart and inside the screen.
func add_clue(at: Vector2, text: String) -> void:
	var clue := Clue.new(_theme, text, at)
	add_child(clue)
	move_child(clue, _row.get_index())
	_clues.append(clue)
	var wide := clue.get_viewport_rect().size.x
	var order := _clues.duplicate()
	order.sort_custom(func(a: Clue, b: Clue) -> bool: return a.target.x < b.target.x)
	var low := 0.0
	for c: Clue in order:
		low = maxf(low, c.target.y)
	var edge := 24.0
	for i: int in order.size():
		var c: Clue = order[i]
		var room := 0.0
		for k: int in range(i, order.size()):
			room += order[k].size.x + 16.0
		c.place(Vector2(clampf(c.target.x - c.size.x * 0.5, edge, maxf(edge, wide - 24.0 - room + 16.0)), low + 62.0))
		edge = c.position.x + c.size.x + 16.0


## A question with buttons under it, on the plaque of the tracks.
func ask(title: String, more: String, options: Array) -> void:
	open_reading(title)
	_head_sub.text = more
	offer(options)


func is_on_choice(at: Vector2) -> bool:
	return choices.any(func(b: Button) -> bool: return b.visible and b.get_global_rect().has_point(at))


## The button that leaves the opening out.
func skip(on: bool) -> void:
	_leave.visible = on


func offer(options: Array) -> void:
	for i: int in options.size():
		choices[i].text = options[i]
		choices[i].visible = true
		choices[i].disabled = false
		choices[i].modulate.a = 0.0
		create_tween().tween_property(choices[i], "modulate:a", 1.0, 0.35).set_delay(0.12 * i)


func refuse(which: int, why: String) -> void:
	choices[which].disabled = true
	_head_sub.text = why


func answer(truth: String) -> void:
	for b: Button in choices:
		b.visible = false
	for c: Clue in _clues:
		c.queue_free()
	_clues.clear()
	_head_title.visible = false
	_head_sub.text = truth


func close_reading() -> void:
	for b: Button in choices:
		b.visible = false
	for c: Clue in _clues:
		c.queue_free()
	_clues.clear()
	_head.visible = false


# --- making it

func _full(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)


func _label(label: Label, size: int, down: float, at: float) -> void:
	_letters(label, size)
	label.anchor_left = 0.12
	label.anchor_right = 0.88
	label.anchor_top = down
	label.anchor_bottom = down
	label.offset_top = at
	label.offset_bottom = at + size * 1.5
	add_child(label)


func _letters(label: Label, size: int) -> void:
	label.theme = _theme
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_constant_override(&"outline_size", 7)
	label.add_theme_color_override(&"font_outline_color", Color(INK, 0.7))


func _make_hint() -> void:
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override(&"panel", plaque(30, 0.72, Vector4(16, 9, 28, 9)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	_hint_icon.custom_minimum_size = Vector2(46, 46)
	_hint_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters(_hint_text, 24)
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint_text.add_theme_constant_override(&"outline_size", 0)
	_hint_text.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.86))
	row.add_child(_hint_icon)
	row.add_child(_hint_text)
	_hint.add_child(row)
	_hint.modulate.a = 0.0
	add_child(_hint)


func _make_reading() -> void:
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_head.anchor_left = 0.17
	_head.anchor_right = 0.83
	_head.offset_left = 0.0
	_head.offset_right = 0.0
	_head.offset_top = 34.0
	_head.add_theme_stylebox_override(&"panel", plaque(20, 0.62, Vector4(30, 12, 30, 14)))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 2)
	_letters(_head_title, 40)
	_head_title.add_theme_color_override(&"font_color", GOLD)
	_letters(_head_sub, 25)
	column.add_child(_head_title)
	column.add_child(_head_sub)
	_head.add_child(column)
	_head.visible = false
	add_child(_head)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 18)
	_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_row.offset_top = -126.0
	_row.offset_bottom = -34.0
	add_child(_row)
	for i: int in 3:
		var b := Button.new()
		_dress(b, "", Vector2(376, 92), 22)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.visible = false
		b.pressed.connect(func() -> void: chosen.emit(i))
		_row.add_child(b)
		choices.append(b)


static func plaque(corner: int, solid: float, inside: Vector4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(INK, solid)
	box.border_color = Color(GOLD, 0.42)
	box.set_border_width_all(1)
	box.set_corner_radius_all(corner)
	box.shadow_color = Color(0, 0, 0, 0.28)
	box.shadow_size = 10
	box.content_margin_left = inside.x
	box.content_margin_top = inside.y
	box.content_margin_right = inside.z
	box.content_margin_bottom = inside.w
	return box


func _dress(b: Button, text: String, size: Vector2, letters: int) -> void:
	b.theme = _theme
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", letters)
	b.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.86))
	b.add_theme_color_override(&"font_disabled_color", Color(1, 1, 1, 0.28))
	for look: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := plaque(16, 0.80 if look != &"disabled" else 0.35, Vector4(16, 6, 16, 6))
		box.set_border_width_all(2)
		box.border_color = Color(GOLD, 0.62 if look != &"disabled" else 0.12)
		if look == &"pressed":
			box.bg_color = Color(0.45, 0.22, 0.12, 0.92)
		b.add_theme_stylebox_override(look, box)


## A line of the title's menu: letters over a soft shade; the first one shines.
func _undress(b: Button, first: bool) -> void:
	for look: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxTexture.new()
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var ink := Color(0.62, 0.27, 0.10, 0.62) if look == &"pressed" or (first and look != &"disabled") else Color(INK, 0.50)
		ramp.colors = PackedColorArray([Color(ink, 0.0), ink, Color(ink, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = ramp
		t.height = 4
		box.texture = t
		b.add_theme_stylebox_override(look, box)
	b.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.76) if first else Color(1.0, 0.95, 0.88, 0.88))
	b.add_theme_constant_override(&"outline_size", 5)
	b.add_theme_color_override(&"font_outline_color", Color(INK, 0.55))


func _strip() -> Texture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(INK, 0.0), Color(INK, 0.62)])
	var t := GradientTexture2D.new()
	t.gradient = ramp
	t.width = 8
	t.fill_to = Vector2(0, 1)
	return t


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
