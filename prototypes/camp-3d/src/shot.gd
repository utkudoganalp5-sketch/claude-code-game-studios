extends SceneTree
# stills: args x want orbit near name
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var c: Camp3D = load("res://camp.tscn").instantiate(); root.add_child(c)
	await process_frame
	c.set_process(false); root.scaling_3d_scale = 1.0
	for i in range(0, a.size() - 1, 5):
		c._hero.position.x = float(a[i]); c._look.x = float(a[i]) + 1.1; c._orbit = float(a[i+2]); c._orbit_goal = c._orbit; c._near = float(a[i+3]); c._near_goal = c._near
		RenderingServer.render_loop_enabled = false
		for k in 50 + i * 3:
			c._hero.want = float(a[i+1]); c._drag = c._hero.want; await physics_frame
		RenderingServer.render_loop_enabled = true
		await process_frame; await process_frame; await process_frame
		root.get_texture().get_image().save_png(a[i+4])
	quit()
