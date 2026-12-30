class_name PlaceCamp
extends Place3D
## The camp: wake, read the bedside, follow Eli's figure, meet the first Husk.

var _husk: Husk3D
var _met: bool = false


func build() -> void:
	_husk = story.meet(camp.add_foe(Vector2(18.9, 1.0)))
	for i: int in range(5, 29): # Eli's tracks lead away east
		if i % 13 != 7:
			camp.press(Vector3(-0.1 + i * 0.40, 0.0, 0.30 + (0.07 if i % 2 else -0.07) + 0.08 * sin(i * 0.5)), 1.0, 0.75)
	camp.show_prints()


func enter() -> void:
	story.scene(true)
	hero.kneel = true
	hero.crouch = 1.0
	camp.near_goal = 0.75
	camp.orbit_goal = 0.35
	screen.fade(0.0, 2.4)
	await say("For three days, you burned with fever.")
	await say("And for three days, your brother Eli never slept.")
	hero.kneel = false
	await say("This morning, the fever is gone. And so is Eli.")
	await say("Eli? Eli! Where are you?", "You")
	camp.near_goal = 0.0
	camp.orbit_goal = 0.0
	await say("Only the wind answered.")
	await say("In this desert, the wind takes every track by nightfall.")
	await say("Read them before it does. It's the only way to find out what happened to him.")
	story.scene(false)
	story.hint("move")


## It sleeps through the climb up to it, so that everyone gets to see it asleep.
func hearing() -> float:
	return 1.0 if _met else 0.0


func answered(_id: String) -> void:
	echo.appear(-1.1, -1.0, 0.0, true)
	camp.shot(Vector3(0.3, 1.5, 6.2), Vector3(-0.9, 0.85, 0), 1.6)
	await wait(1.2)
	await say("He sat beside you for a long, long time.")
	echo.kneel = false
	echo.facing = 1.0
	await wait(0.7)
	echo.walk_to(11.4, 1.2)
	camp.shot(Vector3(2.6, 1.7, 9.0), Vector3(1.4, 1.0, 0), 4.5)
	await say("Then he walked east, and was careful not to wake you.")
	await say("He never left my side. So why would he go without a word?", "You")
	echo.leads = true
	if not echo.arrived.is_connected(_gone):
		echo.arrived.connect(_gone, CONNECT_ONE_SHOT)
	story.scene(false)
	story.hint("follow")


func _gone() -> void:
	sounds.cue(&"gust")
	echo.vanish()


func tick(_delta: float) -> void:
	var x := hero.position.x
	if not _met and x > 14.3 and x < 17.0 and hero.grounded and hero.position.y > 0.9:
		_met = true
		if _husk.brain.state == SusuzBrain.State.DORMANT:
			await _meet()
			story.hint("quiet")
	if x > 20.9 and story.once("bark"):
		say("I'm still reading, Eli. I haven't lost you.", "You")


func _meet() -> void:
	story.scene(true)
	camp.shot(Vector3(17.4, 2.0, 5.4), Vector3(18.7, 1.75, 0), 1.8)
	await say("This used to be a person.")
	camp.shot(Vector3(18.0, 1.75, 2.9), Vector3(18.75, 1.72, 0), 6.5)
	await say("Someone who sold their shadow.")
	await say("Without a shadow, the world forgets you. Then you forget yourself.")
	await say("What's left is called a Husk.")
	story.scene(false)
