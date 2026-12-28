extends SceneTree
## Picture of the jungle. -- out=<png> hour=<h> x= z= yaw= pitch= up= q= seed= mist= rain= eyes= frames=
func _init() -> void:
	var a := {"out": "shot.png", "hour": 10.0, "x": 0.0, "z": 0.0, "yaw": 0.0, "pitch": -2.0, "up": 0.45, "q": 1, "seed": 7, "mist": 0.4, "rain": 0.0, "cloud": 0.1, "eyes": 1.0, "frames": 1, "w": 960, "h": 540}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if kv[0] == "out" else float(kv[1])
	_run.call_deferred(a)

func _run(a: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false  # Vulkan stills: draw only the frames asked for
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(a.w), int(a.h))
	var land := Land.new(int(a.seed))
	var w := World.new()
	root.add_child(w)
	var web := FoodWeb.load_file("res://data/food_web.json")
	w.setup(land, web, int(a.q), Forest.new(web, land, int(a.seed)))
	print("library ", Time.get_ticks_msec() - t0)
	var p := Vector3(a.x, 0, a.z)
	w.focus(p, true)
	print("world ", Time.get_ticks_msec() - t0, " chunks ", w.chunk_count())
	var at := Atmosphere.new()
	root.add_child(at)
	at.setup(int(a.q))
	at.apply(DayCycle.new(a.hour), {"rain": a.rain, "cloud": a.cloud, "wet": maxf(0.3, a.rain), "mist": a.mist, "warmth": 0.5, "wind": Vector2(0.6, 0.2)}, a.eyes)
	var c := Camera3D.new()
	root.add_child(c)
	c.position = p + Vector3(0, maxf(land.height(p.x, p.z), 0.0) + a.up, 0)
	c.rotation_degrees = Vector3(a.pitch, a.yaw, 0)
	c.fov = 72
	c.near = 0.03
	c.current = true
	RenderingServer.render_loop_enabled = true
	for i in int(a.frames): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a.out)
	print("done ", Time.get_ticks_msec() - t0, " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
