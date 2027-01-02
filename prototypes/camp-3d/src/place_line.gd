class_name PlaceLine
extends PlaceCity
## The longest line: where the city sold its shadows, those who still stand in it, and the one under the square.

const SLEEP := Vector2(7.4, 26.0)

var digger: Digger3D


func build() -> void:
	city()
	camp._pennants(Vector3(8.4, 4.9, -3.6), Vector3(24.3, 6.2, -5.0), 22)
	for x: float in [12.4, 14.8, 17.0, 19.4, 21.8, 24.2]:
		story.meet(camp.add_foe(Vector2(x, 0)))
	digger = Digger3D.new(camp, sounds, Vector2(30.0, 41.6))
	add_child(digger)


func restore(from: float) -> void:
	super(from)
	digger.restart()


func tick(delta: float) -> void:
	super(delta)
	if not story.busy:
		digger.tick(delta)
	var x := hero.position.x
	if x > 27.0: # out of the street they lose you
		for foe: Husk3D in camp.foes:
			if foe.brain.state == SusuzBrain.State.CHASE:
				foe.brain.go(SusuzBrain.State.SEARCH)
			if foe.brain.state == SusuzBrain.State.SEARCH:
				foe.brain.go(SusuzBrain.State.DORMANT)
	if x > 4.6 and hero.grounded and story.once("sleepers"):
		_meet_sleepers()
	elif x > 25.6 and hero.grounded and story.once("sorry"):
		say("If I'd never been sick, he'd still be home.", "You")
	elif x > 28.6 and hero.grounded and story.once("under"):
		story.hint("under")


func _meet_sleepers() -> void:
	story.scene(true)
	camp.shot(Vector3(9.6, 1.9, 7.6), Vector3(14.0, 0.8, -0.6), 2.2)
	await say("They're all still here. An entire city of Husks.")
	await say("Don't wake them.")
	story.scene(false)
	story.hint("asleep")


## One by one they step up to the table, and leave their shadows there.
func answered(_id: String) -> void:
	var merchant := camp.prop("Merchant", true)
	var look := merchant.material_override as ShaderMaterial
	merchant.position = Vector3(1.55, 0, -1.75)
	merchant.rotation.y = -PI * 0.5
	look.set_shader_parameter("gone", 1.0)
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("gone", k), 1.0, 0.0, 1.6)
	var line: Array[Echo3D] = []
	for i: int in 4:
		var who := camp.add_figure([1.12, 0.96, 1.2, 0.62][i])
		who.appear(0.9 - i * 0.85, 1.0, -0.25)
		line.append(who)
	camp.shot(Vector3(0.9, 1.9, 7.0), Vector3(0.9, 1.0, -0.4), 1.8)
	await wait(1.8)
	await say("No shadow, no name. No name, and the wind can't find you. Who's next?", "The merchant")
	sounds.cue(&"pull")
	create_tween().tween_property(line[0], "dark", 0.0, 1.8)
	await wait(0.9)
	line[0].walk_to(3.4, 1.0)
	for i: int in range(1, 4):
		line[i].walk_to(0.9 - (i - 1) * 0.85, 0.9)
	create_tween().tween_property(line[1], "dark", 0.0, 2.6).set_delay(1.6)
	await say("One by one, they stepped up. And one by one, they were safe. And nobody at all.")
	for who: Echo3D in line:
		who.vanish()
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("gone", k), 0.0, 1.0, 1.4)
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.4)
	await say("The Husks... They were all just trying to survive.", "You")
	merchant.queue_free()
	story.scene(false)


func robot_pace(x: float) -> float:
	return 0.5 if (x > SLEEP.x - 2.6 and x < SLEEP.y) or (x > 28.0 and x < 42.0) else 1.0
