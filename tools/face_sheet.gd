extends SceneTree
## The six faces as their owners see them, mouth closed, half open and wide. Needs a display. -- <png> [pitch]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(400, 225)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 0.6, 0); root.add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.45, 0.52, 0.42)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.65, 0.6); env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; cam.position.y = 50.0
	if args.size() > 1: cam.rotation.x = float(args[1])
	var roles: Array = Roles.ALL.keys().filter(func(r: String) -> bool: return not OwnFace.LOOK[r].is_empty())
	var sheet := Image.create(400 * 4, 225 * roles.size(), false, Image.FORMAT_RGB8)
	for i in roles.size():
		var role: Dictionary = Roles.ALL[roles[i]]
		var body := AnimalBody.make(role.kind, {})
		root.add_child(body)
		body.wear()
		cam.fov = role.fov
		cam.near = clampf(body.length * 0.02, 0.001, 0.02)
		var f := OwnFace.new(); cam.add_child(f); f.setup(body, roles[i])
		for k in 3:
			f.pose([0.0, 1.0, 0.25][k], [0.0, 1.0, 1.0][k])
			for n in 2: await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(400, 225)
			sheet.blit_rect(im, Rect2i(0, 0, 400, 225), Vector2i(400 * k, 225 * i))
		# the same open face from the side
		f.reparent(root); f.position = Vector3(0, 50, 0)
		cam.position = Vector3(body.length * 0.45, 50.0, -body.length * 0.1); cam.rotation = Vector3(0, PI / 2, 0)
		for n in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(400, 225)
		sheet.blit_rect(im, Rect2i(0, 0, 400, 225), Vector2i(1200, 225 * i))
		cam.position = Vector3(0, 50, 0); cam.rotation = Vector3(float(args[1]) if args.size() > 1 else 0.0, 0, 0)
		f.queue_free(); body.queue_free()
	sheet.save_png(args[0])
	quit()
