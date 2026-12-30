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

## Objects that are not scenery: a dense piece of forest simply has more plants (two objects each).
func _things() -> int: return int(Performance.get_monitor(Performance.OBJECT_COUNT) - 2.0 * Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func press(box: Node, words: String) -> void:
	for b: Button in box.find_children("*", "Button", true, false):
		if b.text == words:
			b.pressed.emit()
			return
	check(false, "there is a button '%s'" % words)

## A new life may first have to plant its forest behind the loading picture.
func planted() -> void: while m.mode == Main.Mode.LOADING: await process_frame

## Any animal for a while, apart from your real life. Players have no way to do this.
func visit(r: String) -> void:
	m.session.practise(r)
	m._enter()

## Reproduce a route through the specialised skill sets using the real
## weighted pools. The mixed-body route is exercised in menus.gd.
func expect_role(role: String, rank: int) -> void:
	var run := m.field_body.run
	for i in 10000:
		var before := run.rng.state
		if run.draw(rank) == Roles.ALL[role].kind:
			run.rng.state = before
			return
	check(false, "cannot draw " + role)

## Go through every rank and a legend restart using the actual status button.
func climbing() -> void:
	for rank in range(1, Roles.MAX_RANK + 1):
		var climb := m.session.climb
		check(climb.rank() == rank, "the next draw follows the completed rank")
		climb.growth = 1.0
		climb.open_quests()
		m._go(Main.Mode.STATUS)
		check(m._rise.get_child_count() == 0, "no rising yet")
		for q: Dictionary in climb.quests:
			q.count = climb.quest(q.id).goal
			q.done = true
		m._go(Main.Mode.STATUS)
		check(m._rise.get_child_count() == 1, "one button to rise, and no list of animals")
		var at_top := rank == Roles.MAX_RANK
		var expected := 1 if at_top else rank + 1
		var next: String = ["frog","tapeti","tegu","ocelot","boa","jaguar"][expected - 1]
		expect_role(next, expected)
		press(m._rise, "Begin a new life, as a legend" if at_top else "Rise: chance gives you an animal of the next rank")
		await planted()
		var drawn := m.game.player.role
		check(m.mode == Main.Mode.PLAY and drawn == next and m.session.climb.rank() == expected and m.session.climb.species_id() == Roles.ALL[next].kind, "you live as the rank %d draw (%s, %s)" % [expected, Main.Mode.keys()[m.mode], drawn])
		var saved := Settings.new("user://soak.cfg")
		check(saved.progress.get("role") == drawn and saved.progress.get("legends") == int(at_top), "the draw and legend count are saved at once")
	m.game._end("puma")
	await process_frame
	check(m.mode == Main.Mode.DEAD and Settings.new("user://soak.cfg").progress.get("fallen") == true, "death is saved at once")
	expect_role("rat", 1)
	press(m._screens[Main.Mode.DEAD], "Be born again")
	await planted()
	check(m.session.climb.rank() == 1 and m.game.alive, "back to rank 1, and nobody asks which animal")
	# Exercise the internal benchmark save/restore with a stage-four swimmer.
	var swimmer := Progress.new(4)
	swimmer.begin("piranha", 4)
	m.session.start(swimmer)
	m._enter()
	await planted()
	check(m.session.climb.role == "piranha" and m.game.alive, "you live as a piranha")
	visit("jaguar")
	await planted()
	check(m.game.player.role == "jaguar" and m.session.climb.role == "piranha", "trying the jaguar leaves your climb alone")
	m.go_climb()
	await planted()
	check(m.game.player.role == "piranha", "and you can go back to it")
	visit("frog")
	await planted()
	m.go_climb()
	await planted()
	m.hud.reset()
	m.session.climb.news.emit("Quest done: a test.")
	m.game.said.emit("You eat: ants", 2.5)
	check(m.hud._news == ["Quest done: a test."] and m.hud._text == "You eat: ants", "quest news is shown once and not hidden by other words (%s)" % str(m.hud.get("_news")))
	m.session.climb.growth = 0.4
	m._save()
	check(is_equal_approx(Settings.new("user://soak.cfg").progress.growth, 0.4), "growth is saved")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var steps := int(args[0]) if not args.is_empty() else 3000
	m = load("res://main.tscn").instantiate()
	DirAccess.remove_absolute("user://soak.cfg")
	SaveFile.remove("user://soak.cfg")
	SaveFile.remove("user://soak.sav")
	m.life_path = "user://soak.sav"
	m.settings = Settings.new("user://soak.cfg")
	root.add_child(m)
	for i in 200:
		if m.mode == Main.Mode.CHECK: break
		await process_frame
	check(m.mode == Main.Mode.CHECK, "the first start checks the speed before anything else")
	m.set_process(false)
	for i in 2000:
		if m.mode != Main.Mode.CHECK: break
		m.check_step(1.0 / (60.0 if m._speed.quality == 1 else 20.0))
	check(m.mode == Main.Mode.RESULT and m.settings.quality == 1 and "Medium" in m._result.text, "it picks the picture this computer can draw")
	check(m.session.climb.role == "" and Settings.new("user://soak.cfg").checked != "", "it leaves your climb alone and runs only once")
	press(m._screens[Main.Mode.RESULT], "Go to the start screen")
	check(m.mode == Main.Mode.TITLE, "the start screen appears")
	if bad > 0: quit(1); return
	m.set_process(false)
	var start: Button = m._screens[Main.Mode.TITLE].find_children("*", "Button", true, false)[0]
	expect_role("frog", 1)
	start.grab_focus()
	key(KEY_ENTER)
	await process_frame
	while m.mode == Main.Mode.LOADING: await process_frame
	check(m.mode == Main.Mode.PLAY and m.session.climb.rank() == 1 and m.session.climb.species_id() == Roles.ALL.frog.kind and m.game.player.role == "frog", "the title opens the first-stage draw")
	for t: Array in [[KEY_TAB, Main.Mode.WEB], [KEY_TAB, Main.Mode.PLAY], [KEY_G, Main.Mode.GUIDE], [KEY_ESCAPE, Main.Mode.PLAY], [KEY_J, Main.Mode.STATUS], [KEY_J, Main.Mode.PLAY], [KEY_ESCAPE, Main.Mode.PAUSE], [KEY_ESCAPE, Main.Mode.PLAY]]:
		key(t[0])
		await process_frame
		check(m.mode == t[1], "%s leads to %s" % [OS.get_keycode_string(t[0]), Main.Mode.keys()[t[1]]])
	for b: Button in m._screens[Main.Mode.PAUSE].find_children("*", "Button", true, false):
		if not b.text.to_lower().contains("quit"): b.pressed.emit()
	await climbing()
	while m.mode == Main.Mode.LOADING: await process_frame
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
	check(m.game.player._leap >= 0.0, "a click attacks")
	key(KEY_Q)
	# a long restless life
	var g := m.game
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lives := 1
	var roles := {}
	var roster := Roles.ALL.keys()
	var way := 0.0
	var early := 0
	var worst := 0
	var slow := 0
	var goal := rng.randf() * TAU
	for i in steps:
		var p := g.player
		if m.mode == Main.Mode.DEAD:
			lives += 1
			roles[g.player.role] = true
			visit(roster[lives % roster.size()])
			await planted()
			check(m.mode == Main.Mode.PLAY and g.alive, "you live again after death")
		elif i % 500 == 499: visit(roster[(i / 500 + 1) % roster.size()])
		await planted()
		if i % 60 == 0: goal = rng.randf() * TAU
		p.yaw = lerp_angle(p.yaw, goal, 0.1)
		p.input = {"forward": 1.0, "side": rng.randf_range(-0.3, 0.3), "sprint": i % 200 > 60, "crouch": i % 200 < 20, "eat": i % 300 > 200}
		if i % 37 == 0: p.attack()
		if i % 41 == 0: p.jump()
		if i % 53 == 0: p.eat()
		if i % 71 == 0: p.special()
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
		if i == steps / 3: early = _things()
	var late := _things()
	if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > 0: Node.print_orphan_nodes()
	check(late < early * 1.35 + 500 and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "nothing piles up in memory (%d -> %d objects)" % [early, late])
	print("soak: %d lives, %.0f m, %d species met, objects %d -> %d, slowest step %.0f ms, %d of %d steps over 16 ms" % [lives, way, g.journal.size(), early, late, worst / 1000.0, slow, steps])
	print("soak %s" % ("passed" if bad == 0 else "FAILED"))
	m.queue_free()
	await process_frame
	await process_frame
	PlantLibrary.forget()
	quit(1 if bad > 0 else 0)
