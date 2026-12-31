extends SceneTree
## Films the robot's play of one place, from its first to its last moment. Example:
## godot --write-movie out.avi --fixed-fps 24 -s res://src/film.gd -- well
## Two more numbers film only from one second to another; the rest passes undrawn (cut it off afterwards).
func _initialize() -> void:
	var only: String = (OS.get_cmdline_user_args() + PackedStringArray(["camp"]))[0]
	var c: Camp3D = load("res://camp.tscn").instantiate()
	root.add_child(c)
	await process_frame
	c.set_process(false) # full sharpness, however slowly it draws
	root.scaling_3d_scale = 1.0
	var story: Story = c.get_children().filter(func(n: Node) -> bool: return n is Story)[0]
	story.screen.rate.visible = false
	if only == "title": # eight seconds of the first screen
		await create_timer(8.0).timeout
		quit()
		return
	if only == "evening":
		await create_timer(2.0).timeout
		story.start(true)
	else:
		story.screen.card("", "")
		story.screen.menu([])
		story.screen._fade.color.a = 1.0
		story.pilot = Pilot.new(story)
		story.add_child(story.pilot)
		story.go(only)
	while story.place_name != only:
		await process_frame
	var span := OS.get_cmdline_user_args().slice(1)
	var frame := 0
	while story.place_name == only and not story.over:
		if span.size() == 2:
			RenderingServer.render_loop_enabled = frame >= float(span[0]) * 24.0
			if frame > float(span[1]) * 24.0:
				print("cut from ", Engine.get_process_frames() - (float(span[1]) - float(span[0])) * 24.0)
				quit()
				return
		frame += 1
		await process_frame
	if story.over:
		await create_timer(4.0).timeout
	quit()
