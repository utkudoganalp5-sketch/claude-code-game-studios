class_name PlaceEvening
extends Place3D
## Before it all: two brothers, their evening game, and your name in the sand.

const PAGE := -1.5
## Where the two of them stop.
const YOU := PAGE - 2.45
const HIM := PAGE - 1.6
const ELI := 1.13
const BOY := 0.90 ## the younger one is smaller

var page: SandPage


func build() -> void:
	page = SandPage.new(story, PAGE)
	add_child(page)
	echo.stepped.connect(_step)
	echo.scale = Vector3.ONE * ELI
	hero.scale = Vector3.ONE * BOY


func _exit_tree() -> void:
	echo.stepped.disconnect(_step)
	echo.become_sand()
	echo.scale = Vector3.ONE
	hero.scale = Vector3.ONE
	screen.skip(false)


func _step(at: Vector3, left: bool, _hard: float) -> void:
	camp.press(at + Vector3(0, 0, 0.07 if left else -0.07), echo.facing, 1.0)
	camp.show_prints()


## Waits until both have walked up, however fast somebody taps the talk away.
func _there() -> void:
	for i: int in 300:
		if absf(hero.position.x - YOU) < 0.15 and absf(echo.position.x - HIM) < 0.15:
			return
		await get_tree().physics_frame


func enter() -> void:
	story.scene(true)
	screen.skip(true)
	sounds.theme()
	hero.position.x = -7.4
	echo.become_eli(0.0)
	echo.at_home(-6.5, 0.42)
	camp.shot(Vector3(-4.6, 2.0, 9.5), Vector3(-4.8, 1.7, 0), 0.0)
	await wait(0.6)
	await say("I want to tell you a story about two brothers.", "", 0.8)
	await say("Listen closely. Somebody has to remember it.", "", 0.8)
	screen.fade(0.0, 3.0)
	camp.shot(Vector3(-2.9, 1.5, 5.6), Vector3(-3.3, 1.15, 0), 9.0)
	hero.stroll(YOU)
	echo.walk_to(HIM, 1.35)
	await wait(1.2)
	await say("Quick, before the wind gets them! Who walked here?", "Eli")
	await say("That's easy. You did!", "You")
	await say("And how do you know it was me?", "Eli")
	await say("Because you always walk on the outside. Where the wind is.", "You")
	await say("Now, why would I do a thing like that?", "Eli")
	await _there()
	hero.facing = 1.0
	echo.facing = -1.0
	await say("So it blows on you. And not on me.", "You", 0.8)
	camp.shot(Vector3(-3.0, 1.45, 4.2), Vector3(-3.2, 1.2, 0), 8.0)
	await say("The older one was called Eli. He'd been a father to that boy since he was a boy himself.", "", 0.8)
	sounds.cue(&"gust")
	await say("Every evening the wind came, and took the day's tracks away. So they made it a game. Read them first.", "", 0.8)
	hero.kneel = true
	await say("Go on. Write your name. Let's see if the wind can read.", "Eli")
	echo.facing = 1.0
	echo.kneel = true
	screen.bars(false)
	camp.shot(Vector3(PAGE - 0.15, 3.0, 3.5), Vector3(PAGE - 0.15, 0.0, 0.08), 1.4)
	await wait(1.5)
	page.open()
	await page.written
	await wait(0.6)
	screen.bars(true)
	await page.blow()
	camp.shot(Vector3(-3.0, 1.35, 4.4), Vector3(-3.1, 0.85, 0), 1.6)
	echo.facing = -1.0
	await say("It took my name!", "You")
	await say("Let it. I know it by heart.", "Eli", 0.8)
	await say("Eli? What if the wind takes you, one day?", "You")
	await say("Then you'll just have to read my tracks. Before the wind does.", "Eli", 0.9)
	sounds.end_theme()
	sounds.cue(&"cough")
	hero.crouch = 1.0
	await wait(1.1)
	echo.facing = -1.0
	echo.walk_to(PAGE - 1.95, 1.0)
	await say("Hey. Hey! Look at me. You're burning up!", "Eli")
	echo.facing = -1.0
	echo.kneel = true
	camp.shot(Vector3(-3.6, 1.0, 3.0), Vector3(-3.65, 0.72, 0), 3.0)
	await say("I'm cold, Eli...", "You")
	screen.fade(1.0, 3.2)
	await say("I've got you. I've got you. I'm right here.", "Eli", 0.6)
	screen.skip(false)
	screen.card("Before the Wind", "")
	await wait(2.4)
	screen.card("", "")
	story.go("camp")
