class_name PlaceGuard
extends PlaceNight
## One Collector that never turns away, a brother of sand to hold its eye, and something that listens under the ground.

const BAIT_AT := 4.8

var guard: Collector3D
var digger: Digger3D
var glass: Mirror3D
var _crusts: Array[Crust3D] = []
var _again: float = 0.0


func build() -> void:
	moonlight(7.7, 2.4)
	moonlight(28.0, 1.7)
	moonlight(44.0, 1.8)
	glass = mirror(2.6, [Vector2(-2.6, 1.0), Vector2(BAIT_AT - 2.6, 0.95)])
	guard = Collector3D.new(camp, sounds, Vector2(11.4, 11.4), -1.0)
	guard.took.connect(_took)
	guard.began.connect(func(who: Figure3D) -> void:
		if who == hero:
			story.hint("pull"))
	for x: float in [17.96, 19.4, 20.84]:
		var c := Crust3D.new(camp, sounds, x)
		add_child(c)
		_crusts.append(c)
	digger = Digger3D.new(camp, sounds, Vector2(23.8, 38.6))
	add_child(digger)


func _took(who: Figure3D) -> void:
	if who == hero:
		hero.lose()
	else:
		echo.vanish()
		_again = 2.6


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	if from < 12.0:
		reset_mirrors()
		guard.restart()
	digger.restart()
	for c: Crust3D in _crusts:
		c.reset()


func tick(delta: float) -> void:
	super(delta)
	var x := hero.position.x
	guard.tick(delta)
	digger.tick(delta)
	for c: Crust3D in _crusts:
		c.tick(delta)
	if story.is_read("decoy") and x < 14.0 and not echo.visible:
		_again -= delta
		if _again < 0.0:
			_stand()
	elif x > 14.0 and echo.visible:
		echo.vanish()
	if x > 1.0 and x < 6.0 and not story.is_read("decoy") and story.once("bar"):
		story.hint("unread")
	if x > 21.9 and hero.grounded and hero.position.y > -0.1 and story.once("digger"):
		_warn()


func _warn() -> void:
	story.scene(true)
	camp.shot(Vector3(31.0, 2.0, 9.5), Vector3(31.5, 0.6, 0), 1.8)
	digger.position.x = 32.5
	sounds.cue(&"quake")
	camp.shake = 0.35
	await wait(2.6)
	story.scene(false)
	story.hint("digger")


func _stand() -> void:
	echo.appear(BAIT_AT, 1.0)
	echo.holds = true


func answered(id: String) -> void:
	if id == "decoy":
		_stand()
		camp.shot(Vector3(5.4, 2.4, 12.0), Vector3(5.6, 1.5, 0), 1.4)
		await wait(2.0)
		story.scene(false)
		story.hint("decoy")


# --- the robot

func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if x < 4.0 and story.is_read("decoy"):
		if await robot_turns(p, glass, 1):
			return true
		if guard.prey != echo or guard.pulled > 0.25:
			p._move(0.0)
			await p._step()
			return true
	return false


func robot_pace(x: float) -> float:
	return 0.5 if x > 22.2 and x < 39.2 else 1.0
