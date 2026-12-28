extends SceneTree
## Dumps every WorldProp as a plain silhouette, for tools/art/paint.py: origin (750, 1050).
## Run: godot -s res://tools/art/dump_props.gd -- <raw dir>
func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for k: int in WorldProp.Kind.size():
		var big := k in [WorldProp.Kind.CITY, WorldProp.Kind.PALACE, WorldProp.Kind.WALL]
		var f := 1.0 if big else 2.0
		var v := SubViewport.new(); v.size = Vector2i(1500, 1100); v.transparent_bg = true; v.msaa_2d = Viewport.MSAA_8X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var p := WorldProp.new(); p.kind = k; p.raw = true; p.position = Vector2(750, 1050); p.scale = Vector2.ONE * f
		v.add_child(p); root.add_child(v)
		for i: int in 3: await process_frame
		v.get_texture().get_image().save_png("%s/%02d.png" % [out, k])
		v.free()
	quit()
