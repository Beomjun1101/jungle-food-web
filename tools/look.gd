extends SceneTree
## Pictures from an animal's own eyes, always from the same places: ahead, up, down and from under
## a plant. Needs a display. -- out=<png> who=frog-,frog,piranha,tapeti.c,ocelot.c,caiman,jaguar.c
## (- young, .c crouching) spots=<json: where to stand> make=1 (look for places first) q= hour= rain=
func _init() -> void: _run.call_deferred()

func _run() -> void:
	var a := {"out": "", "who": "frog-", "q": 1.0, "hour": 10.0, "rain": 0.3, "w": 480.0, "h": 270.0, "spots": "", "make": 0.0, "views": "ahead,up,down,under"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if a[kv[0]] is String else float(kv[1])
	RenderingServer.render_loop_enabled = false      # the loop runs again only for the pictures
	root.size = Vector2i(int(a.w), int(a.h))
	var m: Main = load("res://main.tscn").instantiate()
	SaveFile.remove("user://look_tool.cfg")
	SaveFile.remove("user://look_tool.sav")
	m.life_path = "user://look_tool.sav"
	m.settings = Settings.new("user://look_tool.cfg")
	m.settings.quality = int(a.q)
	m.settings.checked = "done"
	root.add_child(m)
	for i in 400:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	m.set_process(false)
	root.scaling_3d_scale = 1.0
	var g := m.game
	var spots := {}
	if a.make == 0.0: spots = JSON.parse_string(FileAccess.get_file_as_string(a.spots))
	var who: PackedStringArray = a.who.split(",")
	var views: PackedStringArray = a.views.split(",")
	var sheet := Image.create(int(a.w) * views.size(), int(a.h) * who.size(), false, Image.FORMAT_RGB8)
	for row in who.size():
		var role := who[row].trim_suffix("-").trim_suffix(".c")
		var low := who[row].ends_with(".c")
		g.rng.seed = 5
		var climb := Progress.new(3)
		climb.begin(role)
		climb.growth = 0.0 if who[row].ends_with("-") else 1.0
		m.session.start(climb)
		await m._enter()
		m.lessons.skip()
		g.skip_to(a.hour)
		g.forest.sky.settle("heavy rain" if a.rain > 0.6 else ("light rain" if a.rain > 0.3 else "clear"))
		var p := g.player
		if a.make > 0.0: spots[who[row]] = _place(g, role)
		var s: Dictionary = spots[who[row]]
		for v in views.size():
			var here: Array = s.under if views[v] == "under" else s.ahead
			var at := Vector3(here[0], 0, here[1])
			p.pos = at
			for i in 60: g.world.focus(at, true)
			p.pos.y = g.world.ground(at) if not p.is_fish() else g.world.ground(at) + 0.14
			p._y = p.pos.y
			p.yaw = here[2]
			p.pitch = {"ahead": -0.05, "up": 0.95, "down": -0.95, "under": 0.7}[views[v]]
			p.vel = Vector3.ZERO
			for i in 5:
				p.input = {"crouch": low}
				p.pos.x = at.x
				p.pos.z = at.z
				m.advance(0.1)
			m.hud.visible = false
			await process_frame
			# Capture even when another window covers the game.
			RenderingServer.force_draw(false)
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, int(a.w), int(a.h)), Vector2i(v * int(a.w), row * int(a.h)))
			var black := 0
			img.resize(120, 68, Image.INTERPOLATE_NEAREST)
			for x in 120: for y in 68: if img.get_pixel(x, y).get_luminance() < 0.02: black += 1
			print("LOOK %-9s %-6s %3.0f%% nearly black, eyes %.3f m high" % [who[row], views[v], black / 81.6, p.camera.position.y - g.world.ground(p.camera.position)])
	if a.make > 0.0:
		var f := FileAccess.open(a.spots, FileAccess.WRITE)
		f.store_string(JSON.stringify(spots))
	sheet.save_png(a.out)
	quit()

## A place in front of a leafy plant, one body length away; and one below its leaves.
func _place(g: Game, role: String) -> Dictionary:
	var p := g.player
	var L := p.body.length
	var eye := maxf(p.eye_in_body().y, 0.02)
	var w := g.world
	var c := Vector2i(floori(w.gx(p.pos.x) / World.CHUNK), floori(w.gz(p.pos.z) / World.CHUNK))
	var best := Vector3.INF
	var score := INF
	if role in ["piranha", "caiman"]:
		for i in 3000:
			var q := p.pos + Vector3(sin(i * 1.7) * i * 0.012, 0, cos(i * 1.7) * i * 0.012)
			var off := absf(w.ground(q) + (1.2 if role == "piranha" else 0.5))
			if off < score: score = off; best = q
		return {"ahead": [best.x, best.z, 0.6], "under": [best.x, best.z, 2.6]}
	var wide := 0.3
	for k: Vector2i in [c, c + Vector2i.LEFT, c + Vector2i.UP, c + Vector2i.RIGHT, c + Vector2i.DOWN]:
		for it: Dictionary in w.compute(k, true, true).items:
			if it.species == "" or g.web.kinds[it.species].group != "leaves": continue
			var box := AABB()
			for part: Array in it.look.variants[it.vi]:
				box = box.merge(Transform3D(part[2]) * part[0].get_aabb())
			for x: Transform3D in it.xf:
				var tall := box.size.y * x.basis.get_scale().y
				if tall < eye * 1.6 or tall > eye * 7.0 + 0.2: continue
				var at := Vector3(k.x * World.CHUNK - w.origin.x * World.SHIFT, 0, k.y * World.CHUNK - w.origin.y * World.SHIFT) + x.origin
				var d := at.distance_to(p.pos)
				if d < score:
					score = d
					best = at
					wide = box.size.x * x.basis.get_scale().x
	return {"ahead": [best.x, best.z + L + wide * 0.4, 0.0], "under": [best.x + 0.02, best.z + minf(wide * 0.3, 0.25), 0.0]}
