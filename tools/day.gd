extends SceneTree
## One place through a whole day. -- out= role= hours=5,6.5,9 sky=clear,storm place=bank|here w= h= q= cols=
## With one sky, every hour has it; with several, they follow the hours one by one.
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := {"out": "day.png", "role": "ocelot", "hours": "5,6.5,9,12,15,17.5,19,22,0,3", "sky": "some cloud", "place": "bank", "w": "480", "h": "270", "q": "1", "cols": "5", "seed": "7", "pitch": "0.06", "turn": "0"}
	for x in OS.get_cmdline_user_args():
		var k := x.split("=", true, 1)
		if k.size() == 2 and a.has(k[0]): a[k[0]] = k[1]
	RenderingServer.render_loop_enabled = false
	var m: Main = load("res://main.tscn").instantiate()
	m.life_path = "user://day_tool.sav"
	m.settings = Settings.new("user://day_tool.cfg")
	m.settings.quality = int(a.q)
	m.settings.checked = "done"
	m.seed_value = int(a.seed)
	root.add_child(m)
	for i in 400:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	m.set_process(false)
	root.scaling_3d_scale = 1.0
	var g: Game = m.game
	g.rng.seed = 5
	var climb := Progress.new(3)
	climb.begin(a.role)
	climb.growth = 1.0
	m.session.start(climb)
	await m._enter()
	m.lessons.skip()
	var p := g.player
	if a.place == "bank":
		for i in 9000:
			var q := p.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 2.6
			var h := g.world.ground(q)
			if h < 0.12 or h > 0.5: continue
			var found := false
			for k in 16:
				var d := Vector3(-sin(k * 0.3927), 0, -cos(k * 0.3927))
				if g.world.ground(q + d * 3.0) < -0.3 and g.world.ground(q + d * 9.0) < -0.8 and g.world.ground(q + d * 15.0) < -0.3:
					p.pos = Vector3(q.x, h, q.z); p._y = h; p.yaw = k * 0.3927
					found = true
					break
			if found: break
	p.yaw += float(a.turn)
	p.pitch = float(a.pitch)
	var at := p.pos
	for i in 80: g.world.focus(p.pos, true)
	var hours: PackedStringArray = a.hours.split(",")
	var skies: PackedStringArray = a.sky.split(",")
	var cols := int(a.cols)
	var sheet := Image.create(int(a.w) * cols, int(a.h) * ceili(hours.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in hours.size():
		g.wildlife.leave_all()
		g.skip_to(float(hours[i]))
		g.forest.sky.now.mist = 0.55
		g.forest.sky.settle(skies[i % skies.size()])
		for k in 6:
			p.pos = at
			p.animal().health = 1.0
			g.step(0.05)
			m.life.step(0.05)
			m.close.step(0.05)
			m.rain.step(0.05)
		m.hud.visible = false
		await process_frame
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		img.convert(Image.FORMAT_RGB8)
		if img.get_width() != int(a.w): img.resize(int(a.w), int(a.h), Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, int(a.w), int(a.h)), Vector2i(i % cols * int(a.w), i / cols * int(a.h)))
		img.resize(64, 36)
		var sum := 0.0
		for x in 64: for y in 36: sum += img.get_pixel(x, y).get_luminance()
		print("DAY %5s h %-10s %-12s light %.3f fog %.4f sun %.2f" % [hours[i], g.cycle.period(), g.forest.sky.kind, sum / 2304.0, g.atmosphere.env.fog_density, g.atmosphere.sun.light_energy])
		sheet.save_png(a.out)
	m.queue_free()
	await process_frame
	quit()
