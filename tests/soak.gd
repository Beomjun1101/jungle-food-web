extends SceneTree
## Uses the real game like a person: menus and keys first, then a long restless life. -- <steps>
var bad := 0
var m: Main
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL  ", what)
func _init() -> void: _run.call_deferred()

func key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		root.push_input(e)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var steps := int(args[0]) if not args.is_empty() else 3000
	m = load("res://main.tscn").instantiate()
	m.settings = Settings.new("user://soak.cfg")
	root.add_child(m)
	for i in 200:
		if m.mode == Main.Mode.TITLE: break
		await process_frame
	check(m.mode == Main.Mode.TITLE, "the start screen appears")
	if bad > 0: quit(1); return
	m.set_process(false)
	var start: Button = m._screens[Main.Mode.TITLE].find_children("*", "Button", true, false)[0]
	start.grab_focus()
	key(KEY_ENTER)
	await process_frame
	check(m.mode == Main.Mode.PLAY, "Enter on the first button starts the game")
	for t: Array in [[KEY_TAB, Main.Mode.WEB], [KEY_TAB, Main.Mode.PLAY], [KEY_G, Main.Mode.GUIDE], [KEY_ESCAPE, Main.Mode.PLAY], [KEY_ESCAPE, Main.Mode.PAUSE], [KEY_ESCAPE, Main.Mode.PLAY]]:
		key(t[0])
		await process_frame
		check(m.mode == t[1], "%s leads to %s" % [OS.get_keycode_string(t[0]), Main.Mode.keys()[t[1]]])
	for b: Button in m._screens[Main.Mode.PAUSE].find_children("*", "Button", true, false):
		if b.text not in ["Quit"]: b.pressed.emit()
	m._play()
	var yaw := m.game.player.yaw
	var mm := InputEventMouseMotion.new()
	mm.screen_relative = Vector2(100, 20)
	root.push_input(mm)
	check(absf(m.game.player.yaw - yaw) > 0.05, "the mouse turns you")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)
	check(m.game.player._leap >= 0.0, "a click pounces")
	# a long restless life
	var g := m.game
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lives := 1
	var way := 0.0
	var early := 0
	var worst := 0
	var slow := 0
	var goal := rng.randf() * TAU
	for i in steps:
		var p := g.player
		if m.mode == Main.Mode.DEAD:
			lives += 1
			var again: Button = m._screens[Main.Mode.DEAD].find_children("*", "Button", true, false)[0]
			again.pressed.emit()
			check(m.mode == Main.Mode.PLAY and g.alive, "you live again after death")
		if i % 60 == 0: goal = rng.randf() * TAU
		p.yaw = lerp_angle(p.yaw, goal, 0.1)
		p.input = {"forward": 1.0, "side": rng.randf_range(-0.3, 0.3), "sprint": i % 200 > 60, "crouch": i % 200 < 20}
		if i % 37 == 0: p.pounce()
		if i % 53 == 0: p.bite_or_eat()
		var from := p.pos
		var t := Time.get_ticks_usec()
		m.advance(0.05)
		t = Time.get_ticks_usec() - t
		worst = maxi(worst, t)
		if t > 16000: slow += 1
		way += minf(3.0, from.distance_to(p.pos))
		if i % 20 == 0: await process_frame
		if not p.pos.is_finite() or p.pos.y > 30.0 or p.pos.y < -3.0:
			check(false, "you are still in the forest (%s)" % p.pos)
			break
		if i == steps / 3: early = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var late := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	check(late < early * 1.35 + 500, "nothing piles up in memory (%d -> %d objects)" % [early, late])
	print("soak: %d lives, %.0f m, %d species met, objects %d -> %d, slowest step %.0f ms, %d of %d steps over 16 ms" % [lives, way, g.journal.size(), early, late, worst / 1000.0, slow, steps])
	print("soak %s" % ("passed" if bad == 0 else "FAILED"))
	quit(1 if bad > 0 else 0)
