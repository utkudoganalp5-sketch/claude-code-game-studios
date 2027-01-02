class_name Camp3D
extends Node3D
## PROTOTYPE - NOT FOR PRODUCTION. One place of the chapter at a time in real 3D: light, sand that keeps
## tracks, wind, fire and the camera. What happens in it is in story.gd and the place_*.gd files.

const SUN := Vector3(-0.42, 0.36, -0.83)
const SKY_SUN := Vector3(-0.235, 0.12, -0.965)
const FIRE := Vector3(4.6, 0.0, -0.95)
const STONE: Texture2D = preload("res://models/stone.png")
const CLOTH: Texture2D = preload("res://models/cloth.png")
const PER_METRE := 51.2

static var grain: NoiseTexture2D
var _field := Rect2(-12.0, -0.8, 40.0, 1.6) ## where the sand keeps prints: x and z
var _prints: Image
var _per: float = PER_METRE
var _sand: ShaderMaterial
var _glow: float = 0.0
var _shown: ImageTexture
var _baked: Array[ShaderMaterial] = []
var _puffs: Array[CPUParticles3D] = []
var _next_puff := 0
## How many points are drawn, sharpest first. A change makes a hitch, so it waits for a black picture.
## The first step only smooths edges less; the last is still clear on a large tablet, and it never goes below.
const SHARP: Array[float] = [4.4e6, 4.4e6, 3.2e6, 2.4e6]
var sharp: int = 0
## The picture may change now: the title, or black between places.
var may_change: bool = true
var _wish: int = 0
var _before: Array[float] = [] ## the frame rate at each step down
var _slow: int = 0
var _good: int = 0
var _too_much: int = -1 ## the sharpest step that was too slow
var _settled: bool = false ## fewer points do not help this device
var _frames := 0
var _since := 0
var _clock := 0.0
var _crackle: AudioStreamPlayer
var _props: Node

## Shown by the story: the frame rate, and what the camera is told.
var rate_text: String = ""
var orbit_goal: float = 0.0
var near_goal: float = 0.0
## How far before the hero the camera looks.
var ahead: float = 1.5
## When set, the camera looks at this spot on the ground instead of the hero.
var reading: float = INF
var course: Course
var place: String = ""
## Everything that belongs to the present place, thrown away with it.
var here: Node3D
var foes: Array[Husk3D] = []
## More figures of sand, or of a memory, beside the one called echo.
var others: Array[Echo3D] = []
var _world: Node3D
var _eras: Array[MeshInstance3D] = []
var _dust_box: CPUParticles3D
var _veil: CPUParticles3D
var _sky: ShaderMaterial
var _air_look: Environment
var _shot_on := false
var _shot := 0.0
var _shot_time := 1.0
var _shot_a: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _shot_b: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _now: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Extra height of the view, for tall enemies.
var rise: float = 0.0
var shake: float = 0.0
var _rise := 0.0
var _orbit := 0.0
var _near := 0.0
var _read := 0.0
var _read_at := 0.0
var _look := Vector2(-2.6, 0.0)
@onready var hero: Hero3D = $Hero
@onready var echo: Echo3D = $Echo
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
	_light()
	_air()
	for body: Figure3D in [hero, echo]:
		body.dress(grain)
	echo.hero = hero
	hero.stepped.connect(func(at: Vector3, _left: bool, hard: float) -> void:
		if absf(hero.position.y) < 0.05:
			press(at, hero.facing, 0.8 + 0.2 * hard)
			show_prints()
		puff(at, hard))
	echo.stepped.connect(func(at: Vector3, _left: bool, hard: float) -> void: puff(at, hard))
	hero.dusted.connect(puff)
	var file := ConfigFile.new()
	if file.load("user://look.cfg") == OK:
		_wish = clampi(int(file.get_value("look", "clear", 0)), 0, SHARP.size() - 1)
		sharp = _wish
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(Story.new(self))


## Puts another place round the hero.
func load_place(what: String, shafts: Array, at_night: bool = false, in_well: bool = false, page: float = INF, fine: float = 1.0) -> void:
	if _world:
		_world.free()
		here.free()
	foes.clear()
	others.clear()
	hero.foes = foes
	hero.things.clear()
	_baked.clear()
	place = what
	course = Course.new("res://models/%s.json" % what)
	course.night = at_night
	_sky.set_shader_parameter("mouth", 1.0 if in_well else 0.0)
	_sky.set_shader_parameter("moon_dir", Vector3(-0.20, 0.215, -0.955) if in_well else Vector3(-0.30, 0.235, -0.925))
	RenderingServer.global_shader_parameter_set("well_deep", 1.0 if in_well else 0.0)
	set_pools([])
	set_night(1.0 if at_night else 0.0)
	hero.course = course
	echo.course = course
	here = Node3D.new()
	add_child(here)
	_world = (load("res://models/%s.glb" % what) as PackedScene).instantiate()
	add_child(_world)
	_field = Rect2(course.first, -0.8, course.last - course.first, 1.6)
	_per = PER_METRE * fine
	if page != INF: # finer sand, to write on
		_field = Rect2(page - 6.5, -0.8, 11.0, 1.6)
		_per = PER_METRE * 3.0
	_dress()
	_birds(course.first + 20.0)
	_shafts(shafts)
	var at_camp := what == "camp"
	if at_camp:
		_fire()
		_life()
	tell_all("lamp", 1.0 if at_camp else 0.0)
	for body: Figure3D in [hero, echo]:
		body.skin.set_shader_parameter("lamp", 1.0 if at_camp else 0.0)


## How much it is night: 0 day, 1 night, and all that lies between.
func set_night(k: float) -> void:
	RenderingServer.global_shader_parameter_set("night", k)
	_sky.set_shader_parameter("dark", k)
	_air_look.fog_light_color = Color(0.80, 0.52, 0.52).lerp(Color(0.13, 0.19, 0.34), k)
	_air_look.fog_density = lerpf(0.0065, 0.0085, k)
	(_dust_box.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(1.0, 0.72, 0.42, 0.55).lerp(Color(0.45, 0.65, 1.0, 0.5), k)
	(_veil.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.95, 0.56, 0.33, 0.09).lerp(Color(0.30, 0.42, 0.72, 0.07), k)


## Shows what stands in the memory (1) or now (0), and what is just falling apart.
func set_memory(k: float) -> void:
	for part: MeshInstance3D in _eras:
		var gone := 1.0 - k if String(part.name).begins_with("Then") else k
		part.visible = gone < 1.0
		(part.material_override as ShaderMaterial).set_shader_parameter("gone", gone)


## Another figure of sand, as big as asked. It leaves with the place.
func add_figure(size: float) -> Echo3D:
	var who := Echo3D.new()
	var model := (load("res://models/hero.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * size
	who.add_child(model)
	who.walk_speed = 1.2 * size
	who.run_speed = 3.2 * size
	here.add_child(who)
	who.course = course
	who.hero = hero
	who.dress(grain)
	who.skin.set_shader_parameter("lamp", 0.0)
	who.stepped.connect(func(at: Vector3, _left: bool, hard: float) -> void: puff(at, hard))
	others.append(who)
	return who


## Where light lies by night: [middle, half width, strength] each.
func set_pools(all: Array[Vector3]) -> void:
	course.pools = all
	for i: int in 6:
		var p := all[i] if i < all.size() else Vector3.ZERO
		RenderingServer.global_shader_parameter_set("pool_%d" % i, Vector4(p.x, p.y, p.z, 0.0))


## A Husk of this place, or its giant.
func add_foe(at: Vector2, giant: bool = false, who: Husk3D = null) -> Husk3D:
	var foe: Husk3D = who if who else Giant3D.new() if giant else Husk3D.new()
	var model := (load("res://models/husk.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * (1.95 if giant else 1.08)
	foe.add_child(model)
	here.add_child(foe)
	foe.course = course
	foe.dress(grain)
	foe.skin.set_shader_parameter("lamp", 0.0)
	foe.hero = hero
	foe.start = at
	foe.reset()
	foes.append(foe)
	return foe


## A part from models/props.glb, dressed like the rest of the place.
func prop(what: String, sand: bool = false) -> MeshInstance3D:
	if _props == null:
		_props = Node.new()
		for file: String in ["props", "props_night", "props_well", "props_city"]:
			_props.add_child((load("res://models/%s.glb" % file) as PackedScene).instantiate())
	var part := MeshInstance3D.new()
	part.mesh = (_props.find_child(what, true, false) as MeshInstance3D).mesh
	if sand:
		var m := ShaderMaterial.new()
		m.shader = load("res://src/figure.gdshader")
		m.set_shader_parameter("grain", grain)
		m.set_shader_parameter("sand", Echo3D.SAND)
		part.material_override = m
	else:
		part.material_override = _bake("baked", Vector2(0.7, 0.7), 0.8, 0.5)
	here.add_child(part)
	return part


## A flat shadow under a part, away from the sun.
func shade(part: MeshInstance3D, ground: float, dark: float = 0.6) -> ShaderMaterial:
	var flat := MeshInstance3D.new()
	flat.mesh = part.mesh
	flat.extra_cull_margin = 8.0
	var m := ShaderMaterial.new()
	m.shader = load("res://src/shadow.gdshader")
	m.set_shader_parameter("ground", ground)
	m.set_shader_parameter("dark", dark)
	flat.material_override = m
	part.add_child(flat)
	return m


func tell_all(what: String, value: Variant) -> void:
	for m: ShaderMaterial in _baked:
		m.set_shader_parameter(what, value)


## The drifting shadow: its middle and half its width.
func set_cloud(at: float, half: float) -> void:
	course.cloud = Vector2(at, half)
	tell_all("cloud", course.cloud)


## Takes the camera from wherever it is to a spot, looking at another.
func shot(from: Vector3, to: Vector3, seconds: float) -> void:
	_shot_a = _now.duplicate()
	_shot_b = [from, to]
	if seconds <= 0.0: # a cut: the next shot starts from here
		_now = [from, to]
	_shot = 0.0 if seconds > 0.0 else 1.0
	_shot_time = maxf(seconds, 0.01)
	_shot_on = true


## Gives the camera back to the hero.
func release(seconds: float = 1.0) -> void:
	if not _shot_on:
		return
	_shot_a = _now.duplicate()
	_shot = 0.0
	_shot_time = maxf(seconds, 0.01)
	_shot_on = false


## Sets the view on the hero at once, after a change of place.
func settle() -> void:
	_look = Vector2(hero.position.x + 1.5, maxf(0.0, hero.position.y) * 0.8)
	_shot_on = false
	_shot = 1.0


func show_prints() -> void:
	_shown.update(_prints)


func _bake(look: String, scale_: Vector2 = Vector2(0.45, 0.45), bump: float = 0.8, worn: float = 0.45, cloth: bool = false, through: float = 0.0, amount: float = 0.0, from: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/%s.gdshader" % look)
	for pair: Array in [["grain", grain], ["skin", CLOTH if cloth else STONE], ["skin_scale", scale_], ["bump", bump], ["worn", worn], ["through", through], ["amount", amount], ["from_height", from]]:
		m.set_shader_parameter(pair[0], pair[1])
	_baked.append(m)
	return m


## A material of the place, for things made elsewhere.
func dress_in(look: String) -> ShaderMaterial:
	return _bake(look)


func _tinted(m: ShaderMaterial, tint: Vector3) -> ShaderMaterial:
	m.set_shader_parameter("tint", tint)
	return m


func _dress() -> void:
	_prints = Image.create_empty(int(_field.size.x * _per), roundi(1.6 * _per), false, Image.FORMAT_R8)
	_prints.fill(Color(0.5, 0, 0))
	_shown = ImageTexture.create_from_image(_prints)
	var sand := _bake("sand")
	_sand = sand
	sand.set_shader_parameter("prints", _shown)
	sand.set_shader_parameter("shade", load("res://models/%s_shade.png" % place))
	sand.set_shader_parameter("field", Vector4(_field.position.x, _field.position.y, _field.size.x, _field.size.y))
	sand.set_shader_parameter("laid", course.laid)
	var stone := _tinted(_bake("baked", Vector2(0.42, 0.42), 1.0, 0.6), Vector3(1.32, 1.46, 1.68))
	stone.set_shader_parameter("dusty", 0.85)
	_eras.clear()
	var looks: Dictionary[String, Material] = {
		"Sand": sand, "Stone": stone, "Rocks": stone,
		"Fabric": _bake("baked", Vector2(1.6, 1.6), 0.5, 0.35, true, 0.55, 0.010, 0.4), "Fabric2": _bake("baked", Vector2(2.0, 2.0), 0.6, 0.4, true),
		"FarStone": _tinted(_bake("baked", Vector2(0.10, 0.10), 0.8, 0.4), Vector3(1.15, 1.22, 1.4)),
		"Clay": _tinted(_bake("baked", Vector2(0.42, 0.42), 0.55, 0.25), Vector3(1.6, 1.75, 1.75)), "Mirror": _bake("mirror"),
		"Goods": _tinted(_bake("baked", Vector2(1.1, 1.1), 0.5, 0.35), Vector3(1.5, 1.4, 1.4)),
		"Logs": _bake("baked", Vector2(0.5, 2.6), 0.9, 0.6), "Wood": _tinted(_bake("baked", Vector2(2.6, 0.5), 0.8, 0.5), Vector3(1.4, 1.3, 1.25)),
		"Rope": _bake("baked", Vector2(3.0, 3.0), 0.5, 0.4), "Trunk": _tinted(_bake("baked", Vector2(0.9, 1.5), 1.0, 0.6), Vector3(1.35, 1.25, 1.2)),
		"Leaves": _tinted(_bake("baked", Vector2(1.5, 1.5), 0.3, 0.3, true, 0.7, 0.012, 2.5), Vector3(0.75, 1.75, 0.95)),
		"Grass": _tinted(_bake("baked", Vector2(1.5, 1.5), 0.2, 0.2, true, 0.6, 0.12), Vector3(0.95, 1.2, 0.8))}
	for part: MeshInstance3D in _world.find_children("*", "MeshInstance3D", true, false):
		var called := String(part.name)
		if called.begins_with("Then") or called.begins_with("Now"):
			var like := called.trim_prefix("Then").trim_prefix("Now")
			var m := (looks[like] as ShaderMaterial).duplicate() as ShaderMaterial
			m.shader = load("res://src/era.gdshader")
			if called == "ThenStone": # clay, not the grey of old stone
				m.set_shader_parameter("tint", Vector3(1.75, 1.95, 1.90))
				m.set_shader_parameter("dusty", 0.5)
				m.set_shader_parameter("worn", 0.22)
				m.set_shader_parameter("bump", 0.45)
			part.material_override = m
			_baked.append(m)
			_eras.append(part)
		else:
			part.material_override = looks[called]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _flag_pole() -> void:
	var flag := MeshInstance3D.new()
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(1.5, 0.5)
	cloth.subdivide_width = 24
	cloth.subdivide_depth = 6
	cloth.orientation = PlaneMesh.FACE_Z
	flag.mesh = cloth
	flag.position = Vector3(0.63 - 0.76, 3.8, -3.6)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; void vertex(){ float k=1.0-UV.x; VERTEX.y=VERTEX.y*(1.0-0.75*k)-0.16*k*k; VERTEX.z+=k*0.24*sin(TIME*5.0-k*7.0); VERTEX.y+=k*0.07*sin(TIME*4.1-k*5.0); } void fragment(){ ALBEDO=vec3(0.62,0.075,0.035)*(0.8+0.35*sin(TIME*5.0-(1.0-UV.x)*7.0+1.2)); }"
	flag.material_override = m
	here.add_child(flag)


func _light() -> void:
	var e := Environment.new()
	var sky := Sky.new()
	var look := ShaderMaterial.new()
	look.shader = load("res://src/sky.gdshader")
	look.set_shader_parameter("sun_dir", SKY_SUN)
	look.set_shader_parameter("grain", grain)
	_sky = look
	_air_look = e
	sky.sky_material = look
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.50, 0.46, 0.62)
	e.ambient_light_energy = 0.8
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true
	e.fog_light_color = Color(0.80, 0.52, 0.52)
	e.fog_density = 0.0065
	e.fog_sun_scatter = 0.10
	e.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)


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
		here.add_child(flame)
	var halo := MeshInstance3D.new() # the fire's glow in the air
	var round_ := QuadMesh.new()
	round_.size = Vector2(2.6, 2.6)
	halo.mesh = round_
	var shine := _soft(Color(1.0, 0.38, 0.10, 0.28), true)
	shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = shine
	halo.position = FIRE + Vector3(0, 0.4, 0.3)
	here.add_child(halo)
	var smoke := _specks(12, 6.0, 0.55, _soft(Color(0.42, 0.30, 0.33, 0.20), false))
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
	here.add_child(smoke)
	var sparks := _specks(26, 2.8, 0.034, _soft(Color(3.0, 1.2, 0.3), true))
	sparks.position = FIRE + Vector3(0, 0.25, 0)
	sparks.direction = Vector3(-0.2, 1, 0)
	sparks.spread = 22.0
	sparks.gravity = Vector3(-0.25, 0.1, 0)
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 1.0
	here.add_child(sparks)


func _air() -> void:
	var dust := _specks(45, 9.0, 0.022, _soft(Color(1.0, 0.72, 0.42, 0.55), true))
	dust.position = Vector3(3, 2.0, -1)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(15, 2.2, 4)
	dust.direction = Vector3(-1, 0.1, 0)
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.2
	dust.initial_velocity_max = 0.7
	add_child(dust)
	_dust_box = dust
	var veil := _specks(6, 7.0, 3.2, _soft(Color(0.95, 0.56, 0.33, 0.09), false)) # sand creeping over the ground
	veil.position = Vector3(4, 0.12, -3)
	veil.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	veil.emission_box_extents = Vector3(16, 0.1, 4)
	veil.direction = Vector3(-1, 0, 0)
	veil.gravity = Vector3.ZERO
	veil.spread = 4.0
	veil.initial_velocity_min = 0.7
	veil.initial_velocity_max = 1.5
	add_child(veil)
	_veil = veil


## Small things that move, a draw call each.
func _birds(x: float) -> void:
	var wings := SurfaceTool.new()
	wings.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]: # UV.x: how far out on the wing
		for corner: Array in [[Vector3(0.16, 0, 0), 0.0], [Vector3(-0.14, 0, 0), 0.0], [Vector3(-0.10, 0, 0.62 * side), 1.0]]:
			wings.set_uv(Vector2(corner[1], 0))
			wings.add_vertex(corner[0])
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.mesh = wings.commit()
	flock.instance_count = 11
	for i: int in flock.instance_count:
		flock.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i * 0.9 - 4.0, sin(i * 2.4) * 1.1, cos(i * 1.7) * 2.0)))
	var birds := MultiMeshInstance3D.new()
	birds.multimesh = flock
	birds.material_override = _bake("birds")
	birds.position = Vector3(x, 8.5, -26)
	birds.custom_aabb = AABB(Vector3(-40, -6, -20), Vector3(80, 12, 40))
	here.add_child(birds)


func _life() -> void:
	_flag_pole()
	_pennants(Vector3(0.62, 3.55, -3.55), Vector3(9.1, 4.4, -2.7), 15)
	_pennants(Vector3(-0.35, 2.45, -2.7), Vector3(0.62, 3.55, -3.55), 4)
	for at: Vector3 in [Vector3(-0.15, 1.62, -1.75), Vector3(-3.95, 1.55, -1.75), Vector3(1.95, 0.80, -2.1)]:
		var lamp := MeshInstance3D.new()
		var glass := SphereMesh.new()
		glass.radius = 0.075
		glass.height = 0.20
		glass.radial_segments = 8
		glass.rings = 4
		lamp.mesh = glass
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(1.0, 0.86, 0.5)
		lamp.material_override = hot
		lamp.position = at
		here.add_child(lamp)
		_halo(at, 1.15, Color(1.0, 0.55, 0.16, 0.42))


func _shafts(spots: Array) -> void:
	var ray := QuadMesh.new()
	ray.size = Vector2(1.0, 9.0)
	for i: int in spots.size():
		var shaft := MeshInstance3D.new()
		shaft.mesh = ray
		var m := _bake("shaft")
		m.set_shader_parameter("beat", i * 1.7)
		shaft.material_override = m
		shaft.position = Vector3(spots[i], 2.6, -3.4 - 0.5 * (i % 2))
		shaft.rotation.z = -0.62
		shaft.scale.x = 0.8 + 0.35 * (i % 3)
		here.add_child(shaft)


func _halo(at: Vector3, size: float, color: Color) -> void:
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	halo.mesh = quad
	var shine := _soft(color, true)
	shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = shine
	halo.position = at + Vector3(0, 0, 0.12)
	here.add_child(halo)


## Coloured cloths on a line between two points; they hang and flutter.
func _pennants(from: Vector3, to: Vector3, count: int) -> void:
	var dyes: Array[Color] = [Color("20b5a6"), Color("f2b33d"), Color("d8433b"), Color("5a62d6"), Color("f0e2c0")]
	var cloths := SurfaceTool.new()
	cloths.begin(Mesh.PRIMITIVE_TRIANGLES)
	var on := func(k: float) -> Vector3: return from.lerp(to, k) - Vector3(0, k * (1.0 - k) * from.distance_to(to) * 0.42, 0)
	for i: int in count * 2: # the line itself
		var a: Vector3 = on.call(i / (count * 2.0))
		var b: Vector3 = on.call((i + 1) / (count * 2.0))
		for corner: Vector3 in [a, b, b - Vector3(0, 0.02, 0), a, b - Vector3(0, 0.02, 0), a - Vector3(0, 0.02, 0)]:
			cloths.set_color(Color(0.12, 0.08, 0.07))
			cloths.set_uv(Vector2.ZERO)
			cloths.add_vertex(corner)
	for i: int in count:
		var k := (i + 0.5) / count
		var wide := 0.17 / from.distance_to(to)
		var tip: Vector3 = on.call(k) - Vector3(0, 0.46, 0)
		for corner: Array in [[on.call(k - wide), 0.0], [on.call(k + wide), 0.0], [tip, 1.0]]:
			cloths.set_color(dyes[i % dyes.size()].srgb_to_linear())
			cloths.set_uv(Vector2(i * 0.7, corner[1]))
			cloths.add_vertex(corner[0])
	var line := MeshInstance3D.new()
	line.mesh = cloths.commit()
	line.material_override = _bake("pennant")
	here.add_child(line)


func puff(at: Vector3, hard: float) -> void:
	if _puffs.is_empty():
		var look := _soft(Color(0.86, 0.60, 0.40, 0.20), false)
		for i: int in 5:
			var p := _specks(8, 0.9, 0.16, look)
			p.emitting = false
			p.preprocess = 0.0
			p.one_shot = true
			p.explosiveness = 0.9
			p.spread = 40.0
			p.gravity = Vector3(-0.4, -0.7, 0)
			p.initial_velocity_min = 0.2
			add_child(p)
			_puffs.append(p)
	var puff := _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	puff.position = at + Vector3(0, 0.04, 0)
	puff.direction = Vector3(-hero.facing, 0.8, 0)
	puff.initial_velocity_max = 0.5 + 0.9 * hard
	puff.restart()


## Draws every kind of thing once, behind black: whatever is first seen in play would make it stumble.
func warm() -> void:
	may_change = true
	fit_sharpness()
	var extras := Node3D.new()
	add_child(extras)
	var parts: Array = []
	var margins: Array[float] = []
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if part.is_visible_in_tree():
			parts.append(part)
			margins.append(part.extra_cull_margin)
			part.extra_cull_margin = 9000.0
		elif part is MeshInstance3D and part.mesh:
			var twin := MeshInstance3D.new()
			twin.mesh = part.mesh
			twin.material_override = part.material_override
			twin.extra_cull_margin = 9000.0
			extras.add_child(twin)
		elif part is MultiMeshInstance3D:
			var many := MultiMeshInstance3D.new()
			many.multimesh = part.multimesh
			many.material_override = part.material_override
			many.extra_cull_margin = 9000.0
			extras.add_child(many)
	puff(hero.position, 1.0)
	for i: int in 3:
		await get_tree().process_frame
	for i: int in parts.size():
		if is_instance_valid(parts[i]):
			(parts[i] as GeometryInstance3D).extra_cull_margin = margins[i]
	extras.queue_free()
	_since = 0


## Watches how smooth the picture is.
func _process(_delta: float) -> void:
	_frames += 1
	var now := Time.get_ticks_msec()
	if _since == 0:
		_since = now + 700 # loading does not count
		_frames = 0
	elif now - _since >= 1000:
		var span := now - _since
		var rate := _frames * 1000.0 / span
		_since = now
		_frames = 0
		if not OS.has_feature("movie") and span < 1500: # longer: the page was away
			_suit(rate)
		rate_text = "%d fps  %%%d  %d ms" % [roundi(rate), roundi(get_viewport().scaling_3d_scale * 100.0), roundi(1000.0 * (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)))]
		if may_change:
			fit_sharpness()


func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		get_window().size_changed.connect(fit_sharpness)


## Draws as many points as was wished for.
func fit_sharpness() -> void:
	if sharp != _wish: # the next time it starts where it ended
		var file := ConfigFile.new()
		file.set_value("look", "clear", _wish)
		file.save("user://look.cfg")
	sharp = _wish
	var edges := Viewport.MSAA_4X if sharp == 0 else Viewport.MSAA_2X
	if get_viewport().msaa_3d != edges:
		get_viewport().msaa_3d = edges
	var size := get_window().size
	var share := clampf(snappedf(sqrt(SHARP[sharp] / maxf(1.0, size.x * size.y)), 0.01), 0.25, 1.0)
	if not is_equal_approx(share, get_viewport().scaling_3d_scale):
		get_viewport().scaling_3d_scale = share


## Wishes for fewer points when the picture is slow, and for more after a long smooth while. A device
## that saves power draws 30 a second whatever it is given: if fewer do not help, the sharpness comes back.
func _suit(rate: float) -> void:
	if _settled or _wish != sharp:
		return
	if rate >= 52.0:
		_slow = 0
		_good += 1
		if _good > 45 and _wish > 0 and _wish - 1 != _too_much:
			_wish -= 1
			_good = 0
		return
	_good = 0
	_slow += 1
	if _slow < (2 if may_change else 4):
		return
	_slow = 0
	if _before.size() >= 2 and rate < _before[-2] * 1.08:
		_wish = 0
		_settled = true
		return
	if _wish < SHARP.size() - 1:
		_before.append(rate)
		_too_much = _wish
		_wish += 2 if rate < 34.0 and _wish < SHARP.size() - 2 else 1
		if rate < 50.0:
			fit_sharpness() # one stumble now is better than a slow place


## A groove in the sand from one spot to another (x, z), as a finger draws it.
func engrave(a: Vector2, b: Vector2, wide: float) -> void:
	var low := ((a.min(b) - Vector2.ONE * wide * 2.0) - _field.position) * _per
	var high := ((a.max(b) + Vector2.ONE * wide * 2.0) - _field.position) * _per
	var area := Rect2i(Vector2i(low), Vector2i(high - low) + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, _prints.get_size()))
	var way := b - a
	var long := maxf(way.length_squared(), 1e-9)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var p := _field.position + Vector2(x + 0.5, y + 0.5) / _per
			var r := p.distance_to(a + way * clampf((p - a).dot(way) / long, 0.0, 1.0)) / wide
			if r > 2.0:
				continue
			var old := _prints.get_pixel(x, y).r
			var h := 0.5 - 0.34 * (1.0 - smoothstep(0.25, 1.0, r))
			if r > 0.95 and old >= 0.495: # the lip, where nothing is drawn yet
				h = maxf(old, 0.5 + 0.09 * exp(-pow((r - 1.35) / 0.28, 2.0)))
			_prints.set_pixel(x, y, Color(h if r > 0.95 and old >= 0.495 else minf(old, h), 0, 0))
	show_prints()


## Smooth sand again between two places.
func smooth_prints(from: float, to: float) -> void:
	var size := _prints.get_size()
	var a := int(clampf((from - _field.position.x) * _per, 0, size.x))
	var b := int(clampf((to - _field.position.x) * _per, 0, size.x))
	_prints.fill_rect(Rect2i(a, 0, b - a, size.y), Color(0.5, 0, 0))
	show_prints()


## The wind has filled everything right of the front.
func blow_prints(front: float) -> void:
	_sand.set_shader_parameter("front", minf(front, 1e5))


## Lets what is drawn in the sand glow.
func glow_prints(to: float, seconds: float) -> void:
	var from: float = _glow
	_glow = to
	create_tween().tween_method(func(k: float) -> void: _sand.set_shader_parameter("ink", k), from, to, seconds)


## Presses a bare foot into the sand: sole, heel, and the rim it pushes up.
func press(at: Vector3, way: float, deep: float) -> void:
	var middle := (Vector2(at.x + 0.045 * way, at.z) - _field.position) / _field.size * Vector2(_prints.get_size())
	var per := Vector2(_prints.get_size()) / _field.size
	var fine := roundi(_per / PER_METRE)
	for y: int in range(-6 * fine, 6 * fine + 1):
		for x: int in range(-11 * fine, 11 * fine + 1):
			var px := Vector2i(int(middle.x) + x, int(middle.y) + y)
			if not Rect2i(Vector2i.ZERO, _prints.get_size()).has_point(px):
				continue
			var d := Vector2(x / per.x * way, y / per.y)
			var wide := 0.046 + 0.012 * smoothstep(-0.02, 0.08, d.x) - 0.005 * exp(-pow((d.x + 0.015) / 0.04, 2.0))
			var r := Vector2(d.x / 0.128, d.y / wide).length()
			var h := -0.30 * deep * (1.0 - smoothstep(0.72, 1.0, r)) + 0.10 * deep * exp(-pow((r - 1.18) / 0.16, 2.0))
			var old := _prints.get_pixelv(px).r
			_prints.set_pixelv(px, Color(clampf(lerpf(old, 0.5 + h, smoothstep(1.65, 1.1, r)), 0.02, 1.0), 0, 0))


func _physics_process(delta: float) -> void:
	_clock += delta
	hero.play(delta)
	for foe: Husk3D in foes:
		foe.play(delta)
	echo.play(delta)
	for who: Echo3D in others:
		who.play(delta)
	var fire := 2.2 + 0.7 * sin(_clock * 11.0) * sin(_clock * 7.3) + 0.4 * sin(_clock * 23.0) if place == "camp" else 0.0
	if place == "camp":
		tell_all("fire", fire)
	hero.skin.set_shader_parameter("fire", fire)
	echo.skin.set_shader_parameter("fire", fire)
	_dust_box.position.x = _look.x
	_follow(delta)


## Eases towards the hero, down to the tracks being read, or along a shot.
func _follow(delta: float) -> void:
	var slow := 1.0 - exp(-delta * 2.2)
	_look.x = lerpf(_look.x, hero.position.x + ahead * hero.facing * (1.0 - _near), slow)
	_look.y = lerpf(_look.y, maxf(-1.5, course.floor_at(hero.position.x, hero.position.y)) * 0.8, slow)
	_orbit = lerpf(_orbit, orbit_goal, 1.0 - exp(-delta * 1.1))
	_near = lerpf(_near, near_goal, 1.0 - exp(-delta * 1.1))
	_rise = lerpf(_rise, rise, 1.0 - exp(-delta * 1.1))
	_read = move_toward(_read, 0.0 if reading == INF else 1.0, delta * 0.9)
	if reading != INF:
		_read_at = reading
	var away := lerpf(12.6, 5.4, _near) + _rise * 2.2
	var eye := Vector3(sin(_orbit), 0, cos(_orbit)) * away
	var from := Vector3(_look.x, _look.y + lerpf(1.9, 1.35, _near) + _rise * 0.6, 0.0) + eye
	var to := Vector3(_look.x, _look.y + lerpf(1.75, 1.12, _near) + _rise * 0.45, 0.0)
	var k := smoothstep(0.0, 1.0, _read)
	from = from.lerp(Vector3(_read_at + 0.1, 3.6, 4.7), k)
	to = to.lerp(Vector3(_read_at + 0.1, 0.0, 0.42), k)
	_shot = minf(1.0, _shot + delta / _shot_time)
	var s := smoothstep(0.0, 1.0, _shot)
	if _shot_on:
		from = _shot_a[0].lerp(_shot_b[0], s)
		to = _shot_a[1].lerp(_shot_b[1], s)
	elif _shot < 1.0:
		from = _shot_a[0].lerp(from, s)
		to = _shot_a[1].lerp(to, s)
	_now = [from, to]
	shake = move_toward(shake, 0.0, delta * 0.5)
	_camera.position = from + Vector3(sin(_clock * 61.0), sin(_clock * 73.0 + 1.0), 0.0) * shake * 0.16
	_camera.look_at(to)
