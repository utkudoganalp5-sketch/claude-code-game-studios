class_name PlaceRoofs
extends PlaceCity
## Up a wind shaft and over the buried roofs: your name in the sand, and a father's steps.

const PAGE := 8.85
const ROWS: Array[float] = [-0.36, 0.08, 0.52]

var first: WindShutter3D
var timed: WindShutter3D


func build() -> void:
	city()
	first = shutter(0.6, 2.9, 3.9, 6.0, -2.4)
	timed = shutter(14.0, 16.95, 4.5, 5.0, -1.7)
	var foe := story.meet(camp.add_foe(Vector2(38.6, 0)))
	foe.restless = true
	_write()


## Eli wrote your name here three times, and the last time he could not finish it.
func _write() -> void:
	var file := ConfigFile.new()
	file.load(SandPage.SAVE)
	var yours := SandName.from_data(file.get_value("name", "strokes", []))
	if story.pilot or not yours.is_written():
		yours = SandName.from_data(SandPage.SAM if story.pilot else SandName.NOBODY)
	for i: int in 3:
		for line: PackedVector2Array in yours.fitted(Rect2(PAGE - 0.75, ROWS[i] - 0.15, 1.5, 0.30), [1.0, 1.0, 0.5][i], [0.0, 0.008, 0.013][i]):
			for k: int in range(1, line.size()):
				camp.engrave(line[k - 1], line[k], 0.018)



func tick(delta: float) -> void:
	super(delta)
	var x := hero.position.x
	if x > -4.6 and story.once("wheel"):
		story.hint("wheel")
	elif x > 12.8 and hero.grounded and story.once("timed"):
		story.hint("timed")
	elif x > 35.0 and hero.grounded and story.once("foe"):
		story.hint("roof_foe")


func answered(id: String) -> void:
	if id == "name":
		await _forgets()
	else:
		await _father()
	story.scene(false)


func _forgets() -> void:
	echo.appear(PAGE - 1.05, 1.0, 0.2, true)
	camp.shot(Vector3(PAGE + 0.2, 1.7, 4.6), Vector3(PAGE - 0.3, 0.55, 0.1), 1.8)
	camp.glow_prints(0.8, 1.5)
	await wait(1.4)
	await say("I have a brother. I have a brother, and his name is... his name is...", "Eli")
	await say("He wrote it until his fingers bled. And then he looked at it, and couldn't read it.")
	echo.vanish()
	sounds.cue(&"forget")
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.4)
	await say("It's all right, Eli. I'll remember for both of us.", "You")
	camp.glow_prints(0.0, 1.5)


## Who the merchant once was, for those who remember the foot that drags.
func _father() -> void:
	var father := camp.add_figure(1.24)
	var child := camp.add_figure(0.58)
	father.appear(30.1, 1.0, -0.1)
	child.appear(31.1, -1.0, 0.1, true)
	camp.shot(Vector3(31.0, 1.7, 6.2), Vector3(30.8, 1.0, 0), 1.8)
	await say("One pair of feet climbed up here. Two went down.")
	await say("He carried her up here, as high as he could climb. But the wind had already learned her name.")
	sounds.cue(&"gust")
	strength = 0.9
	camp.shot(Vector3(30.3, 1.3, 4.0), Vector3(30.4, 1.35, 0), 3.0)
	await say("Take mine! Take my shadow. Just leave her alone!", "Somebody")
	create_tween().tween_property(father, "dark", 0.0, 1.6)
	sounds.cue(&"pull")
	create_tween().tween_property(self, "strength", 0.0, 2.0)
	child.kneel = false
	await say("And the wind did. By morning, she was well.")
	child.walk_to(30.75, 1.4)
	father.walk_to(27.6, 0.55)
	camp.shot(Vector3(30.0, 1.6, 6.4), Vector3(29.8, 0.95, 0), 3.0)
	await say("She ran to him, laughing. And he didn't know who she was.")
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.6)
	await say("Didn't anybody go after him?", "You")
	father.vanish()
	child.vanish()
	await say("No. Nobody ever read his tracks.")


func robot(p: Pilot) -> bool:
	var x := hero.position.x
	var y := hero.position.y
	if x < 4.1 and y < 1.0:
		if await robot_rises(p, first, 0.9):
			return true
		return await robot_opens(p, first)
	if story.is_read("name") and x > 12.0 and x < 16.0 and y > -0.3 and hero.grounded:
		if await robot_opens(p, timed):
			return true
		if x > 15.4:
			p._move(1.0)
			await p._tap(&"jump", 0.3)
			return true
	if await robot_rises(p, timed, 2.2):
		return true
	return await robot_leaps(p)
