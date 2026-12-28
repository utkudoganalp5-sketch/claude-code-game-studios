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
## How wide the painted pictures are.
const PIXELS := 4096.0
## Under the sand, where the light has no colour left: calm and in the storm.
const BURIED: Array[Array] = [
	[Color("a89885"), Color("a0603f")], [Color("83766a"), Color("7a4430")],
	[Color("584f4a"), Color("50302a")], [Color("332d2d"), Color("2e1d1d")],
]
## In the palace the light is cold and comes off the glass; near the danger it turns to dusk.
const PALACE: Array[Array] = [
	[Color("8fa3b8"), Color("8c6f96")], [Color("65748f"), Color("664a74")],
	[Color("3f4863"), Color("40294f")], [Color("232840"), Color("251731")],
]
## The light on the crests and the air at their feet: dawn, storm, night, well, buried, buried storm,
## palace, palace dusk.
const LAMPS: Array[Color] = [Color("ffcf8f"), Color("ff8a55"), Color("a9c6ee"), Color("7fd2c6"), Color("f3e3c6"), Color("ffb07a"), Color("cfe2f2"), Color("e2a8c8")]
const AIR: Array[Color] = [Color("e0a07a"), Color("a5493a"), Color("6d86ac"), Color("356a6c"), Color("b8a78f"), Color("a96544"), Color("8ea4bc"), Color("806088")]
## Where the picture of the nearest grass ends.
const NEAR_END := 795.0
const PICTURES := "res://assets/art/land/%s_%d.png"
## Where a painted layer's own zero lies, and how tall it is.
const PICTURE_ZERO := 235.0 * REPEAT / 2048.0
const PICTURE_SIZE := Vector2(REPEAT, 512.0 * REPEAT / 2048.0)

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

## 1 is the city under the desert.
var buried: float = 0.0:
	set(value):
		buried = value
		_apply()

## 1 is the palace of mirrors.
var palace: float = 0.0:
	set(value):
		palace = value
		_apply()

var _dunes: Array[Sprite2D] = []
var _feet: Array[Polygon2D] = []
var _near: Sprite2D
var _drawn: String = ""

@onready var _sky: ColorRect = %Sky


func _ready() -> void:
	for layer: Array in LAYERS:
		var parallax := _layer(Vector2(layer[0], layer[0] * 0.35), -50 + int(layer[0] * 40.0))
		var dune := Sprite2D.new()
		dune.centered = false
		dune.scale = Vector2((REPEAT + 1.0) / PIXELS, REPEAT / PIXELS)
		dune.position.y = layer[1] - PICTURE_ZERO
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://assets/shaders/land.gdshader")
		dune.material = paint
		parallax.add_child(dune)
		_dunes.append(dune)
		var foot := Polygon2D.new() # what lies below the picture
		var top := dune.position.y + PICTURE_SIZE.y - 1.0
		foot.polygon = [Vector2(0, top), Vector2(REPEAT, top), Vector2(REPEAT, top + 1100.0), Vector2(0, top + 1100.0)]
		parallax.add_child(foot)
		_feet.append(foot)
	var close := _layer(Vector2(1.45, 1.0), 40)
	_near = Sprite2D.new()
	_near.texture = preload("res://assets/art/land/near.png")
	_near.centered = false
	_near.scale = Vector2((REPEAT + 2.0) / PIXELS, 0.31) # a hair wider, so no seam shows
	_near.position.y = NEAR_END - 512.0 * 0.62
	close.add_child(_near)
	var below := Polygon2D.new() # a tall screen sees past the picture's end
	below.color = Color.BLACK
	below.polygon = [Vector2(0, NEAR_END), Vector2(REPEAT, NEAR_END), Vector2(REPEAT, NEAR_END + 900.0), Vector2(0, NEAR_END + 900.0)]
	below.self_modulate.a = 0.92
	close.add_child(below)
	_apply()


func _layer(pace: Vector2, z: int) -> Parallax2D:
	var parallax := Parallax2D.new()
	parallax.scroll_scale = pace
	parallax.repeat_size = Vector2(REPEAT, 0)
	parallax.repeat_times = 3
	parallax.z_index = z
	add_child(parallax)
	return parallax


## One of the eight palettes' colours, mixed for this time and place.
func _mix(of: Array[Color]) -> Color:
	return of[0].lerp(of[1], mood).lerp(of[2].lerp(of[3], deep), night).lerp(of[4].lerp(of[5], mood), buried).lerp(of[6].lerp(of[7], mood), palace)


## The light on edges, for figures and scenery alike.
func rim() -> Color:
	return _mix([Color("ffb870"), Color("ff7a4a"), Color("8fb4e8"), Color("78d6cc"), Color("f6dfb8"), Color("ff9c62"), Color("c4dcf2"), Color("eca6c6")])


func _apply() -> void:
	if _sky == null:
		return
	var sky := _sky.material as ShaderMaterial
	sky.set_shader_parameter(&"mood", mood)
	sky.set_shader_parameter(&"night", night)
	sky.set_shader_parameter(&"deep", deep)
	sky.set_shader_parameter(&"buried", buried)
	sky.set_shader_parameter(&"palace", palace)
	var pictures := "palace" if palace > 0.5 else "city" if buried > 0.5 else "desert"
	var sun := Vector2(0.24, 0.55).lerp(Vector2(0.72, 0.2).lerp(Vector2(0.5, 0.13), deep), night)
	var way := Vector2(-0.88, -0.47).lerp(Vector2(0.6, -0.8).lerp(Vector2(-0.2, -0.98), deep), night).lerp(Vector2(-0.55, -0.83), buried).lerp(Vector2(0.62, -0.78), palace).normalized()
	SilhouetteRig.sun = way
	RenderingServer.global_shader_parameter_set(&"sun_at", sun)
	RenderingServer.global_shader_parameter_set(&"sun_way", way)
	RenderingServer.global_shader_parameter_set(&"sky_light", _mix([Color("a8788c"), Color("83404a"), Color("4a69a0"), Color("2a6a70"), Color("8d8072"), Color("80503e"), Color("7d9cc0"), Color("7a5a90")]))
	var air := _mix(AIR)
	var lamp := _mix(LAMPS)
	RenderingServer.global_shader_parameter_set(&"rim_light", rim())
	RenderingServer.global_shader_parameter_set(&"air", air)
	for i: int in _dunes.size():
		if pictures != _drawn:
			_dunes[i].texture = load(PICTURES % [pictures, i])
		var body := (LAYERS[i][4] as Color).lerp(LAYERS[i][5], mood).lerp((NIGHT[i][0] as Color).lerp(NIGHT[i][1], mood).lerp(DEEP[i], deep), night).lerp((BURIED[i][0] as Color).lerp(BURIED[i][1], mood), buried).lerp((PALACE[i][0] as Color).lerp(PALACE[i][1], mood), palace)
		var thick := 0.85 - i * 0.17
		var paint := _dunes[i].material as ShaderMaterial
		paint.set_shader_parameter(&"body", body)
		paint.set_shader_parameter(&"lamp", Color(lamp * (0.55 - i * 0.1), 1.0))
		paint.set_shader_parameter(&"mist", Color(air.lerp(body, i * 0.22), thick))
		# self_modulate, not color: color rebuilds the polygon, which WebGL rejects.
		_feet[i].self_modulate = (body * 0.89).lerp(air.lerp(body, i * 0.22), thick)
		_feet[i].self_modulate.a = 1.0
	_drawn = pictures
	_near.self_modulate.a = 0.92 * (1.0 - palace) # nothing grows in there
