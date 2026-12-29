extends DemoClip
## Shows how a Husk bars the way and what the roll is for.
## Clips: run, early, through, counter, sneak, gate.

const HUSK := 7040.0
const LIGHT := 7400.0


func _initialize() -> void:
	call(OS.get_cmdline_user_args()[0])


func _husk() -> Susuz:
	return main.chapter._foes.get_child(0) as Susuz


func _gap() -> float:
	return _husk().global_position.x - hero.global_position.x


func _arm(share: float) -> bool:
	var brain := _husk().brain
	return brain.state == SusuzBrain.State.WINDUP and brain.time_in_state >= brain._tuning.windup_time * share


func _meet(husk_at: float, from: float, silent: bool = true) -> void:
	await open(1, 7, Vector2(from, 456))
	main.chapter._seen["first_susuz"] = true
	if silent: # the caption speaks here, not the hints
		for id: String in ["fight", "through", "counter", "roll", "quiet"]:
			main.chapter._seen[id] = true
	_husk().global_position.x = husk_at
	_husk().reset_physics_interpolation()
	main.chapter.camera.zoom = Vector2.ONE * 1.35
	main.chapter.camera.snap()
	await wait(0.3)
	action()


func run() -> void:
	await _meet(HUSK, 6760.0)
	say("1. Koşarak geçmek: artık mümkün değil")
	await wait(1.4)
	await go(1.0, func() -> bool: return hero.health < hero.full_health(), 5.0)
	say("Husk yolu kapatır ve vurur")
	await done()


func early() -> void:
	await _meet(HUSK, 6760.0)
	say("2. Erken yuvarlanmak: çarpıp geri sekersin")
	await wait(1.4)
	await go(1.0, func() -> bool: return _gap() < 125.0)
	slow(0.5)
	press(1.0)
	await tap(&"roll")
	await wait(0.6)
	slow(1.0)
	press(0.0)
	await done()


func through() -> void:
	await _meet(HUSK, 6760.0)
	say("3. Kolunu kaldırınca yuvarlan: altından geç")
	await wait(1.4)
	await go(1.0, func() -> bool: return _arm(0.45))
	slow(0.45)
	press(1.0)
	await tap(&"roll")
	await wait(0.5)
	slow(1.0)
	await wait(0.6)
	press(0.0)
	await done()


func counter() -> void:
	await _meet(LIGHT, LIGHT - 270.0)
	say("4. Tam vururken yuvarlan: Husk sendeler")
	await wait(1.4)
	await go(1.0, func() -> bool: return _arm(0.84))
	slow(0.45)
	press(1.0)
	await tap(&"roll")
	await wait(0.42)
	slow(1.0)
	say("Işıkta: ilk darbe iki kat, ikincisi bitirir")
	for blow: int in 2:
		await go(signf(_gap()), func() -> bool: return absf(_gap()) < 74.0, 1.5)
		press(signf(_gap()) * 0.5)
		await wait(0.05)
		press(0.0)
		await tap(&"attack")
		await wait(0.45)
	await wait(0.8)
	await done()


func sneak() -> void:
	await _meet(HUSK, 6900.0)
	say("5. Yavaş yürü: seni hiç duymaz")
	await wait(1.4)
	await go(0.4, func() -> bool: return _gap() < -110.0, 5.0)
	await done()


func gate() -> void:
	await _meet(6110.0, 6290.0)
	_husk().facing = 1.0
	say("6. Alçak geçit: yalnızca yuvarlanarak geçilir")
	await wait(1.4)
	_husk().brain.go(SusuzBrain.State.CHASE)
	await wait(0.4)
	await go(1.0, func() -> bool: return hero.global_position.x > 6334.0, 1.0)
	press(1.0)
	await tap(&"roll")
	await wait(0.75)
	press(0.0)
	say("Husk peşinden gelemez")
	await wait(2.6)
	await done()
