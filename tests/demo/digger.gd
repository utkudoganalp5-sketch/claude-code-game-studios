extends DemoClip
## Shows the Digger. Clips: run, stop, sneak, strike.

const LIGHT := 11870.0


func _initialize() -> void:
	call(OS.get_cmdline_user_args()[0])


func _digger() -> Digger:
	for foe: Node in main.chapter._foes.get_children():
		if foe is Digger:
			return foe as Digger
	return null


func _gap() -> float:
	return _digger().global_position.x - hero.global_position.x


func _trembles() -> bool:
	return _digger().brain.state == SusuzBrain.State.WINDUP


func _hurt() -> bool:
	return hero.health < hero.full_health()


func _meet(digger_at: float, from: float) -> void:
	await open(2, 7, Vector2(from, 456))
	for id: String in ["digger", "fight", "counter", "roll"]:
		main.chapter._seen[id] = true
	_digger().global_position.x = digger_at
	_digger().reset_physics_interpolation()
	main.chapter.camera.zoom = Vector2.ONE * 1.35
	main.chapter.camera.snap()
	await wait(0.3)
	action()


func run() -> void:
	await _meet(12080.0, 11700.0)
	say("1. Koşarsan Kazıcı seni duyar")
	await wait(1.2)
	await go(1.0, _hurt, 5.0)
	say("Varacağın yere nişan alır ve fırlar")
	await done()


func stop() -> void:
	await _meet(12080.0, 11700.0)
	say("2. Kum titreyince dur: ıskalar")
	await wait(1.2)
	await go(1.0, _trembles, 5.0)
	slow(0.5)
	await wait(0.6)
	slow(1.0)
	await wait(1.0)
	await done()


func sneak() -> void:
	await _meet(12000.0, 11860.0)
	say("3. Yavaş yürü: seni hiç duymaz")
	await wait(0.8)
	await go(0.4, func() -> bool: return _gap() < -120.0, 6.0)
	await done()


func strike() -> void:
	await _meet(12080.0, LIGHT)
	say("4. Işığa çek: zıpla ki sesini duysun")
	await wait(1.2)
	var told := false
	for i: int in 60 * 14:
		var foe := _digger()
		if foe == null or foe.brain.state == SusuzBrain.State.DISSOLVE:
			break
		var lit: bool = main.chapter._is_lit(foe.global_position + Vector2(0, -50))
		if _trembles() and absf(_gap()) < 110.0:
			press(-1.0 if _gap() > 0.0 else 1.0)
			await tap(&"roll")
			await wait(0.45)
			press(0.0)
		elif foe.can_be_hit() and lit:
			if not told:
				say("Dışarıdayken ve ışıktayken vur")
				told = true
			await go(signf(_gap()), func() -> bool: return absf(_gap()) < 74.0, 1.0)
			press(signf(_gap()) * 0.5)
			await wait(0.05)
			press(0.0)
			await tap(&"attack")
			await wait(0.42)
		elif absf(hero.global_position.x - LIGHT) > 30.0:
			await go(signf(LIGHT - hero.global_position.x) * 0.4, func() -> bool: return absf(hero.global_position.x - LIGHT) < 24.0 or _trembles(), 2.0)
		elif not _trembles() and hero.is_on_floor():
			await tap(&"jump")
			await wait(0.5)
		else:
			await wait(0.05)
	await done()
