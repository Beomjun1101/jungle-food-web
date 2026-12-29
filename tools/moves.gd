extends SceneTree
## A strip of pictures of one action, seen by the animal itself. Needs a display.
## -- out=<png> role=frog do=eat|attack|special|none times=0.0,0.1,0.2 prey=<group> far=1.5 hour=10 q=1 pitch=<look> w= h= cols=
func _init() -> void: _run.call_deferred()

func _run() -> void:
	var a := {"out": "moves.png", "role": "frog", "do": "eat", "times": "0.0,0.05,0.09,0.12,0.15,0.2,0.26,0.4", "prey": "", "far": 1.5, "hour": 10.0, "q": 1.0, "pitch": 99.0, "w": 480.0, "h": 270.0, "cols": 4.0, "grown": 1.0, "group": "ants", "energy": 0.4, "mouth": 0.0, "ill": 0.0, "sky": 0.0, "yaw": 99.0, "trail": 0.0, "lesson": 0.0}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if a[kv[0]] is String else float(kv[1])
	RenderingServer.render_loop_enabled = false       # the loop runs again only for the pictures
	root.size = Vector2i(int(a.w), int(a.h))
	var m: Main = load("res://main.tscn").instantiate()
	SaveFile.remove("user://moves_tool.cfg")
	m.life_path = "user://moves_tool.sav"
	m.settings = Settings.new("user://moves_tool.cfg")
	m.settings.quality = int(a.q)
	m.settings.checked = "done"
	root.add_child(m)
	for i in 400:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	m.set_process(false)
	root.scaling_3d_scale = 1.0
	var g := m.game
	g.rng.seed = 5
	var climb := Progress.new(3)
	climb.begin(a.role)
	climb.growth = a.grown
	m.session.start(climb)
	await m._enter()
	m.lessons.skip()
	g.skip_to(a.hour)
	g.forest.sky.settle({0.0: "clear", 1.0: "light rain", 2.0: "heavy rain", 3.0: "storm", 4.0: "clear", 5.0: "overcast", 6.0: "mist"}[a.get("sky", 0.0)])
	g.wildlife.leave_all()
	var p := g.player
	p.animal().energy = a.energy
	for i in 10: g.world.focus(p.pos, true)
	if a.role == "frog" and a.do == "eat": _insect(g, a.group)
	elif a.prey != "":
		var n: Wildlife.Actor = null
		var one := g.eco().add_animal(a.prey)
		one.age = g.web.species[a.prey].lifespan_days * 0.4
		var at: Vector3 = p.pos + p.fwd() * float(a.far)
		for i in 24:
			at = p.pos + p.fwd() * float(a.far)
			if (g.world.ground(at) < -0.4 if p.is_fish() else g.world.ground(at) > 0.1) and g.world.clear_way(p.pos + Vector3(0, 0.2, 0), at + Vector3(0, 0.2, 0)): break
			p.yaw += TAU / 24
		n = g.wildlife.add(g.eco(), one, at)
		if n != null and not p.is_fish(): n.pos = Vector3(at.x, g.world.ground(at), at.z)
	if a.pitch < 90.0: p.pitch = a.pitch
	p.show_mouth = a.mouth
	if a.lesson > 0.0:
		m.lessons = Lessons.new()
		m.lessons.begin(g, [])
		m.lessons._at = int(a.lesson) - 1
		m.hud.lessons = m.lessons
	if a.trail > 0.0:         # an animal has just walked by
		var at := p.pos + p.fwd() * 1.2
		for i in 24:
			var yaw := p.yaw + 0.5 * sin(i * 0.3)
			at += Vector3(-sin(yaw), 0, -cos(yaw)) * 0.8
			g.trails.leave("tapir", at, yaw, a.trail > 1.5 and i > 12, maxf(0.0, 90.0 - i * 4.0), "Lowland tapir", 200.0)
		g.trails.show_for(p)
	for i in 4: g.step(0.0001 if a.mouth == 0.0 else 0.05)
	if a.ill > 0.0:           # everything wrong at once, to see the warnings
		m.hud.dot = true
		p.poison = 0.1; p.bleeding = 0.1; p.water = 0.2; p.animal().health = 0.28; p.stamina.value = 0.4
	match a.do:
		"eat": p.eat()
		"walk", "run":
			for key: int in ([KEY_W, KEY_SHIFT] if a.do == "run" else [KEY_W]):
				var press := InputEventKey.new()
				press.keycode = key; press.physical_keycode = key; press.pressed = true
				Input.parse_input_event(press)
			Input.flush_buffered_events()
		"drink", "graze":
			for i in 4000:
				var q := p.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 0.6
				var h := g.world.ground(q)
				if a.do == "drink" and h > 0.04 and h < 0.25 and p._water_near(q, 0.8):
					p.pos = Vector3(q.x, h, q.z); p._y = h
					for k in 16: if g.world.ground(p.pos + Vector3(-sin(k * 0.39), 0, -cos(k * 0.39)) * 1.5) < -0.05: p.yaw = k * 0.39
					break
			p.water = 0.3 if a.do == "drink" else 0.9
			for i in 4: g.step(0.0001)
			p.eat()
		"carcass":
			var n: Wildlife.Actor = g.wildlife.actors[-1]
			n.eco.hurt(n.id, 5.0, "a test")
			g.wildlife.struck(n)
			for i in 60: g.step(0.02)
			p.pos = g.wildlife.carcasses[-1].pos + Vector3(p.body.length * 0.5, 0, 0)
			p.input = {"eat": true}
		"attack": p.attack()
		"jump": p.jump()
		"special": p.special()
	var times: PackedStringArray = a.times.split(",")
	var sheet := Image.create(int(a.w * a.cols), int(a.h) * ceili(times.size() / a.cols), false, Image.FORMAT_RGB8)
	var now := 0.0
	for k in times.size():
		while now < float(times[k]) - 0.0001:
			var dt := minf(0.01, float(times[k]) - now)
			m.advance(dt)
			now += dt
		m.advance(0.0)
		RenderingServer.render_loop_enabled = true
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(a.w), int(a.h))
		sheet.blit_rect(im, Rect2i(0, 0, int(a.w), int(a.h)), Vector2i(int(a.w) * (k % int(a.cols)), int(a.h) * (k / int(a.cols))))
		RenderingServer.render_loop_enabled = false
	sheet.save_png(a.out)
	print("MOVES ", a.out)
	quit()

func _insect(g: Game, group: String) -> void:
	var p := g.player
	for i in 500:
		var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 2.0
		q.y = g.world.ground(q)
		if q.y < 0.4 or absf(q.y - g.world.soil(q)) > 0.001: continue
		p.pos = q
		g.bugs.step(0.01)
		for b: Dictionary in g.bugs.all:
			if b.group != group: continue
			p.pos = b.p + Vector3(0, 0, p.reach() * 0.75)
			p.pos.y = g.world.ground(p.pos)
			p._y = p.pos.y
			p.yaw = 0.0
			var to: Vector3 = b.p - p.mouth_eye()
			p.pitch = atan2(to.y, Vector2(to.x, to.z).length()) + 0.12
			for n in 10: g.world.focus(p.pos, true)
			if g.bugs.target(p.mouth_eye(), p.aim(), p.reach()) == b: return
