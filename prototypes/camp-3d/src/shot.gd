extends SceneTree
## Plays the chapter with the robot, prints what happens, and takes stills at the given seconds.
## Args: <folder> <place to begin> <second> <second> ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false # needs --fixed-fps; only stills are drawn
	var c: Camp3D = load("res://camp.tscn").instantiate()
	root.add_child(c)
	await process_frame
	c.set_process(false)
	root.scaling_3d_scale = 1.0
	var story: Story = c.get_children().filter(func(n: Node) -> bool: return n is Story)[0]
	var stills: Array[float] = []
	for s: String in a.slice(2):
		stills.append(float(s))
	c.hero.died.connect(func() -> void: print("hero died at x=%.1f y=%.1f" % [c.hero.position.x, c.hero.position.y]))
	var t := 0
	var was := ""
	story.start(true)
	if a[1] != "evening":
		await create_timer(1.0, false, true).timeout
		story.go(a[1])
	while t < 60 * 260 and not story.over and not (a[0] == "-" and t > 200 and was != a[1] and was != ""):
		await physics_frame
		t += 1
		if was != story.place_name:
			was = story.place_name
			print("%.0fs -> %s" % [t / 60.0, was])
		if t % 300 == 0:
			var angry := c.foes.map(func(f: Husk3D) -> String: return "%s%d:%.0f" % [f.brain.state, f.brain.health, f.position.x] if f.visible else "x")
			print("%.0fs x=%.1f y=%.1f st=%d hp=%d busy=%s foes=%s echo=%.1f" % [t / 60.0, c.hero.position.x, c.hero.position.y, c.hero.state, c.hero.health, story.busy, angry, c.echo.position.x if c.echo.visible else 0.0])
		if not stills.is_empty() and t / 60.0 >= stills[0]:
			RenderingServer.render_loop_enabled = true
			for i: int in 3:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s_%03d.png" % [a[0], a[1], int(stills.pop_front())])
			RenderingServer.render_loop_enabled = false
			if stills.is_empty():
				break
	print("over=", story.over, " after ", t / 60.0)
	quit()
