extends SceneTree
## Measures the real game in one place, the same way every time. Needs a display.
## -- role= q=<0..2> mist=<0|1> hour= seed= steps=<n> frames=<n>
func _init() -> void: _run.call_deferred()

func pct(a: Array, p: float) -> float: return a[mini(a.size() - 1, int(a.size() * p))]

func _run() -> void:
	var a := {"role": "frog", "q": 1.0, "mist": 1.0, "hour": 9.0, "seed": 7.0, "steps": 600.0, "frames": 6.0, "out": "", "off": "", "sky": "clear", "x": 60.0, "z": 40.0}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		a[kv[0]] = kv[1] if a[kv[0]] is String else float(kv[1])
	RenderingServer.render_loop_enabled = false
	root.size = Vector2i(1280, 720)
	var t0 := Time.get_ticks_msec()
	var m: Main = load("res://main.tscn").instantiate()
	SaveFile.remove("user://measure_tool.cfg")
	SaveFile.remove("user://measure_tool.sav")
	m.life_path = "user://measure_tool.sav"
	m.settings = Settings.new("user://measure_tool.cfg")
	m.settings.quality = int(a.q)
	m.settings.fog = a.mist > 0.0
	m.settings.checked = "done"
	m.seed_value = int(a.seed)
	root.add_child(m)
	for i in 400:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	var load_ms := Time.get_ticks_msec() - t0
	m.set_process(false)
	var g := m.game
	g.rng.seed = 11
	var climb := Progress.new(3)
	climb.begin(a.role)
	m.session.start(climb)
	await m._enter()
	g.skip_to(a.hour)
	if a.sky != "" and "sky" in g.forest: g.forest.sky.settle(a.sky)
	# always the same place, whatever happened while the forest was being planted
	g.player.pos = Vector3(a.x - g.world.gx(0.0), 0, a.z - g.world.gz(0.0))
	g.world.focus(g.player.pos, true)
	g.player.pos = g.world.push_out(g.player.pos, 0.4)
	g.player.pos.y = g.world.ground(g.player.pos)
	for i in 40: g.world.focus(g.player.pos, true)
	# the cost of thinking: the same straight walk for everybody
	var ms := []
	var parts := {}
	g.player.yaw = 0.7
	for i in int(a.steps):
		g.player.input = {"forward": 1.0, "sprint": i % 200 > 100}
		if not g.alive: g.live_again()
		var t := Time.get_ticks_usec()
		m.advance(1.0 / 30.0)
		ms.append((Time.get_ticks_usec() - t) / 1000.0)
	var sum := 0.0
	for x: float in ms: sum += x
	ms.sort()
	# the cost of drawing
	for i in 60: g.world.focus(g.player.pos, true)
	# off=sun,trees,floor,small,ground,close,singles,animals: leave parts out, to see what each costs
	var off: PackedStringArray = a.off.split(",")
	if "sun" in off: g.atmosphere.sun.shadow_enabled = false
	if "close" in off: g.close_life.visible = false; g.close_life.set_script(null)
	for c: Dictionary in g.world._chunks.values():
		for what: String in ["trees", "floor", "small", "ground"]: if what in off and c[what] != null: c[what].visible = false
	if "singles" in off: for list: Array in g.world._single.values(): for one: Node3D in list: one.transparency = 0.0; one.layers = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	var calls := 0.0; var tris := 0.0; var objs := 0.0; var cpu := 0.0; var gpu := 0.0
	t0 = Time.get_ticks_usec()
	for i in int(a.frames):
		g.player.yaw += TAU / a.frames
		g.player.input = {}
		m.advance(1.0 / 60.0)
		await process_frame
		await RenderingServer.frame_post_draw
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var frame: float = (Time.get_ticks_usec() - t0) / 1000.0 / a.frames
	var n: float = a.frames
	print("MEASURE off=" + a.off + " %s q=%d mist=%d | load %.1f s | step mean %.2f p50 %.2f p95 %.2f p99 %.2f max %.1f ms | draw calls %d objects %d triangles %d k | draw cpu %.1f ms frame %.0f ms (software) | video %d MB static %d MB | animals %d scale %.2f" % [a.role, a.q, a.mist, load_ms / 1000.0,
		sum / ms.size(), pct(ms, 0.5), pct(ms, 0.95), pct(ms, 0.99), ms[-1], calls / n, objs / n, tris / n / 1000.0, cpu / n, frame,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, g.wildlife.actors.size(), root.scaling_3d_scale])
	if a.out != "": root.get_texture().get_image().save_png(a.out)
	quit()
