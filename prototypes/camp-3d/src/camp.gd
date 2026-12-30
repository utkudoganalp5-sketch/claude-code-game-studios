class_name Camp3D
extends Node3D
## PROTOTYPE - NOT FOR PRODUCTION. The camp in real 3D: light, sand that keeps tracks, wind and fire.
## Drag to walk (far = run), arrow keys and shift. The button turns the camera round.

const SUN := Vector3(-0.42, 0.36, -0.83)
const SKY_SUN := Vector3(-0.235, 0.12, -0.965)
const FIRE := Vector3(4.6, 0.0, -0.95)
const FIELD := Rect2(-12.0, -0.8, 40.0, 1.6)
const PIXELS := Vector2i(4096, 164)

## The tour the demo plays by itself: stick, where it ends (or seconds, when standing), orbit, nearness.
const TOUR: Array[Vector4] = [
	Vector4(0.0, 2.0, 0.0, 0.0), Vector4(0.5, 3.4, 0.0, 0.25), Vector4(0.0, 5.0, 0.65, 1.0), Vector4(0.5, 6.6, -0.7, 0.95),
	Vector4(0.0, 2.5, -0.95, 1.0), Vector4(1.0, 11.4, 0.0, 0.1), Vector4(0.0, 2.5, 0.0, 0.0), Vector4(-0.5, 7.4, 0.8, 0.9),
	Vector4(-1.0, -1.0, 0.0, 0.2)]

static var grain: NoiseTexture2D
var _prints := Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RF)
var _shown: ImageTexture
var _glow := OmniLight3D.new()
var _clock := 0.0
var _orbit := 0.0
var _orbit_goal := 0.0
var _near := 0.0
var _near_goal := 0.0
var _look := Vector3(-1.0, 0.0, 0.0)
var _from := -1.0
var _drag := 0.0
var _step := -1 ## where the tour is; -1 while a player plays
var _crackle: AudioStreamPlayer
var _stood := 0.0
var _play: Button
var _flag := MeshInstance3D.new()
@onready var _hero: Hero3D = $Hero
@onready var _camera: Camera3D = $Camera


static func painted(rough: float, bump: float, scale_: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic_specular = 0.3
	if bump > 0.0:
		m.normal_enabled = true
		m.normal_scale = bump
		m.normal_texture = noise(true)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale_
	return m


static func noise(as_normal: bool) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.as_normal_map = as_normal
	t.bump_strength = 14.0
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 6
	t.noise = n
	return t


func _ready() -> void:
	grain = noise(false)
	_dress()
	_light()
	_fire()
	_air()
	for i: int in range(0, 26): # Eli's tracks lead away east
		if i % 13 != 7:
			_press(Vector3(-0.3 + i * 0.40, 0.0, 0.42 + (0.07 if i % 2 else -0.07) + 0.08 * sin(i * 0.5)), 1.0, 0.75)
	_shown.update(_prints)
	_hero.stepped.connect(func(at: Vector3, _left: bool, hard: float) -> void:
		_press(at, _hero.facing, 0.8 + 0.2 * hard)
		_shown.update(_prints)
		_puff(at, hard))
	_hero.position.x = -1.0
	if "film" in OS.get_cmdline_user_args():
		_film(int(OS.get_cmdline_user_args()[1]))
	else:
		_buttons()
		_sound("res://audio/wind.ogg", -8.0)
		_crackle = _sound("res://audio/fire.ogg", -14.0)


func _sway(amount: float, from: float, through: float, weave: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/sway.gdshader")
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("from_height", from)
	m.set_shader_parameter("through", through)
	m.set_shader_parameter("weave", weave)
	return m


func _dress() -> void:
	_prints.fill(Color(0.5, 0, 0))
	_shown = ImageTexture.create_from_image(_prints)
	var sand := ShaderMaterial.new()
	sand.shader = load("res://src/sand.gdshader")
	sand.set_shader_parameter("grain", grain)
	sand.set_shader_parameter("prints", _shown)
	sand.set_shader_parameter("field", Vector4(FIELD.position.x, FIELD.position.y, FIELD.size.x, FIELD.size.y))
	var stone := painted(0.92, 1.3, 0.55)
	var looks: Dictionary[String, Material] = {
		"Sand": sand, "Fabric": _sway(0.010, 0.4, 0.55, 0.25), "Fabric2": _sway(0.0, 0.0, 0.1, 0.25), "Stone": stone, "FarStone": painted(0.95, 1.0, 0.12),
		"Rocks": stone, "Goods": painted(0.75, 0.6, 1.3), "Logs": painted(0.95, 1.2, 2.0), "Wood": painted(0.8, 0.8, 1.6), "Rope": painted(0.9, 0.0),
		"Trunk": painted(0.9, 1.0, 1.2), "Leaves": _sway(0.012, 2.5, 0.7, 0.0), "Grass": _sway(0.12, 0.0, 0.6, 0.0)}
	for part: MeshInstance3D in $World.find_children("*", "MeshInstance3D", true, false):
		part.material_override = looks[String(part.name)]
		if part.name in ["Sand", "FarStone"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: MeshInstance3D in _hero.find_children("*", "MeshInstance3D", true, false):
		if not part is Scarf:
			var m := painted(0.8, 0.0)
			m.rim_enabled = true
			m.rim = 1.0
			m.rim_tint = 0.35
			part.material_override = m
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(1.5, 0.5)
	cloth.subdivide_width = 24
	cloth.subdivide_depth = 6
	cloth.orientation = PlaneMesh.FACE_Z
	_flag.mesh = cloth
	_flag.position = Vector3(0.63 - 0.76, 3.8, -3.6)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode cull_disabled; void vertex(){ float k=1.0-UV.x; VERTEX.y=VERTEX.y*(1.0-0.75*k)-0.16*k*k; VERTEX.z+=k*0.24*sin(TIME*5.0-k*7.0); VERTEX.y+=k*0.07*sin(TIME*4.1-k*5.0); } void fragment(){ ALBEDO=vec3(0.50,0.06,0.03); BACKLIGHT=vec3(0.6,0.08,0.03); ROUGHNESS=0.9; }"
	_flag.material_override = m
	add_child(_flag)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(SUN * 10.0, Vector3.ZERO)
	sun.light_color = Color(1.0, 0.77, 0.50)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.look_at_from_position(Vector3(5, 5, 9), Vector3.ZERO)
	fill.light_color = Color(0.66, 0.60, 0.92)
	fill.light_energy = 0.6
	fill.light_specular = 0.0
	var e := Environment.new()
	var sky := Sky.new()
	var look := ShaderMaterial.new()
	look.shader = load("res://src/sky.gdshader")
	look.set_shader_parameter("sun_dir", SKY_SUN)
	sky.sky_material = look
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.50, 0.46, 0.62)
	e.ambient_light_energy = 0.8
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.tonemap_white = 5.0
	e.fog_enabled = true
	e.fog_light_color = Color(0.86, 0.50, 0.36)
	e.fog_density = 0.0085
	e.fog_sun_scatter = 0.10
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.05
	e.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var lamp := OmniLight3D.new() # a lamp left burning in the tent
	lamp.position = Vector3(-1.9, 1.2, -2.7)
	lamp.light_color = Color(1.0, 0.55, 0.22)
	lamp.light_energy = 1.7
	lamp.omni_range = 3.6
	add_child(lamp)


func _soft(color: Color, add: bool) -> StandardMaterial3D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = ramp
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	return m


func _specks(count: int, life: float, size: float, look: Material) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.preprocess = life
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = look
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = fade
	return p


func _fire() -> void:
	for i: int in 3:
		var flame := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.55, 0.62) * (1.0 - i * 0.18)
		quad.center_offset = Vector3(0, quad.size.y * 0.5, 0)
		flame.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = load("res://src/flame.gdshader")
		m.set_shader_parameter("grain", grain)
		flame.material_override = m
		flame.position = FIRE + Vector3((i - 1) * 0.13, 0.07, 0.05 * i)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
	_glow.position = FIRE + Vector3(0, 0.45, 0.25)
	_glow.light_color = Color(1.0, 0.45, 0.14)
	_glow.omni_range = 4.2
	add_child(_glow)
	var smoke := _specks(26, 6.0, 0.55, _soft(Color(0.42, 0.30, 0.33, 0.13), false))
	smoke.position = FIRE + Vector3(0, 0.5, 0)
	smoke.direction = Vector3(-0.35, 1, 0)
	smoke.spread = 7.0
	smoke.gravity = Vector3(-0.09, 0.03, 0)
	smoke.initial_velocity_min = 0.45
	smoke.initial_velocity_max = 0.65
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 3.4))
	smoke.scale_amount_curve = grow
	add_child(smoke)
	var sparks := _specks(16, 2.4, 0.028, _soft(Color(3.0, 1.2, 0.3), true))
	sparks.position = FIRE + Vector3(0, 0.25, 0)
	sparks.direction = Vector3(-0.2, 1, 0)
	sparks.spread = 22.0
	sparks.gravity = Vector3(-0.25, 0.1, 0)
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 1.0
	add_child(sparks)


func _air() -> void:
	var dust := _specks(150, 9.0, 0.022, _soft(Color(1.0, 0.72, 0.42, 0.55), true))
	dust.position = Vector3(3, 2.0, -1)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(15, 2.2, 4)
	dust.direction = Vector3(-1, 0.1, 0)
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.2
	dust.initial_velocity_max = 0.7
	add_child(dust)
	var veil := _specks(16, 7.0, 3.2, _soft(Color(0.95, 0.56, 0.33, 0.055), false)) # sand creeping over the ground
	veil.position = Vector3(4, 0.12, -3)
	veil.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	veil.emission_box_extents = Vector3(16, 0.1, 4)
	veil.direction = Vector3(-1, 0, 0)
	veil.gravity = Vector3.ZERO
	veil.spread = 4.0
	veil.initial_velocity_min = 0.7
	veil.initial_velocity_max = 1.5
	add_child(veil)


func _puff(at: Vector3, hard: float) -> void:
	var p := _specks(5 + int(9 * hard), 0.9, 0.16, _soft(Color(0.86, 0.60, 0.40, 0.11 + 0.14 * hard), false))
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = 0.9
	p.position = at + Vector3(0, 0.04, 0)
	p.direction = Vector3(-_hero.facing, 0.8, 0)
	p.spread = 40.0
	p.gravity = Vector3(-0.4, -0.7, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.5 + 0.9 * hard
	add_child(p)
	p.finished.connect(p.queue_free)


## Presses a bare foot into the sand: sole, heel, and the rim it pushes up.
func _press(at: Vector3, way: float, deep: float) -> void:
	var middle := (Vector2(at.x + 0.045 * way, at.z) - FIELD.position) / FIELD.size * Vector2(PIXELS)
	var per := Vector2(PIXELS) / FIELD.size
	for y: int in range(-11, 12):
		for x: int in range(-22, 23):
			var px := Vector2i(int(middle.x) + x, int(middle.y) + y)
			if not Rect2i(Vector2i.ZERO, PIXELS).has_point(px):
				continue
			var d := Vector2(x / per.x * way, y / per.y)
			var wide := 0.046 + 0.012 * smoothstep(-0.02, 0.08, d.x) - 0.012 * exp(-pow((d.x + 0.015) / 0.03, 2.0))
			var r := Vector2(d.x / 0.128, d.y / wide).length()
			var h := -0.30 * deep * (1.0 - smoothstep(0.72, 1.0, r)) + 0.10 * deep * exp(-pow((r - 1.18) / 0.16, 2.0))
			var old := _prints.get_pixelv(px).r
			_prints.set_pixelv(px, Color(clampf(lerpf(old, 0.5 + h, smoothstep(1.65, 1.1, r)), 0.02, 1.0), 0, 0))


func _physics_process(delta: float) -> void:
	_clock += delta
	_glow.light_energy = 2.2 + 0.7 * sin(_clock * 11.0) * sin(_clock * 7.3) + 0.4 * sin(_clock * 23.0)
	var keys := Input.get_axis(&"ui_left", &"ui_right") * (1.0 if Input.is_key_pressed(KEY_SHIFT) else 0.5)
	if "film" not in OS.get_cmdline_user_args():
		if keys != 0.0:
			_tour(-1)
		if _step >= 0:
			_guide(delta)
		else:
			_hero.want = keys if keys != 0.0 else _drag
	if _crackle:
		_crackle.volume_linear = 0.7 * exp(-absf(_hero.position.x - FIRE.x) * 0.4)
	_look.x = lerpf(_look.x, _hero.position.x + 1.1 * _hero.facing * (1.0 - _near), 1.0 - exp(-delta * 1.9))
	_orbit = lerpf(_orbit, _orbit_goal, 1.0 - exp(-delta * 1.1))
	_near = lerpf(_near, _near_goal, 1.0 - exp(-delta * 1.1))
	var away := lerpf(13.6, 5.4, _near)
	var eye := Vector3(sin(_orbit), 0, cos(_orbit)) * away
	_camera.position = Vector3(_look.x, lerpf(1.85, 1.35, _near), 0.0) + eye
	_camera.look_at(Vector3(_look.x, lerpf(2.0, 1.12, _near), 0.0))


func _buttons() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var b := Button.new()
	b.text = "Kamerayı çevir"
	b.add_theme_font_size_override(&"font_size", 24)
	b.position = Vector2(24, 20)
	b.custom_minimum_size = Vector2(210, 60)
	b.focus_mode = Control.FOCUS_NONE
	layer.add_child(b)
	_play = Button.new()
	_play.text = "Tanıtımı oynat"
	_play.add_theme_font_size_override(&"font_size", 24)
	_play.position = Vector2(250, 20)
	_play.custom_minimum_size = Vector2(210, 60)
	_play.focus_mode = Control.FOCUS_NONE
	_play.pressed.connect(_tour.bind(0))
	layer.add_child(_play)
	_tour(0)
	var views: Array[Vector2] = [Vector2(0, 0), Vector2(0, 0.55), Vector2(0.95, 1), Vector2(-0.8, 0.9)]
	var at := [0]
	b.pressed.connect(func() -> void:
		_tour(-1)
		at[0] = (at[0] + 1) % views.size()
		_orbit_goal = views[at[0]].x
		_near_goal = views[at[0]].y)


## Starts the tour at a step, or gives the hero back to the player with -1.
func _tour(step: int) -> void:
	_step = step
	_stood = 0.0
	_play.visible = step < 0


func _guide(delta: float) -> void:
	var now := TOUR[_step]
	_hero.want = now.x
	_orbit_goal = now.z
	_near_goal = now.w
	_stood += delta
	if (now.x == 0.0 and _stood > now.y) or (now.x != 0.0 and (_hero.position.x - now.y) * now.x > 0.0):
		_tour((_step + 1) % TOUR.size())


func _sound(file: String, loud: float) -> AudioStreamPlayer:
	var stream := load(file) as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = loud
	player.autoplay = true
	add_child(player)
	return player


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed and _step >= 0:
			_tour(-1)
			_orbit_goal = 0.0
			_near_goal = 0.0
		_from = event.position.x if event.pressed else -1.0
		_drag = 0.0
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _from >= 0.0:
		var pull: float = (event.position.x - _from) / get_viewport().get_visible_rect().size.x
		_drag = 0.0 if absf(pull) < 0.015 else signf(pull) * (0.5 if absf(pull) < 0.11 else 1.0)


func _wait(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame


## Films one of two scenes: 0 the walk seen from the side, 1 the camera going round.
func _film(scene: int) -> void:
	await _wait(0.8)
	if scene == 1:
		_hero.position.x = 8.6
		_look.x = 8.6
		await _wait(0.3)
	print("ACTION %d" % Engine.get_process_frames())
	if scene == 0:
		await _wait(1.6)
		_hero.want = 0.5
		while _hero.position.x < 3.5:
			await get_tree().physics_frame
		_hero.want = 0.0
		await _wait(0.8)
		_hero.want = 1.0
		while _hero.position.x < 9.4:
			await get_tree().physics_frame
		_hero.want = 0.0
		await _wait(1.0)
	else:
		_hero.want = -0.5
		_near_goal = 1.0
		_orbit_goal = 0.75
		while _hero.position.x > 5.9:
			await get_tree().physics_frame
		_hero.want = 0.0
		_orbit_goal = -0.75
		await _wait(4.0)
	print("CUT %d" % Engine.get_process_frames())
	get_tree().quit()
