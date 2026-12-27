class_name Backdrop
extends Node2D
## Sky, far dunes and drifting sand behind the play. mood turns dawn into storm.

## Parallax scale, base height, wave height, seed, colour at dawn, colour in the storm.
const LAYERS: Array[Array] = [
	[0.06, 470.0, 46.0, 1.0, Color("c98a6c"), Color("8a3a34")],
	[0.14, 505.0, 58.0, 4.0, Color("a0606a"), Color("6a2830")],
	[0.28, 550.0, 66.0, 7.0, Color("6a4160"), Color("45182a")],
	[0.5, 610.0, 60.0, 11.0, Color("3a2546"), Color("280f20")],
]
## The same dunes under the moon, calm and near the danger.
const NIGHT: Array[Array] = [
	[Color("5b7393"), Color("6d5b8c")], [Color("3d4f74"), Color("4b3c6b")],
	[Color("26304f"), Color("30264c")], [Color("161b33"), Color("1c1631")],
]
## And at the bottom of the well, where the only moon is the well's own mouth.
const DEEP: Array[Color] = [Color("3d7478"), Color("28545d"), Color("17363f"), Color("0d2028")]
const REPEAT := 2400.0

var mood: float = 0.0:
	set(value):
		if is_equal_approx(value, mood):
			return
		mood = clampf(value, 0.0, 1.0)
		_apply()

## 1 is a moonlit night. Set it before play begins.
var night: float = 0.0:
	set(value):
		night = value
		_apply()

## 1 turns the night into the bottom of a well.
var deep: float = 0.0:
	set(value):
		deep = value
		_apply()

var _dunes: Array[Polygon2D] = []

@onready var _sky: ColorRect = %Sky


func _ready() -> void:
	for layer: Array in LAYERS:
		var parallax := Parallax2D.new()
		parallax.scroll_scale = Vector2(layer[0], layer[0] * 0.35)
		parallax.repeat_size = Vector2(REPEAT, 0)
		parallax.repeat_times = 3
		parallax.z_index = -50 + int(layer[0] * 40.0)
		add_child(parallax)
		var dune := Polygon2D.new()
		dune.color = Color.WHITE
		dune.polygon = _dune(layer[1], layer[2], layer[3])
		parallax.add_child(dune)
		_dunes.append(dune)
	_apply()


func _dune(base: float, wave: float, seed_by: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i: int in 101:
		var turn := i / 100.0 * TAU
		# Whole waves only, so the end meets the start; the sharp crest is a dune's.
		var crest := 1.0 - absf(sin(turn * 1.5 + seed_by)) * 1.3
		line.append(Vector2(i / 100.0 * REPEAT, base - wave * (crest + 0.55 * sin(turn * 2.0 + seed_by * 1.7) + 0.2 * sin(turn * 7.0 + seed_by))))
	line.append(Vector2(REPEAT, 1600))
	line.append(Vector2(0, 1600))
	return line


func _apply() -> void:
	if _sky == null:
		return
	(_sky.material as ShaderMaterial).set_shader_parameter(&"mood", mood)
	(_sky.material as ShaderMaterial).set_shader_parameter(&"night", night)
	(_sky.material as ShaderMaterial).set_shader_parameter(&"deep", deep)
	for i: int in _dunes.size():
		# self_modulate, not color: color rebuilds the polygon, which WebGL rejects.
		_dunes[i].self_modulate = (LAYERS[i][4] as Color).lerp(LAYERS[i][5], mood).lerp((NIGHT[i][0] as Color).lerp(NIGHT[i][1], mood).lerp(DEEP[i], deep), night)
