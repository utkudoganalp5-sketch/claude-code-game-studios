class_name PlaceWindgate
extends PlaceCity
## The shutter nobody can hold alone, and the square where everybody ran.

var held: WindShutter3D


func build() -> void:
	city()
	camp._pennants(Vector3(19.6, 6.2, -4.6), Vector3(29.6, 5.6, -3.0), 14)
	held = shutter(5.0, 7.4, 4.3, 0.7)


func restore(from: float) -> void:
	super(from)
	if story.is_read("shutter") and from < 9.0:
		_hold()


func _hold() -> void:
	echo.appear(3.0, 1.0, -0.2)
	echo.walk_to(4.45, 1.5)
	held.holder = echo


func tick(delta: float) -> void:
	super(delta)
	var x := hero.position.x
	if x > 3.6 and not story.is_read("shutter") and story.once("nobody"):
		story.hint("nobody")
	if x > 18.0 and echo.visible and held.holder == echo:
		held.holder = null
		echo.vanish()


func answered(id: String) -> void:
	if id == "shutter":
		echo.appear(0.9, 1.0)
		camp.shot(Vector3(3.0, 1.8, 7.0), Vector3(3.2, 1.1, 0), 1.5)
		await wait(1.3)
		echo.walk_to(4.45, 2.2)
		held.holder = echo
		await say("Go! I've got it! Go on, up, all of you!", "Eli")
		camp.shot(Vector3(6.4, 2.8, 9.6), Vector3(6.2, 2.1, 0), 3.0)
		await say("He didn't know their names. He'd almost lost his own. He helped them anyway.")
		story.scene(false)
		story.hint("holding")
		return
	echo.appear(25.6, 1.0)
	camp.shot(Vector3(26.0, 1.5, 5.6), Vector3(26.0, 1.05, 0), 1.5)
	await wait(1.3)
	await say("Run! Don't look back! I'll hold the gate!", "Eli")
	echo.walk_to(33.0, 3.2)
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.2)
	await say("Then hold it for me, too!", "You")
	echo.vanish()
	story.scene(false)


func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x < 8.4 and story.is_read("shutter"):
		if await robot_rises(p, held, 3.5):
			return true
		if x > 5.6 and hero.grounded and not held.is_open():
			p._move(0.0)
			await p._step()
			return true
	return false
