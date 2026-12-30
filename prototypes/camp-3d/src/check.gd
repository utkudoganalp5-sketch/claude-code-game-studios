extends SceneTree
## Tries what the robot never does: wrong answers, falls, closed gates, dying, saving, pausing. Arg: which.
var c: Camp3D
var s: Story
func w(t: float) -> void: await create_timer(t, false, true).timeout
func say(what: String, ok: bool) -> void: print("OK   " if ok else "FAIL ", what)
func at(x: float, y: float = 0.0) -> void:
	c.hero.position = Vector3(x, y, 0)
	c.hero.velocity = Vector2.ZERO
func hold(a: String, t: float) -> void:
	Input.action_press(a)
	await w(t)
	Input.action_release(a)
## Reads tracks as a player would, and answers right.
func read(id: String) -> void:
	at(float(s.data["readings"][id]["x"]))
	await w(0.3)
	await hold("interact", 0.1)
	await w(8.0)
	s.choose(int(s.data["readings"][id]["correct"]))
	await w(5.0)
func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	c = load("res://camp.tscn").instantiate()
	root.add_child(c)
	await process_frame
	s = c.get_children().filter(func(n: Node) -> bool: return n is Story)[0]
	await w(0.5)
	s.start(false)
	await w(1.0)
	match OS.get_cmdline_user_args()[0]:
		"road":
			s.go("road")
			await w(27.0)
			await hold("move_right", 5.0)
			say("cannot pass the wheel tracks unread (x=%.1f)" % c.hero.position.x, c.hero.position.x < 3.7)
			at(16.6)
			await w(0.4)
			var road := s.place as PlaceRoad
			road.glass.turn_to(1)
			await w(1.0)
			say("light alone builds no bridge", not road.bridge.awake)
			s._read["trail"] = true
			await read("ledge")
			await w(3.0)
			road.glass.turn_to(0)
			await w(2.0)
			at(18.0)
			await hold("move_right", 1.0)
			await w(3.5)
			say("the bridge drops you in the dark, and you come back (x=%.1f hp=%d)" % [c.hero.position.x, c.hero.health], c.hero.position.x < 16.0 and c.hero.health == 3)
			var foe := c.foes[0]
			at(33.0)
			foe.position.x = 34.0
			foe.brain.go(SusuzBrain.State.CHASE)
			foe.take_hit(33.0)
			say("a Husk in the dark takes no harm", foe.brain.health == 3)
			foe.position.x = 30.0
			foe.take_hit(33.0)
			say("a Husk in the moonlight does", foe.brain.health == 2)
		"market":
			s.go("market")
			await w(2.0)
			at(-2.0)
			await w(18.0) # it is introduced first
			var market := s.place as PlaceMarket
			market.watcher.position.x = 9.0
			market.watcher.facing = -1.0
			at(3.0)
			await w(1.0)
			say("standing in the light, it pulls (%.2f)" % market.watcher.pulled, market.watcher.prey == c.hero and c.hero.drag < 1.0)
			at(0.8)
			await w(0.4)
			say("the dark sets you free", market.watcher.prey == null and c.hero.drag == 1.0)
			market.watcher.position.x = 9.0
			market.watcher.facing = -1.0
			market.watcher.turning = 0.0
			at(3.0)
			await w(2.3)
			say("too long in the light is the end", c.hero.state == Hero3D.State.DEAD)
			await w(3.0)
			say("and you stand again (x=%.1f)" % c.hero.position.x, c.hero.health == 3 and c.hero.position.x < 1.0)
			at(18.0)
			await w(22.0) # the shelves
			at(35.1)
			s._read["scales"] = true
			market.one.turn_to(1)
			await w(3.0)
			say("one mirror is not enough", market.two.power > 0.9 and market.gate.opened == 0.0)
			market.two.turn_to(1)
			await w(3.0)
			say("two open the gate", market.gate.opened > 0.9)
			market.one.turn_to(0)
			await w(4.0)
			say("without light it closes again", market.gate.opened < 0.1)
			await hold("attack", 0.1)
			await w(0.8)
			say("the staff turns a mirror", market.one.aim == 1)
		"guard":
			s.go("guard")
			await w(3.0)
			var guard := s.place as PlaceGuard
			at(3.6)
			await hold("move_right", 4.0)
			say("nobody runs past the guard (x=%.1f st=%d)" % [c.hero.position.x, c.hero.state], c.hero.state == Hero3D.State.DEAD)
			await w(3.0)
			at(3.6)
			Input.action_press("move_right")
			for i: int in 8:
				await hold("roll", 0.1)
				await w(0.45)
			Input.action_release("move_right")
			say("nor rolls past (x=%.1f st=%d)" % [c.hero.position.x, c.hero.state], c.hero.position.x < 11.0)
			await w(4.0)
			await read("decoy")
			await w(3.0)
			at(1.5)
			await w(1.0)
			say("Eli in the dark holds nobody's eye", guard.guard.prey == null)
			guard.glass.turn_to(1)
			await w(2.6)
			say("Eli in the light does", guard.guard.prey == c.echo)
			await w(14.0)
			say("he rises again after he is taken", c.echo.visible and guard.guard.prey == c.echo)
			at(26.0)
			await w(4.0)
			var bitten: Array[bool] = [false]
			c.hero.died.connect(func() -> void: bitten[0] = true)
			await hold("sneak", 0.0)
			Input.action_press("move_right", 0.5)
			await w(3.0)
			Input.action_release("move_right")
			say("walking softly does not wake the Digger (x=%.1f)" % c.hero.position.x, not bitten[0] and not guard.digger.angry and c.hero.position.x > 28.0)
			await hold("move_right", 2.5)
			await w(1.0)
			say("running does, and it bites", bitten[0])
			await w(3.0)
			at(39.0)
			await w(0.3)
			await hold("move_right", 1.5)
			say("the slab stops whoever stands (x=%.1f)" % c.hero.position.x, c.hero.position.x < 40.4)
		"weigh":
			s.go("weigh")
			await w(3.0)
			at(-1.0)
			await w(15.0)
			var weigh := s.place as PlaceWeigh
			var big := weigh.weigher
			var full := big.brain.health
			at(-6.0)
			big.position.x = 8.0
			big.take_hit(6.0)
			say("in the dark the Weigher takes no harm", big.brain.health == full)
			weigh.mirrors[0].turn_to(1)
			await w(0.8)
			big.position.x = 5.2
			big.take_hit(4.0)
			big.position.x = 5.2
			big.take_hit(4.0)
			say("in the light it does (%d)" % big.brain.health, big.brain.health == full - 2)
			await w(0.2)
			say("and it strikes the mirrors dark", weigh.mirrors[0].aim == 0)
			c.hero.lose()
			await w(3.2)
			say("after a fall it is whole again (%d)" % big.brain.health, big.brain.health == full and c.hero.health == 3)
			at(21.0)
			await hold("move_right", 1.5)
			say("the gate is shut while it stands (x=%.1f)" % c.hero.position.x, c.hero.position.x < 23.2)
		"well":
			s.go("well")
			await w(2.0)
			await hold("move_right", 4.0)
			say("cannot pass unread tracks (x=%.1f)" % c.hero.position.x, c.hero.position.x < 3.1)
			at(0.6)
			await w(0.2)
			await hold("interact", 0.1)
			await w(7.0)
			var right: int = int(s.data["readings"]["well"]["correct"])
			s.choose((right + 1) % 3)
			await w(0.3)
			say("wrong answer keeps the question open", s._open == "well" and s.screen.choices[(right + 1) % 3].disabled and s.screen._head_sub.text.length() > 10)
			s.choose(right)
			await w(22.0)
			say("right answer opens the way", s.is_read("well") and not s.busy)
			at(7.0)
			await w(0.3)
			await hold("move_right", 3.0)
			say("ledge too high without the stone (x=%.1f y=%.1f)" % [c.hero.position.x, c.hero.position.y], c.hero.position.x < 8.8)
			at(15.0)
			await w(0.3)
			await hold("move_right", 0.55)
			await w(3.5)
			say("crust breaks when you stay, and you come back (x=%.1f hp=%d)" % [c.hero.position.x, c.hero.health], c.hero.position.x < 15.5 and c.hero.health == 3)
			at(22.5)
			await w(0.2)
			await hold("move_right", 0.8)
			await w(3.0)
			say("no bridge before reading (x=%.1f)" % c.hero.position.x, c.hero.position.x < 23.8 and c.hero.position.y > -0.1)
			await hold("interact", 0.1)
			paused = false
			s.screen._toggle_pause()
			var x := c.hero.position.x
			for i: int in 60: await physics_frame
			say("pause stops the game", paused and is_equal_approx(x, c.hero.position.x))
			s._picked(&"resume")
			say("resume", not paused)
			say("place remembered: " + s._saved(), s._saved() != "camp")
			s.title()
			await w(0.5)
			say("title offers Continue", s.screen._menu.get_child(0).text == "Continue")
			s._picked(&"go_on")
			await w(2.0)
			say("continue goes on from there", s.place_name != "camp" and not s.busy)
		"rest":
			s.go("rest")
			await w(2.0)
			s._read["caravan"] = true
			s._walls["caravan"].solid = false
			at(12.0)
			await w(0.2)
			await hold("move_right", 2.0)
			say("gate shut (x=%.2f)" % c.hero.position.x, c.hero.position.x < 13.1)
			at(9.5)
			await w(2.0)
			say("own weight opens it", s.place.gate.opened > 0.9)
			at(12.8)
			await w(3.0)
			say("it closes, never on you (x=%.2f open=%.2f)" % [c.hero.position.x, s.place.gate.opened], c.hero.position.x < 13.1)
			at(16.0)
			s.place.clock = 0.0
			await w(0.3)
			await hold("move_right", 0.7)
			await w(0.3)
			say("running in the calm wakes a sleeper", c.foes[0].brain.state != SusuzBrain.State.DORMANT)
			c.foes[0].visible = false
			at(21.0)
			s.place.clock = 5.6
			s.place.strength = 1.0
			await hold("move_right", 1.6)
			say("running in the wind does not (x=%.1f)" % c.hero.position.x, c.foes[1].brain.state == SusuzBrain.State.DORMANT)
			at(33.2)
			await w(9.0)
			say("guards leave you be while you read (hp=%d)" % c.hero.health, c.hero.health == 3)
			await hold("move_right", 1.5)
			await w(1.5)
			say("guards bar the way unread (x=%.1f)" % c.hero.position.x, c.hero.position.x < 37.0)
			c.hero.lose()
			await w(3.0)
			say("back after death (x=%.1f hp=%d)" % [c.hero.position.x, c.hero.health], c.hero.health == 3 and not s.busy and c.hero.state == 0)
			at(40.5)
			await w(0.1)
			await hold("move_right", 1.2)
			say("slab stops walking (x=%.2f)" % c.hero.position.x, c.hero.position.x < 41.4)
			Input.action_press("move_right")
			await hold("roll", 0.1)
			await w(0.7)
			Input.action_release("move_right")
			say("rolling goes under (x=%.2f)" % c.hero.position.x, c.hero.position.x > 42.0)
		"court":
			s.go("court")
			await w(2.0)
			at(-1.0)
			await w(8.0)
			say("giant wakes", c.foes[0].brain.state != SusuzBrain.State.DORMANT)
			await hold("move_right", 6.0)
			for i: int in 40:
				await w(1.0)
				if c.hero.state == Hero3D.State.DEAD: break
			say("standing still is deadly (hp=%d)" % c.hero.health, c.hero.health == 0)
			await w(3.0)
			say("fight starts over (hp=%d giant=%d x=%.1f)" % [c.hero.health, c.foes[0].brain.health, c.foes[0].position.x], c.hero.health == 3 and c.foes[0].brain.health == 7)
			at(20.0)
			await w(0.2)
			await hold("move_right", 3.0)
			say("no way out before it falls (x=%.1f)" % c.hero.position.x, c.hero.position.x < 25.1)
	quit()
