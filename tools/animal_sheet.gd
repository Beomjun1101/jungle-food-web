extends SceneTree
## Picture of real species in motion. -- <out.png> <columns> <species id>[:speed=2:flying=1 ...] ...
## speed is in body lengths per second; t = how long it has been moving; yaw turns it.
func _init() -> void: _run.call_deferred()
func _run() -> void:
	RenderingServer.render_loop_enabled = false  # still picture: draw one frame only
	var a := OS.get_cmdline_user_args()
	var cols := int(a[1])
	var n := a.size() - 2
	var rows := ceili(float(n) / cols)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1500, int(1500.0 / cols * rows * 0.8))
	var at := Atmosphere.new()
	root.add_child(at)
	at.setup(1)
	at.fog_on = false
	at.apply(DayCycle.new(9.0), {"rain": 0.4, "mist": 0.0, "warmth": 0.5, "wind": Vector2.ZERO}, 0.0)
	at.sun.look_at_from_position(Vector3(5, 7, 6), Vector3.ZERO)
	at.sun.light_energy = 3.0
	at.env.ambient_light_energy = 0.9
	at.env.background_mode = Environment.BG_COLOR
	at.env.background_color = Color(0.20, 0.25, 0.19)
	var rng := RandomNumberGenerator.new()
	for i in n:
		var q := a[i + 2].split(":")
		var b := AnimalBody.make(q[0], {"size": 1.0, "coat": rng.randf(), "boldness": rng.randf()})
		var opt := {"t": 1.0, "yaw": 2.3, "zoom": 1.0}
		for kv in q.slice(1): opt[kv.get_slice("=", 0)] = float(kv.get_slice("=", 1))
		for k: String in opt:
			if k == "speed": b.speed = opt[k] * b.length
			elif k == "flying": b.flying = opt[k] > 0.0
			elif k not in ["t", "yaw", "zoom"]: b.set(k, opt[k])
		var holder := Node3D.new()
		root.add_child(holder)
		holder.add_child(b)
		for s in 60: b.animate(opt.t / 60.0)
		b.set_detail(1.0)
		var span := maxf(b.length, 0.02) * (1.5 if b.flying else 1.0)
		holder.scale = Vector3.ONE * 0.92 * opt.zoom / span
		holder.rotation.y = opt.yaw
		holder.position = Vector3((i % cols), -(i / cols) * 0.8, 0) - holder.basis * Vector3(0, b._height * b.size * (0.6 if b.plan != AnimalBody.Plan.BIRD else 0.0), 0)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.8 * rows
	cam.position = Vector3((cols - 1) * 0.5, -(rows - 1) * 0.4 + 0.8, 8)
	cam.rotation_degrees.x = -5.7
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
