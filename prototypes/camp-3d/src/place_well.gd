class_name PlaceWell
extends Place3D
## The dry well: a stone to climb on, crust that breaks, and a bridge of sand that only light holds up.

var bridge: SandBridge3D
var stone: PushStone3D
var _crusts: Array[Crust3D] = []


func build() -> void:
	stone = PushStone3D.new(camp, sounds, 5.4, Vector2(4.2, 8.28))
	add_child(stone)
	for x: float in [16.36, 17.8, 19.24]:
		var c := Crust3D.new(camp, sounds, x)
		add_child(c)
		_crusts.append(c)
	bridge = SandBridge3D.new(camp, 23.8, 30.2)


func enter() -> void:
	screen.fade(0.0, 1.2)
	await wait(1.8)
	say("He walked all this way in the heat. For me.", "You")


func restore(from: float) -> void:
	if from < 8.0:
		stone.reset()
	for c: Crust3D in _crusts:
		c.reset()


## Where the drifting shadow is, some seconds from now.
func cloud_at(ahead: float) -> float:
	return 27.0 + 6.2 * cos((clock + ahead) * TAU / 14.0)


func tick(delta: float) -> void:
	clock += delta
	stone.tick(delta)
	for c: Crust3D in _crusts:
		c.tick(delta)
	if bridge.awake:
		camp.set_cloud(cloud_at(0.0), 1.25)
	bridge.tick(delta)
	if hero.position.x > 23.1 and not bridge.awake and story.once("edge"):
		story.hint("unread")


func answered(id: String) -> void:
	if id == "bridge":
		sounds.cue(&"chime")
		clock = 10.5 # the shadow has just gone by
		bridge.wake()
		camp.shot(Vector3(25.6, 2.6, 13.0), Vector3(27.0, 0.6, 0), 1.6)
		await wait(2.4)
		story.scene(false)
		story.hint("light")
		return
	echo.appear(-0.35, 1.0, 0.0, true)
	camp.shot(Vector3(0.9, 1.6, 6.0), Vector3(0.1, 0.8, 0), 1.5)
	await wait(1.0)
	await say("He took the waterskin so he could bring you water.")
	await say("But the well was full of sand.")
	echo.kneel = false
	await wait(0.6)
	echo.walk_to(3.4, 0.95)
	camp.shot(Vector3(2.4, 1.7, 7.4), Vector3(1.6, 0.9, 0), 3.4)
	await say("He couldn't bear to come back with nothing.")
	await say("He went out there to find water... for me.", "You")
	echo.vanish()
	story.scene(false)


## For the robot: whether the stone still has to go on.
func is_pushing_due(x: float) -> bool:
	return x < 8.2 and stone.is_short()
