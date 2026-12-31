extends SceneTree
## Tries what a phone does to a game: a call in the middle of play, saving power, a slow chip. Run headless.
func _initialize() -> void:
	DirAccess.remove_absolute("user://look.cfg"); var c = load("res://camp.tscn").instantiate(); root.add_child(c); await process_frame
	var s: Screen = c.find_children("*","CanvasLayer",true,false).filter(func(n): return n is Screen)[0]
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); print("title: paused=", paused, " want false")
	s.play_mode(true); Input.action_press(&"move_right"); s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	print("play: paused=", paused, " want true; still walking=", Input.is_action_pressed(&"move_right"), " want false")
	s.close_pause(); print("back: paused=", paused)
	c.may_change = true
	for i in 12: c._suit(30.0); c.fit_sharpness() # a device that saves power
	print("power saving keeps sharp: ", c.sharp == 0)
	DirAccess.remove_absolute("user://look.cfg"); c = load("res://camp.tscn").instantiate(); root.add_child(c); await process_frame
	c.may_change = true; var r := 28.0
	for i in 30: c._suit(r); c.fit_sharpness(); r = minf(60.0, 28.0 * 4.4e6 / c.SHARP[c.sharp])
	print("slow device settles at step ", c.sharp, ", ", int(r), " fps")
	DirAccess.remove_absolute("user://look.cfg"); c = load("res://camp.tscn").instantiate(); root.add_child(c); await process_frame
	c.may_change = false
	for i in 9: c._suit(51.0)
	print("in play it waits for black: ", c.sharp == 0 and c._wish == 1); c.fit_sharpness(); print("then: ", c.sharp); DirAccess.remove_absolute("user://look.cfg"); quit()
