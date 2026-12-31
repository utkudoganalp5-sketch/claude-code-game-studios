class_name PlaceLid
extends PlaceMemory
## A stone to push in the memory and climb now, half a bridge and half a crust, and the lid that broke.

var stone: PushStone3D
var bridge: SandBridge3D
var _crusts: Array[Crust3D] = []


func build() -> void:
	stone = PushStone3D.new(camp, sounds, 4.6, Vector2(3.4, 8.28))
	add_child(stone)
	for x: float in [26.55, 28.0, 29.45]:
		var c := Crust3D.new(camp, sounds, x)
		add_child(c)
		_crusts.append(c)
	bridge = SandBridge3D.new(camp, 40.0, 46.4)
	remembers()
	small_one()
	moonlight(-5.2, 1.8)
	moonlight(6.6, 1.4)
	moonlight(33.0, 1.9)
	bell(1.4)
	bell(17.4, 5.5)
	bell(38.0, 8.0)


func turned() -> void:
	stone.held = not memory
	for c: Crust3D in _crusts:
		c.stand(not memory)


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	super(from)
	if from < 8.0:
		stone.reset()


func tick(delta: float) -> void:
	super(delta)
	stone.tick(delta)
	for c: Crust3D in _crusts:
		c.tick(delta)
	bridge.tick(delta)
	var x := hero.position.x
	if x > 3.0 and hero.grounded and story.once("stone"):
		story.hint("then_stone")
	elif x > 15.6 and hero.grounded and story.once("half"):
		story.hint("half")
	elif x > 39.0 and not story.is_read("fall") and story.once("edge"):
		story.hint("unread")


func answered(_id: String) -> void:
	var child := pair(31.6, 32.6, 1.0, 1.0)
	camp.shot(Vector3(33.4, 1.7, 6.2), Vector3(33.6, 0.8, 0.6), 1.4)
	await wait(1.1)
	child.walk_to(33.9, 1.0)
	await wait(1.4)
	sounds.cue(&"crumble")
	camp.shake = 0.35
	child.vanish()
	echo.walk_to(33.6, 2.8)
	await say("The boards you were hiding on gave way. You fell into the well.")
	echo.kneel = true
	await wait(0.8)
	echo.vanish()
	bridge.wake()
	camp.shot(Vector3(42.0, 2.4, 12.5), Vector3(42.6, 0.6, 0), 1.6)
	await wait(2.4)
	story.scene(false)
	story.hint("day_bridge")


# --- the robot

func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x < 8.6 and hero.position.y < 0.4:
		if stone.is_short():
			if not memory:
				return await robot_rings(p, bells[0])
			if x > 0.4:
				p._move(1.0) # push
				await p._step()
				return true
		elif memory:
			return await robot_rings(p, bells[0])
	if x > 15.6 and x < 19.6 and not memory:
		return await robot_rings(p, bells[1])
	if x > 24.5 and x < 25.7 and memory:
		p._move(0.0)
		await p._step()
		return true
	if x > 36.0 and x < 39.8 and story.is_read("fall") and not memory:
		return await robot_rings(p, bells[2])
	return false
