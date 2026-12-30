class_name Clue
extends PanelContainer
## A note on the ground: a small plaque with a thread to the mark it speaks of.

var target: Vector2
var _grow: float = 0.0


func _init(look: Theme, text: String, at: Vector2) -> void:
	theme = look
	target = at
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", Screen.plaque(12, 0.78, Vector4(16, 8, 16, 9)))
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 21)
	label.add_theme_color_override(&"font_color", Color(1.0, 0.90, 0.72))
	if text.length() > 24: # two short lines read better than a long one
		var words := text.split(" ")
		var first := ""
		while first.length() < text.length() * 0.45:
			first += words[0] + " "
			words.remove_at(0)
		label.text = first.strip_edges() + "\n" + " ".join(words)
	add_child(label)


func _ready() -> void:
	reset_size()
	size = get_combined_minimum_size()
	modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.4)
	t.tween_method(func(k: float) -> void:
		_grow = k
		queue_redraw(), 0.0, 1.0, 0.5)


func place(at: Vector2) -> void:
	position = at
	queue_redraw()


func _draw() -> void:
	var from := Vector2(clampf(target.x - position.x, 18.0, size.x - 18.0), -1.0)
	var to := target - position
	var gold := Screen.GOLD
	draw_line(from, from.lerp(to, _grow), Color(gold, 0.7), 1.8, true)
	draw_circle(to, 4.0 * _grow, gold)
	draw_arc(to, 10.0 * _grow, 0, TAU, 28, Color(gold, 0.55), 1.5, true)
