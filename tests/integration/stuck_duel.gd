extends SceneTree
## Someone who does not understand the shadow duel: sways about, never strikes, dies. Help must be
## shown and spoken, again and again.
## Run: godot --fixed-fps 60 -s res://tests/integration/stuck_duel.gd


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	_play()


func _play() -> void:
	var main: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.save.path = "user://robot_%d.json" % OS.get_process_id()
	for i: int in 20:
		await physics_frame
	main.save.begin_chapter(5)
	main.save.checkpoint = 7
	main.start(false)
	var said: Array[String] = []
	var spoken := [0]
	var deaths := [0]
	main.chapter.died.connect(func() -> void: deaths[0] += 1)
	main.chapter.hint_wanted.connect(func(text: String) -> void:
		said.append(text)
		if main._sounds.is_speaking() and main._sounds.line == text:
			spoken[0] += 1)
	var way := 1.0
	for i: int in 60 * 150:
		var x: float = main.chapter.player.global_position.x
		if x > 11500.0:
			way = -1.0
		elif x < 10800.0:
			way = 1.0
		Input.action_release(&"move_left" if way > 0.0 else &"move_right")
		Input.action_press(&"move_right" if way > 0.0 else &"move_left", 0.5)
		await physics_frame
	print("helped=%d spoken=%d deaths=%d kinds=%d" % [said.size(), spoken[0], deaths[0], _kinds(said)])
	for text: String in said:
		print("  ", text)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save.path))
	quit(0 if said.size() >= 4 and spoken[0] >= 4 else 1)


func _kinds(said: Array[String]) -> int:
	var seen: Dictionary[String, bool] = {}
	for text: String in said:
		seen[text] = true
	return seen.size()
