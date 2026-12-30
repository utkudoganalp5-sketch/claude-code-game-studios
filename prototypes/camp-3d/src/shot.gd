extends SceneTree
## Plays the scene with the robot, prints what happens, and takes stills at the given seconds.
## Args: <folder> <second> <second> ...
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
	for s: String in a.slice(1):
		stills.append(float(s))
	c.husk.gone.connect(func() -> void: print("husk gone at ", Engine.get_physics_frames() / 60.0, " health ", c.hero.health))
	c.hero.died.connect(func() -> void: print("hero died"))
	var t := 0
	var last := -99.0
	while t < 60 * 130 and not story.over:
		await physics_frame
		t += 1
		if t == 30:
			story.start(true)
		if t % 180 == 0:
			print("%.0fs x=%.1f y=%.2f state=%d husk=%d/%.1f echo=%.1f" % [t / 60.0, c.hero.position.x, c.hero.position.y, c.hero.state, c.husk.brain.state, c.husk.position.x, c.echo.position.x])
		if not stills.is_empty() and t / 60.0 >= stills[0]:
			RenderingServer.render_loop_enabled = true
			for i: int in 3:
				await process_frame
			root.get_texture().get_image().save_png("%s/t%03d.png" % [a[0], int(stills.pop_front())])
			RenderingServer.render_loop_enabled = false
	print("over=", story.over, " after ", t / 60.0)
	quit()
