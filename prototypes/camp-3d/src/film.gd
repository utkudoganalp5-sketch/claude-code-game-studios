extends SceneTree
## Films the robot's play: godot --write-movie out.avi --fixed-fps 30 -s res://src/film.gd
func _initialize() -> void:
	var c: Camp3D = load("res://camp.tscn").instantiate()
	root.add_child(c)
	await process_frame
	var story: Story = c.get_children().filter(func(n: Node) -> bool: return n is Story)[0]
	await create_timer(1.2).timeout
	story.start(true)
	while not story.over:
		await process_frame
	await create_timer(3.0).timeout
	quit()
