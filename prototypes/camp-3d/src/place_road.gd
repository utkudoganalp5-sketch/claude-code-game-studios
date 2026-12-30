class_name PlaceRoad
extends PlaceNight
## The caravan's road by night: where Eli fell, and a bridge of sand that only holds in moonlight.

var bridge: SandBridge3D
var glass: Mirror3D


func build() -> void:
	moonlight(-4.6, 1.9)
	moonlight(5.4, 1.5)
	moonlight(30.0, 2.0)
	glass = mirror(14.2, [Vector2(-3.4, 1.4), Vector2(8.2, 4.0)])
	bridge = SandBridge3D.new(camp, 19.0, 25.8)
	story.meet(camp.add_foe(Vector2(33.6, 0)))


func enter() -> void:
	story.scene(true)
	camp.shot(Vector3(-1.0, 2.0, 16.0), Vector3(-3.5, 5.4, -10.0), 0.0)
	screen.fade(0.0, 2.6)
	screen.card("CHAPTER 2", "The Caravan Road")
	camp.shot(Vector3(-4.4, 1.9, 8.5), Vector3(-4.6, 1.3, 0.0), 17.0)
	await say("Eli sold his shadow to pay for your medicine.")
	screen.card("", "")
	await say("Now the Shadow Caravan is taking him east, and with every mile he remembers less.")
	await say("The caravan travels by night.")
	await say("Because at night, nobody looks down to see what's missing.")
	await say("Hold on, Eli. I'm coming for you.", "You")
	story.scene(false)


func restore(_from: float) -> void:
	reset_mirrors()


func tick(delta: float) -> void:
	super(delta)
	bridge.tick(delta)
	if hero.position.x > 12.4 and story.once("glass"):
		story.hint("mirror")


func answered(id: String) -> void:
	match id:
		"trail":
			echo.appear(-0.9, 1.0)
			camp.shot(Vector3(1.4, 1.5, 6.2), Vector3(0.6, 0.9, 0), 1.5)
			await wait(1.0)
			echo.walk_to(0.5, 0.8)
			await wait(1.8)
			echo.kneel = true
			await say("He fell to his knees. He hadn't slept in three days.")
			await say("They lifted him onto the cart. Goods must arrive undamaged.")
			echo.vanish()
			camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.4)
			await say("They carried him off like a sack of grain.", "You")
			story.scene(false)
		"ledge":
			bridge.wake()
			sounds.cue(&"whisper")
			camp.shot(Vector3(21.6, 2.6, 12.5), Vector3(21.6, 0.9, 0), 1.4)
			await wait(2.4)
			story.scene(false)
			story.hint("bridge")


func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if not story.is_read("ledge") or x < 11.5 or x > 18.9 or not hero.grounded:
		return false
	if await robot_turns(p, glass, 1):
		return true
	if x > 17.6 and not bridge._blocks.all(func(b: Course.Block) -> bool: return b.solid):
		p._move(0.0)
		await p._step()
		return true
	return false
