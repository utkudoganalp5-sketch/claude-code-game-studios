extends SceneTree
## Walks up to every carved animal, digs it out with the staff, and checks a rolled-through blow.
## Run: godot --headless --fixed-fps 60 -s res://tests/integration/keepsakes.gd. Exit code 0 when all pass.

var _bad: int = 0


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	_run()


func _check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	_bad += int(not ok)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)


func _run() -> void:
	await process_frame # the tree must stand before the game joins it
	for number: int in range(1, 7):
		var main := (load("res://src/main.tscn") as PackedScene).instantiate() as Main
		root.add_child(main)
		current_scene = main
		main.save.path = "user://toys_%d.json" % OS.get_process_id()
		main.save.keepsakes.clear()
		main.save.begin_chapter(number)
		main.save.checkpoint = 1
		main.start(false)
		await _frames(10)
		var chapter := main.chapter
		for toy: Keepsake in chapter.get_children().filter(func(n: Node) -> bool: return n is Keepsake):
			var id := toy.id
			chapter.player.revive(toy.global_position + Vector2(-60, -6))
			await _frames(20)
			var gap := chapter.player.global_position.y - toy.global_position.y
			_check(chapter.player.is_on_floor() and absf(gap) < 14.0, "ch%d %s stands on open ground (%.0f)" % [number, id, gap])
			var crowd := chapter._spots.values().any(func(s: TraceSpot) -> bool: return absf(s.global_position.x - toy.global_position.x) < 130.0)
			for other: Node in get_nodes_in_group(&"struck_by_staff"):
				crowd = crowd or (other != toy and (other as Node2D).global_position.distance_to(toy.global_position) < 150.0)
			_check(not crowd, "ch%d %s has room" % [number, id])
			chapter.player.facing = 1.0
			await _tap(&"attack")
			await _frames(30)
			_check(id in main.save.keepsakes, "ch%d %s is dug out" % [number, id])
		if number == 1:
			await _slip(chapter)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save.path))
		main.queue_free()
		await _frames(3)
	print("bad=%d" % _bad)
	quit(int(_bad > 0))


## A roll through the blow at its last moment: no wound, a slower world, an open foe.
func _slip(chapter: Chapter) -> void:
	var foe := chapter._foes.get_child(0) as Susuz
	chapter.player.revive(foe.global_position + Vector2(-70, 0))
	chapter.player._safe = 0.0
	foe.brain.go(SusuzBrain.State.CHASE)
	for i: int in 200:
		await _frames(1)
		if foe.brain.state == SusuzBrain.State.WINDUP and foe.brain.time_in_state > foe.tuning.windup_time - 0.07:
			break
	Input.action_press(&"move_right")
	Input.action_press(&"roll")
	var slow := 1.0
	for i: int in 24:
		await _frames(1)
		slow = minf(slow, Engine.time_scale)
	Input.action_release(&"roll")
	Input.action_release(&"move_right")
	_check(slow < 1.0, "a rolled-through blow slows the world")
	_check(chapter.player.health == chapter.player.full_health(), "and does not wound")
	await create_timer(0.6, true, false, true).timeout
	_check(Engine.time_scale == 1.0, "and the world goes on")
