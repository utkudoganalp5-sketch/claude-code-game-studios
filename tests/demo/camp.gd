extends DemoClip
## The camp at the start of the story, walked through in twelve seconds. Clips: camp.


func _initialize() -> void:
	call(OS.get_cmdline_user_args()[0])


func camp() -> void:
	await open(1, 1, Vector2(150, 456))
	await wait(0.4)
	action()
	await wait(2.0)
	await go(0.45, func() -> bool: return hero.global_position.x > 560.0, 6.0)
	await wait(1.0)
	await go(1.0, func() -> bool: return hero.global_position.x > 1000.0, 4.0)
	await done()
