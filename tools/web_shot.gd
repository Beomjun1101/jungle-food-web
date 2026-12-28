extends SceneTree
## Pictures of the food web and the field guide. -- out=<folder>/name w= h= who=ocelot
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"out": "web", "w": "1280", "h": "720", "who": "ocelot", "only": ""}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(int(a.w), int(a.h))
	var M: Script = load("res://main.gd")
	var m: Node = M.new()
	m.set("save_path", "user://shot.cfg")
	root.add_child(m)
	while m.mode == M.Mode.LOADING: await process_frame
	m.settings.checked = "done"
	m.session.practise(a.who)
	var g: Game = m.game
	g.set_process(false)
	for i in 400: g.forest.update(Vector2.ZERO, 0.02) if false else null
	g.journal = {}
	var n := 0
	for k: String in g.web.kinds:
		n += 1
		if n % 4 == 0: g.journal[k] = {"eaten": n % 5, "seen": 1 + n % 7}
	g.journal["panthera_onca"] = {"eaten": 0, "seen": 3}
	var v: WebView = m.web_view
	for shot: String in ["whole", "deer", "close", "zoom", "search", "guide", "mammals", "secret"]:
		if a.only != "" and not shot in a.only.split(","): continue
		match shot:
			"whole", "deer", "close", "zoom", "search":
				m._go(M.Mode.WEB)
				v.reset()
				if shot == "deer" or shot == "close": v.choose("deer")
				if shot == "close": v.set_close(true)
				if shot == "zoom": v.center_on("ocelot")
				if shot == "search":
					v._search.text = "mon"
					v.query = "mon"
				if shot == "deer": v._hover = "jaguar"
			_:
				m._go(M.Mode.GUIDE)
				m.guide.group = "mammal" if shot == "mammals" else ""
				m.guide._fill()
				m.guide.choose({"guide": "panthera_onca", "mammals": "tapirus_terrestris" if false else "panthera_onca", "secret": "harpia_harpyja"}[shot])
		for i in 14:
			v._process(0.08)
			await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [a.out, shot])
		print("SHOT ", shot, " names ", v.names_shown)
	quit()
