extends SceneTree
## Films the robot's play of one place, from its first to its last moment. Example:
## godot --write-movie out.avi --fixed-fps 24 -s res://src/film.gd -- well
func _initialize() -> void:
	var only: String = (OS.get_cmdline_user_args() + PackedStringArray(["camp"]))[0]
	var c: Camp3D = load("res://camp.tscn").instantiate()
	root.add_child(c)
	await process_frame
	c.set_process(false) # full sharpness, however slowly it draws
	root.scaling_3d_scale = 1.0
	var story: Story = c.get_children().filter(func(n: Node) -> bool: return n is Story)[0]
	story.screen.rate.visible = false
	if only == "camp":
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
	while story.place_name == only and not story.over:
		await process_frame
	if story.over:
		await create_timer(4.0).timeout
	quit()
