class_name PlaceGale
extends PlaceCity
## The street of the great wind: barred doors, and walls to hide behind while it blows.

const ZONE := Vector2(8.6, 31.4)
const WALLS: Array[float] = [12.5, 18.0, 23.5, 29.0]
const CALM := 3.5
const BLOW := 3.0
const LEE := 2.3
const PUSH := 3.1
## Seconds in the open at full roar before it bites.
const PATIENCE := 1.3

var _bare: float = 0.0


func build() -> void:
	city()
	camp._pennants(Vector3(9.4, 3.5, -2.5), Vector3(20.4, 4.9, -4.0), 16)
	camp._pennants(Vector3(20.4, 4.9, -4.0), Vector3(32.0, 3.5, -2.5), 16)


func enter() -> void:
	story.scene(true)
	camp.shot(Vector3(4.0, 4.6, 19.0), Vector3(8.0, 5.4, -12.0), 0.0)
	screen.fade(0.0, 3.0)
	screen.card("CHAPTER 4", "The Buried City")
	camp.shot(Vector3(-3.6, 2.2, 10.5), Vector3(-4.6, 1.5, 0.0), 19.0)
	await say("In the well, you found a memory Eli had sold: the day he saved your life.")
	screen.card("", "")
	await say("He doesn't remember it any more. You do.")
	await say("Under the desert lies a city that no map remembers.")
	await say("No birds. No voices. Only the wind, going from door to door.")
	await say("It's so quiet. Where did everyone go?", "You")
	story.scene(false)


func restore(from: float) -> void:
	super(from)
	clock = 0.0
	_bare = 0.0
	hero.kneel = false


## The wind at a moment from now: 0 in the calm, 1 at full roar.
func blow_at(ahead: float) -> float:
	var at := fmod(clock + ahead, CALM + BLOW)
	return clampf(minf((at - CALM) / 0.5, (CALM + BLOW - at) / 0.5), 0.0, 1.0)


## Behind a wall it is still. The wind comes from the right.
func is_sheltered(x: float) -> bool:
	return WALLS.any(func(w: float) -> bool: return w - x > -0.2 and w - x < LEE)


func in_zone(x: float) -> bool:
	return x > ZONE.x and x < ZONE.y


func tick(delta: float) -> void:
	var x := hero.position.x
	strength = move_toward(strength, blow_at(0.0) * (1.0 if in_zone(x) else 0.25), delta * 2.4)
	super(delta)
	if story.busy:
		return
	var safe := is_sheltered(x)
	var bare := strength > 0.35 and in_zone(x) and not safe and hero.state != Hero3D.State.DEAD
	if bare:
		var to := x - PUSH * strength * delta
		if not camp.course.is_blocked(to, hero.position.y, hero.tall, Figure3D.HALF):
			hero.position.x = to
	_bare = _bare + delta * strength if bare else 0.0
	if _bare > PATIENCE:
		_bare = 0.0
		hero.take_hit(x + 3.0)
	# Whoever waits behind a wall ducks by himself.
	hero.kneel = strength > 0.3 and safe and in_zone(x) and hero.grounded and absf(hero.velocity.x) < 0.2
	if x > 8.0 and hero.grounded and story.once("wind"):
		_meet_wind()


func _meet_wind() -> void:
	story.scene(true)
	clock = CALM
	camp.shot(Vector3(13.0, 3.0, 12.5), Vector3(13.6, 1.7, 0), 2.0)
	sounds.cue(&"gust")
	await say("The great wind still walks these streets.")
	await say("When it blows, get behind a wall. When it rests, run.")
	clock = 0.0
	story.scene(false)
	story.hint("gusts")


func answered(_id: String) -> void:
	var people: Array[Echo3D] = []
	for i: int in 3:
		var who := camp.add_figure([1.16, 1.0, 0.6][i])
		who.appear(-0.2 + i * 0.62, 1.0, -0.35)
		people.append(who)
	camp.shot(Vector3(1.0, 1.6, 6.0), Vector3(0.7, 1.05, 0), 1.5)
	await wait(1.4)
	for who: Echo3D in people:
		who.kneel = true
	sounds.cue(&"gust")
	await say("They barred their doors and waited for the wind to pass.")
	for who: Echo3D in people:
		who.vanish()
	sounds.cue(&"dissolve")
	await say("It never did.")
	story.scene(false)


func robot(p: Pilot) -> bool:
	var x := hero.position.x
	if not in_zone(x + 1.0) or x > ZONE.y - 1.0:
		return false
	var phase := fmod(clock, CALM + BLOW)
	if is_sheltered(x) or x < ZONE.x:
		if phase < 0.15 or phase > 1.5: # goes when a whole calm lies ahead
			p._move(0.0)
			await p._step()
			return true
	return false
