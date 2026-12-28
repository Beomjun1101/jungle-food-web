extends SceneTree
## Plays the real game by itself. -- out=<png> steps=<n> screen=play|web|guide|title|pause|dead hour= put=<group> d= yaw= pitch= kinds=1 q=
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := {"out": "", "steps": 60.0, "screen": "play", "role": "ocelot", "grown": 1.0, "hour": 9.0, "put": "", "d": 3.0, "pitch": -0.05, "kinds": 0.0, "q": 1.0, "w": 960.0, "h": 540.0, "speed": 0.0, "seed": 7.0, "air": 0.0}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if a[kv[0]] is String else float(kv[1])
	RenderingServer.render_loop_enabled = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(a.w), int(a.h))
	var m: Main = load("res://main.tscn").instantiate()
	SaveFile.remove("user://play_tool.cfg")
	SaveFile.remove("user://play_tool.sav")
	m.life_path = "user://play_tool.sav"
	m.settings = Settings.new("user://play_tool.cfg")
	m.settings.quality = int(a.q)
	m.settings.checked = "done"      # the speed check would measure this tool, not a computer
	m.seed_value = int(a.seed)
	root.add_child(m)
	for i in 200:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	if m.mode != Main.Mode.TITLE:
		print("SCRIPT ERROR: the game did not finish loading")
		quit(1)
		return
	m.set_process(false)
	root.scaling_3d_scale = 1.0
	var g := m.game
	if a.screen != "title":
		var climb := Progress.new(3)
		climb.begin(a.role)
		climb.growth = a.grown
		if a.grown >= 1.0: climb.open_quests()
		m.session.start(climb)
		await m._enter()
		g.skip_to(a.hour)
		g.world.focus(g.player.pos, true)
		for i in int(a.steps):
			g.player.input = {"forward": a.speed, "sprint": a.speed > 1.5}
			m.advance(0.05)
			if not g.alive: break
	if a.put != "":   # one animal of each named group, in front of you
		g.wildlife.leave_all()
		var names: PackedStringArray = a.put.split(",")
		for i in names.size():
			var x := g.eco().add_animal(names[i])
			x.age = g.web.species[names[i]].lifespan_days * 0.4
			var at := g.player.pos + g.player.fwd().rotated(Vector3.UP, (names.size() - 1) * 0.17 - i * 0.34) * (float(a.d) + i % 2 * 0.6)
			var n := g.wildlife.add(g.eco(), x, at)
			if n == null: continue
			n.life = Wildlife.Life.GROUND
			n.pos = Vector3(at.x, g.world.ground(at), at.z)
			n.yaw = g.player.yaw + 1.9 + i * 0.7
			n.brain.state = AnimalBrain.CALM
			for k in 12: n.body.animate(0.05)
			n.body.set_detail(1.0)
			g.wildlife._place(n, 1.0)
		m.life.step(0.01)
	g.player.pitch = a.pitch
	g.player._draw_body(0.02, 0.0)
	m._sky()
	match a.screen:
		"web":
			m._go(Main.Mode.WEB)
			m.web_view.show_kinds = a.kinds > 0.0
			if a.put != "": m.web_view.selected = a.put
		"status": m._go(Main.Mode.STATUS)
		"choose":
			if a.grown < 0.5: m._choose(true)
			else:
				for q: Dictionary in m.session.climb.quests: q.done = true
				m._choose(false)
		"check":
			m.check_speed()
			for i in 40: m.check_step(0.05)
			if a.kinds > 0.0:
				for i in 2000: if m.mode == Main.Mode.CHECK: m.check_step(1.0 / 60.0)
		"guide": m._go(Main.Mode.GUIDE)
		"pause": m._go(Main.Mode.PAUSE)
		"settings": m._open(Main.Mode.SETTINGS)
		"dead": g._end("jaguar")
	await process_frame
	var full := root.get_visible_rect().size
	for c: Control in [m._root, m.hud, m.web_view, m._screens[Main.Mode.PAUSE]]:
		if (c.size - full).length() > 2.0: print("SCRIPT ERROR: a screen does not fill the window: ", c.name, " ", c.size, " of ", full)
	print("screen %s, %d animals near, met %d species" % [Main.Mode.keys()[m.mode], g.wildlife.actors.size(), g.journal.size()])
	if a.out != "":
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a.out)
	quit()
