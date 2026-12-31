class_name PlaceBottom
extends PlaceMemory
## The bottom of the well: another sky, the first bell, and a village that is only there while it is remembered.


func build() -> void:
	remembers()
	small_one()
	moonlight(-5.6, 2.2)
	moonlight(0.8, 1.6)
	moonlight(21.6, 1.7)
	for x: float in [9.8, 25.2, 29.4]:
		bell(x)


func enter() -> void:
	story.scene(true)
	hero.kneel = true
	camp.shot(Vector3(-2.0, 1.9, 15.0), Vector3(-6.4, 5.2, -14.0), 0.0)
	screen.fade(0.0, 3.0)
	screen.card("CHAPTER 3", "The First Well")
	await say("A shadow holds everything you remember. Eli's was cut into pieces, and sold.")
	await say("One of those pieces ended up down here, in the first well. And it called out to you.")
	screen.card("", "")
	camp.shot(Vector3(-5.4, 1.7, 7.6), Vector3(-6.6, 1.5, 0.0), 9.0)
	await say("There was no water at the bottom of the well. There was another sky.")
	hero.kneel = false
	await say("That light above you is the mouth of the well you came down.")
	await say("Eli? I heard your voice! Where are you?", "You")
	story.scene(false)


func tick(delta: float) -> void:
	super(delta)
	var x := hero.position.x
	if x > 7.9 and hero.grounded and story.once("bell"):
		_meet_bell()
	elif x > 25.9 and story.once("wall"):
		story.hint("era")


func _meet_bell() -> void:
	story.scene(true)
	camp.shot(Vector3(9.4, 1.9, 6.6), Vector3(9.7, 1.6, -0.6), 1.8)
	await say("Every village used to have a bell.")
	camp.shot(Vector3(9.6, 1.9, 4.4), Vector3(9.8, 1.95, -0.6), 4.0)
	await say("If you were lost, you followed the sound, and it led you home.")
	story.scene(false)
	story.hint("bell")


func _on_rung(b: Bell3D) -> void:
	super(b)
	if memory and story.once("village"):
		await wait(0.5)
		story.scene(true)
		camp.shot(Vector3(13.0, 3.0, 15.0), Vector3(15.0, 1.9, -2.0), 2.4)
		await say("The bell rang... and the well remembered.")
		camp.shot(Vector3(15.0, 2.4, 11.0), Vector3(17.0, 1.7, -2.0), 5.0)
		await say("This is Eli's childhood. The way it was, before he sold it.")
		story.scene(false)
		story.hint("planks")


func answered(id: String) -> void:
	if id == "hide":
		var child := pair(-0.6, 1.0, -1.0, 1.0)
		camp.shot(Vector3(1.2, 1.4, 6.0), Vector3(0.9, 0.8, 0.4), 1.5)
		await wait(1.2)
		child.walk_to(2.7, 1.1)
		await say("They were playing hide and seek. And the little one... was you.")
		child.kneel = true
		echo.walk_to(1.5, 1.0)
		await say("I remember this. I always hid behind the same jar.", "You")
		echo.vanish()
		child.vanish()
	else:
		var child := pair(20.9, 21.8)
		echo.kneel = true
		camp.shot(Vector3(21.5, 1.35, 5.2), Vector3(21.4, 0.75, 0), 1.5)
		await wait(1.2)
		await say("Look here. See how deep the heel is? That means he was tired.", "Eli")
		camp.shot(Vector3(21.4, 1.1, 3.5), Vector3(21.3, 0.7, 0), 4.0)
		await say("Remember, little brother: you have to read the tracks before the wind does.", "Eli")
		echo.vanish()
		child.vanish()
	story.scene(false)


# --- the robot

func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x > 7.5 and x < 12.9 and not memory:
		return await robot_rings(p, bells[0])
	if x > 24.0 and x < 27.4 and memory and story.is_read("lesson"):
		return await robot_rings(p, bells[1])
	if x > 27.6 and x < 30.9 and not memory:
		return await robot_rings(p, bells[2])
	return false
