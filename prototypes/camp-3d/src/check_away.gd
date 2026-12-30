extends SceneTree
## Tries what a phone does to a game: a call in the middle of play, saving power, a slow chip. Run headless.
func _initialize() -> void:
	var c = load("res://camp.tscn").instantiate(); root.add_child(c); await process_frame
	var s: Screen = c.find_children("*","CanvasLayer",true,false).filter(func(n): return n is Screen)[0]
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); print("title: paused=", paused, " want false")
	s.play_mode(true); Input.action_press(&"move_right"); s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	print("play: paused=", paused, " want true; still walking=", Input.is_action_pressed(&"move_right"), " want false")
	s.close_pause(); print("back: paused=", paused)
	c._pixels = 2.0e6
	for i in 12: c._suit(30.0) # a device that saves power
	print("power saving keeps sharp: ", c._pixels >= 1.1e6)
	c._held_sharp = 0; c._was_rate = 0.0; c._pixels = 2.0e6; var r := 28.0
	for i in 8: c._suit(r); r = minf(60.0, 28.0 * 2.0e6 / c._pixels)
	print("slow device settles at ", int(c._pixels), " points, ", int(r), " fps"); quit()
