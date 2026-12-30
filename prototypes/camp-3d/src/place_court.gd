class_name PlaceCourt
extends Place3D
## The sunken court: a giant made of many Husks, the stair the sand gives back, and the caravan in the valley.

const STAIRS: Array[float] = [21.35, 22.45, 23.55, 24.65]

var giant: Giant3D
var _met: bool = false
var _won: bool = false
var _up: float = 0.0
var _stairs: Array[MeshInstance3D] = []
var _steps: Array[Course.Block] = []
var _train: Array[MeshInstance3D] = []


func build() -> void:
	giant = story.meet(camp.add_foe(Vector2(13.5, 0), true)) as Giant3D
	giant.shook.connect(func(at: Vector3, way: float) -> void:
		camp.shake = 0.5
		if absf(at.x - hero.position.x) < 14.0:
			Ridge3D.new(camp, at, way))
	giant.gone.connect(_giant_down)
	for i: int in 4:
		var s := camp.prop("Stair%d" % i)
		_stairs.append(s)
		_steps.append(camp.course.add(Rect2(STAIRS[i] - 0.54, 0, 1.08, 0.1), false))
	camp.course.solids.append(Rect2(25.05, 0, 1.0, 2.0)) # no crack between the last stair and the ridge
	_raise(0.0)


func _raise(k: float) -> void:
	_up = k
	for i: int in 4:
		var top := 0.5 * (i + 1) * k - 0.12 * (1.0 - k)
		_stairs[i].position = Vector3(STAIRS[i], top, 0.2)
		(_stairs[i].material_override as ShaderMaterial).set_shader_parameter("reach", camp.course.sun_at(STAIRS[i]))
		_steps[i].solid = k > 0.5
		_steps[i].box.size.y = maxf(0.05, top)


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	for ridge: Node in camp.here.get_children():
		if ridge is Ridge3D:
			ridge.queue_free()
	if not _won and from > -4.0 and _met:
		giant.brain.go(SusuzBrain.State.SEARCH)


func tick(_delta: float) -> void:
	var x := hero.position.x
	if not _met and x > -1.6 and hero.grounded:
		_met = true
		await _rises()
	camp.rise = 1.0 if _met and not _won else 0.0
	if x > 33.6 and story.once("end"):
		_ending()


func _rises() -> void:
	story.scene(true)
	giant.process_mode = Node.PROCESS_MODE_INHERIT
	camp.shot(Vector3(10.6, 2.6, 10.5), Vector3(13.2, 1.6, 0), 1.8)
	await wait(1.2)
	sounds.cue(&"quake")
	camp.shake = 0.8
	giant.hear(giant.position.x - 1.0, 99.0)
	await wait(0.3)
	camp.shot(Vector3(11.6, 1.2, 7.5), Vector3(13.4, 2.1, 0), 4.0)
	await wait(1.4)
	await say("How many people sold their shadows... to make this?")
	story.scene(false)
	story.hint("giant")


func _giant_down() -> void:
	_won = true
	await wait(2.4)
	story.scene(true)
	camp.shot(Vector3(21.6, 2.7, 12.0), Vector3(23.0, 1.2, 0), 1.8)
	await wait(1.4)
	sounds.cue(&"quake")
	sounds.cue(&"stone")
	var t := create_tween()
	t.tween_method(_raise, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	for x: float in STAIRS:
		camp.puff(Vector3(x, 0, 0.8), 1.0)
	camp.shake = 0.6
	await say("The sand is giving back what it buried.")
	await wait(0.6)
	story.scene(false)
	story.hint("climb")


## The Shadow Caravan goes by, down in the valley. Everyone casts a shadow. Everyone but him.
func _ending() -> void:
	story.scene(true)
	sounds.theme()
	hero.stroll(34.6)
	_caravan()
	camp.shot(Vector3(35.5, 5.4, 7.0), Vector3(39.4, -1.6, -20.0), 4.0)
	await wait(3.0)
	await say("The Shadow Caravan.")
	camp.shot(Vector3(38.2, 1.6, -7.0), Vector3(40.4, -2.2, -21.0), 5.0)
	await say("And there, among them... a red scarf.")
	await say("Eli! Eli, it's me!", "You")
	camp.shot(Vector3(44.0, -1.5, -16.4), Vector3(43.7, -2.2, -21.0), 5.5)
	await wait(0.6)
	await say("Everyone down there casts a shadow. Everyone... but him.")
	camp.shot(Vector3(36.0, 3.15, 3.4), Vector3(34.5, 3.2, 0), 0.0)
	await say("I'll bring you back. I swear it.", "You", 1.2)
	screen.fade(1.0, 2.4)
	await wait(2.6)
	echo.become_sand()
	story.finish()


func _caravan() -> void:
	var line: Array[Array] = [["Merchant", 7.4, 1.15], ["Camel", 5.0, 1.0], ["Walker", 2.9, 1.0], ["Camel", -1.8, 1.0], ["Walker", -3.6, 0.95], ["Camel", -5.6, 0.95]]
	for w: Array in line:
		var part := camp.prop(w[0])
		part.position = Vector3(39.5 + w[1], -3.12, -21.0 + 0.5 * sin(w[1] * 2.0))
		part.scale = Vector3.ONE * w[2]
		part.set_meta("bob", w[1])
		camp.shade(part, -3.10)
		_train.append(part)
	echo.appear(39.8, 1.0, -21.0)
	echo.become_eli(-3.12)


## The picture behind the title: the hero on the ridge, looking out over the desert.
func pose() -> void:
	_met = true
	_won = true
	story.once("end")
	hero.revive(Vector2(34.5, 2.1))
	camp.shot(Vector3(38.6, 2.15, 5.6), Vector3(33.2, 4.05, -6.0), 0.0)
	camp.shot(Vector3(37.4, 2.4, 6.4), Vector3(33.0, 4.15, -6.0), 26.0)


func _physics_process(delta: float) -> void:
	clock += delta
	for part: MeshInstance3D in _train:
		var off: float = part.get_meta("bob")
		part.position.x += 0.28 * delta
		part.position.y = -3.12 + 0.035 * absf(sin(clock * 2.6 + off))
		part.rotation.z = 0.02 * sin(clock * 2.6 + off)
