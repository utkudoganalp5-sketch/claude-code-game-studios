class_name PlaceMarket
extends PlaceNight
## The Shadow Market: past a Collector from dark to dark, the shelves, the scales, and light sent from mirror to mirror.

const LIGHTS: Array[float] = [3.0, 7.4, 11.8]
const HALF_LIGHT := 1.0

var watcher: Collector3D
var gate: SealGate3D
var one: Mirror3D
var two: Mirror3D


func build() -> void:
	for x: float in LIGHTS:
		moonlight(x, HALF_LIGHT)
	moonlight(22.4, 2.2)
	one = mirror(36.0, [Vector2(-2.6, 1.0), Vector2(4.4, 1.1)])
	two = mirror(40.4, [Vector2(-1.9, 1.0), Vector2(3.6, 1.1)], true)
	gate = SealGate3D.new(self, 44.0, 46.2)
	watcher = Collector3D.new(camp, sounds, Vector2(1.4, 13.6), -1.0)
	watcher.took.connect(_took)
	watcher.began.connect(func(who: Figure3D) -> void:
		if who == hero:
			story.hint("pull"))


func _took(who: Figure3D) -> void:
	if who == hero:
		hero.lose()


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	reset_mirrors()
	if from < 14.0:
		watcher.restart()


func tick(delta: float) -> void:
	super(delta)
	gate.tick(delta)
	if not story.busy or hero.state == Hero3D.State.DEAD:
		watcher.tick(delta)
	var x := hero.position.x
	if x > -2.6 and story.once("watcher"):
		_meet_watcher()
	elif x > 16.6 and hero.grounded and story.once("stalls"):
		_stalls()
	elif x > 34.6 and story.once("chain"):
		story.hint("chain")


func _meet_watcher() -> void:
	story.scene(true)
	camp.shot(Vector3(watcher.position.x - 2.6, 1.7, 6.4), Vector3(watcher.position.x - 0.4, 1.5, -0.7), 1.8)
	await wait(1.0)
	await say("This is one of the caravan's Collectors.")
	await say("Light makes your shadow long. And a long shadow is easy to hook.")
	await say("In the dark, you have nothing it can take.")
	story.scene(false)
	story.hint("collector")


func _stalls() -> void:
	story.scene(true)
	hero.stroll(19.4)
	camp.shot(Vector3(21.0, 2.2, 7.0), Vector3(21.6, 1.6, 2.0), 2.4)
	await say("The Shadow Market.")
	camp.shot(Vector3(23.4, 1.55, 4.6), Vector3(22.2, 1.35, 2.5), 5.0)
	await say("In every jar... somebody's walk. Somebody's dance.")
	sounds.cue(&"whisper")
	await say("And as you looked, one of them waved.")
	camp.shot(Vector3(26.9, 2.0, 4.2), Vector3(26.2, 1.5, 2.4), 3.0)
	await say("On the highest shelf stood one empty jar. It was the only one that wasn't for sale.")
	story.scene(false)


func answered(id: String) -> void:
	if id == "scales":
		await _weighing()
		story.scene(false)


## What the medicine really cost.
func _weighing() -> void:
	var merchant := camp.prop("Merchant", true)
	var look := merchant.material_override as ShaderMaterial
	merchant.position = Vector3(32.3, 0, 0.1)
	merchant.rotation.y = PI
	look.set_shader_parameter("gone", 1.0)
	echo.appear(30.9, 1.0)
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("gone", k), 1.0, 0.0, 1.6)
	camp.shot(Vector3(31.4, 1.6, 6.4), Vector3(31.5, 1.1, 0), 1.6)
	await wait(1.6)
	await say("One shadow. One bottle. A fair trade.", "The merchant")
	await say("It doesn't matter. When my brother gets better, he'll come and find me.", "Eli")
	await say("Oh, I'm sure he will. He'll look everywhere for you.", "The merchant")
	camp.shot(Vector3(31.9, 1.55, 3.6), Vector3(31.7, 1.25, 0), 4.0)
	await say("But when he finds you, boy... you won't know who he is.", "The merchant")
	await say("Eli laughed. He thought it was a joke.")
	echo.vanish()
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("gone", k), 0.0, 1.0, 1.6)
	sounds.cue(&"forget")
	await say("But a shadow holds everything you remember. Sell it, and it all goes, piece by piece.")
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.4)
	await say("He's forgetting me. I have to hurry!", "You")
	merchant.queue_free()


# --- the robot

func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x < 13.0:
		for at: float in LIGHTS:
			if x < at - HALF_LIGHT and x > at - HALF_LIGHT - 0.95:
				if not _may_cross(x, at):
					p._move(0.0)
					await p._step()
					return true
				break
		return false
	if x > 33.4 and x < 45.4 and story.is_read("scales"):
		if await robot_turns(p, one, 1):
			return true
		if await robot_turns(p, two, 1):
			return true
		if x > 44.8 and gate.opened < 0.95:
			p._move(0.0)
			await p._step()
			return true
	return false


func _may_cross(x: float, light: float) -> bool:
	if watcher.prey or watcher.turns_in() < 1.4:
		return false
	return watcher.position.x > light + 1.4 if watcher.facing > 0.0 else watcher.position.x < x - 0.2
