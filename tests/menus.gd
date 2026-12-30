extends SceneTree
## Walks through the real menus with real key events: nothing in a menu may reach the animal.
var bad := 0
var good := 0
var m: Main

func check(ok: bool, what: String) -> void:
	if ok: good += 1
	else: bad += 1; print("FAIL  ", what)

func key(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	m._unhandled_input(e)

func press(text: String) -> bool:
	for b: Node in m._screens[m.mode].find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false

# Rewind the test generator to a particular outcome. Use real gameplay
# buttons throughout, so a separate developer spawn cannot mask a broken draw.
func expect_draw(id: String, tier: int) -> void:
	var r := m.field_body.run
	for i in 10000:
		var before := r.rng.state
		if r.draw(tier) == id:
			r.rng.state = before
			return
	check(false, "unreachable species " + id)

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveFile.remove("user://menus_test.cfg")
	SaveFile.remove("user://menus_test.sav")
	m = Main.new()
	m.settings = Settings.new("user://menus_test.cfg")
	m.settings.checked = "done"
	m.settings.quality = 0
	m.life_path = "user://menus_test.sav"
	root.add_child(m)
	while m.mode == Main.Mode.LOADING: await process_frame
	var M := Main.Mode
	check(m.mode == M.TITLE, "the start screen comes first")
	check(m._vista.current and not m.game.player.is_visible_in_tree(), "the title cannot show a saved animal's muzzle")
	check(m._vista.position.y > m.game.world.ground(m._vista.position) + 1.0, "the opening view clears the leaf litter")
	var leaves: Array[AABB] = [AABB(Vector3(-0.5, -0.4, -1.4), Vector3(1.0, 0.9, 1.0))]
	var opening := m._vista._opening(Vector3.ZERO, 0.0, [], leaves)
	check(cos(opening.x) <= 0.0, "the menu turns away from leaves in front of the lens")
	check(opening.y > m._vista._opening(Vector3.FORWARD, 0.0, [], leaves).y, "a clear position beats a position inside the plant")
	for k: Key in [KEY_TAB, KEY_G, KEY_J, KEY_ESCAPE, KEY_E, KEY_Q]: key(k)
	check(m.mode == M.TITLE, "no key opens the game from the start screen")
	check(press("Settings") and m.mode == M.SETTINGS, "Settings opens settings, not the pause menu")
	check(not press("Return to the forest") and not press("Status and quests"), "settings hold no game actions")
	key(KEY_ESCAPE)
	check(m.mode == M.TITLE, "Escape goes back from settings to the start screen")
	check(not press("Random expedition · 302 species") and not press("Species expedition"), "only one start button")
	m.field_body.run.rng.seed = 784
	expect_draw(Roles.ALL.frog.kind, 1)
	press("Begin")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and Roles.ALL[m.game.player.role].rank == 1, "nobody chooses: you are born as one of the lowest animals")
	check(m.game.player.camera.current and m.game.player.is_visible_in_tree(), "the animal gets its own eyes back at birth")
	check(m.mode == M.PLAY and m.game.player.role == "frog", "life begins")
	key(KEY_J)
	var stages := m._status.get_parsed_text()
	check(Say.t("Strength") in stages, "J shows strength in the current language")
	check(m.mode == M.STATUS and Say.t("Stage 1 of %d" % Roles.MAX_RANK) in stages, "J shows the current and last stage")
	for tier in 6:
		var count: int = [64,87,87,46,10,8][tier]
		check(Say.t("Stage %d · %d species" % [tier + 1,count]) in stages, "J lists all six stage pools")
	key(KEY_J)
	check(m.mode == M.PLAY, "J returns to the same life")
	for i in 3: m._process(0.03)
	key(KEY_C)
	check(m._crouch, "C crouches")
	key(KEY_C, false)
	check(m._crouch, "crouching persists after release")
	var bar := m.game.player.stamina
	bar.value = 0.0001
	m._process(0.05)
	check(bar.exhausted and not m._crouch, "standing still in cover drains the last of the reserve")
	key(KEY_C)
	check(not m._crouch, "C cannot latch while exhausted")
	bar.step(8.0, false)
	m._process(0.05)
	check(not bar.exhausted and not m._crouch, "recovery never forces the player back into cover")
	key(KEY_C)
	key(KEY_C)
	check(not m._crouch, "C again stands up")
	key(KEY_C)
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE, "Escape pauses")
	check(absf(SaveFile.read("user://menus_test.sav").data.world.lived - m.game.lived) < 0.001, "pausing saves")
	key(KEY_C)
	check(not m._crouch, "pause clears crouch and C does nothing in a menu")
	var hour := m.game.cycle.hour
	for i in 5: m._process(0.2)
	check(m.game.cycle.hour == hour, "time stands still in a menu")
	check(not press("Dawn") and not press("Return to normal game"), "in your real life there is no jumping through time")
	press("Settings")
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE, "Escape goes back to the pause menu")
	press("Food web")
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE, "and from the food web too")
	press("Return to the forest")
	# in a web page the forest waits for a click, and so does everything you can do
	m.on_page = true
	m._process(0.03)
	check(m.hud.waiting, "a web page waits for a click")
	m.game.bugs.forget()          # as at the first moment of a life
	m._process(0.03)
	check(m.game.bugs.all.size() > 0, "a frog sees its ants before the first click")
	var clock := m.game.player._clock
	var where: Array = m.game.smalls.all.map(func(b: Dictionary) -> Vector3: return b.p)
	m._process(0.5)
	check(where.size() > 0 and where == m.game.smalls.all.map(func(b: Dictionary) -> Vector3: return b.p) and m.game.player._clock == clock, "small animals are there already, and stand still")
	var fed: float = m.game.player.animal().energy
	var low := m._crouch
	m.game.player.animal().energy = 0.4
	for k: Key in [KEY_E, KEY_C, KEY_SPACE, KEY_Q]: key(k)
	check(m.game.player.tongue.is_empty() and m._crouch == low and m.game.player._leap < 0.0 and m.game.player._feed <= 0.0, "while it waits no key does anything")
	m.game.player.animal().energy = fed
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	m._unhandled_input(click)
	for i in 30: m._process(0.03)
	check(not m.hud.waiting and m._loose, "a browser that keeps the mouse does not stop the game")
	check(Main.edge_turn(Vector2(1279, 360), Vector2(1280, 720)).x > 0.9 and Main.edge_turn(Vector2(640, 360), Vector2(1280, 720)) == Vector2.ZERO, "then the edge of the picture turns the view")
	m.on_page = false
	m._loose = false
	var had := m.settings.map
	key(KEY_M)
	check(m.settings.map != had and m.hud.map.on == m.settings.map, "M switches the small map")
	key(KEY_M)
	key(KEY_F)
	check(not m.settings.outline and not m.lines.on, "F switches the outlines")
	key(KEY_F)
	key(KEY_TAB)
	key(KEY_TAB)
	check(m.mode == M.PLAY and not m._crouch, "Tab and Tab again: you go on as you were")
	m.game.player.animal().health = 0.5
	key(KEY_ESCAPE)
	press("Save and go to the start screen")
	check(m.mode == M.TITLE and m._begin.text == "Continue as a poison dart frog", "the start screen offers your life: " + m._begin.text)
	# nowhere may a player pick an animal, not even when it rises
	for screen: int in [M.TITLE, M.PAUSE, M.DEAD, M.STATUS, M.SETTINGS]:
		for x: Node in m._screens[screen].find_children("*", "Button", true, false):
			check(not "animal" in x.text.to_lower() and not "practice" in x.text.to_lower(), "no choice of animal on this screen: " + x.text)
	press("Continue as a poison dart frog")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and m.game.player.role == "frog" and absf(m.game.player.animal().health - 0.5) < 0.01, "your own life goes on, wounds and all")
	check(m.field_body.run.draws[0].size() == 64, "the same first-stage pool serves every new life")
	m.game.eco_of(m.game.player.id).kill(m.game.player.id, "viper")
	m._process(0.03)
	check(m.mode == M.DEAD and press("Return to the start screen") and m.mode == M.TITLE and m._begin.text == "Be born again", "after death you can go to the start screen")
	expect_draw(Roles.ALL.rat.kind, 1)
	press("Be born again")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and Roles.ALL[m.game.player.role].rank == 1, "and are born again by chance at the bottom")
	m.game.eco_of(m.game.player.id).kill(m.game.player.id, "viper")
	m._process(0.03)
	press("Return to the start screen")
	# the speed check, and leaving it
	press("Settings")
	press("Check speed again")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.CHECK and m.game.progress.practice, "the speed check runs apart from your life")
	check(m._vista.current and not m.game.player.face.is_visible_in_tree(), "the benchmark has no borrowed muzzle")
	var source := m.game.player.camera.transform
	m._vista.pan(0.1)
	check(m.game.player.camera.transform == source, "the pan cannot tilt the player's head")
	check(press("Skip this") and m.mode == M.TITLE and m.settings.quality == 0 and m.settings.checked == "done" and m.session.climb.fallen, "and can be skipped, leaving everything as it was")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(m.mode == M.TITLE, "losing the window on the start screen changes nothing")
	# Replay a real weighted birth so the same test can still visit the ant nest.
	var x := m.field_body
	var run := x.run
	expect_draw("atta_cephalotes", 1)
	check(press("Be born again"), "the only rebirth button includes ants")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and run.kind == "atta_cephalotes" and run.rank == 1, "the weighted draw starts immediately without a picker")
	var first := run.rng.state
	key(KEY_ENTER)
	check(m.mode == M.PLAY and first == run.rng.state, "Enter cannot reroll an unfinished life")
	var notes := m.game.journal.duplicate(true)
	check(m.mode == M.PLAY and not x.body.model.visible, "a worker looks from its eyes")
	key(KEY_J)
	check(Say.t("Strength") in m._status.get_parsed_text(), "the expedition journal shows strength")
	check(m.mode == M.STATUS and m._rise.get_child_count() == 0 and m.field_hud._goal in m._status.get_parsed_text(), "J shows this animal's objective")
	key(KEY_J)
	key(KEY_TAB)
	check(m.mode == M.WEB and m.web_view.you == "ants", "Tab opens the ant food web")
	key(KEY_TAB)
	key(KEY_G)
	check(m.mode == M.GUIDE and m.guide.chosen == x.run.kind and m.game.journal == notes, "G opens the visitor without changing the saved journal")
	key(KEY_G)
	key(KEY_M)
	check(m.mode == M.PLAY and m._field_map.visible != had, "M toggles the map")
	key(KEY_M)
	key(KEY_F)
	check(x.underground() and not x.body.model.visible, "F beside an entrance goes in")
	key(KEY_G)
	check(x.run.caste == "soldier", "G inside the nest hands over to a soldier")
	var nest := x.burrow
	var eyes := x.p.camera.transform
	var mask := x.p.camera.cull_mask
	var elapsed := x.run.elapsed
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE and not press("Choose another species") and not press("Play as this species"), "no species choice when paused")
	check(m.mode == M.PAUSE and press("Settings") and m.mode == M.SETTINGS, "a field animal uses the same pause menu")
	check(not press("Check speed again") and not press("Show the first lessons again"), "settings cannot replace the current life or its world")
	check(press("Medium") and m.game.quality == 1 and press("Low"), "picture settings work in the burrow")
	m._process(0.1)
	check(press("Back") and m.mode == M.PAUSE, "settings return to the common pause menu")
	check(press("Status and quests") and m.mode == M.STATUS and m.field_hud._goal in m._status.get_parsed_text(), "species controls remain available while paused")
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE and press("Settings"), "settings reopen after looking up controls")
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE and press("Return to the forest") and m.mode == M.PLAY, "Escape and resume return to the same life")
	check(m.game.using_field_body and x.underground() and x.burrow == nest and x.run.caste == "soldier" and x.run.elapsed == elapsed, "the colony is frozen while settings are open")
	check(x.p.camera.current and x.p.camera.transform == eyes and x.p.camera.cull_mask == mask, "the same ant keeps its underground view")
	key(KEY_ESCAPE)
	check(press("Save and go to the start screen") and m.mode == M.TITLE and m.session.has_life(), "a burrow is part of the real life")
	check(m._vista.far == Player.FOREST_FAR and x.p.camera.far < m._vista.far, "the title can see the whole forest even from a burrow")
	var saved: Dictionary = SaveFile.read(m.life_path).data
	check(saved.field.kind == "atta_cephalotes" and saved.field.caste == "soldier" and saved.field.has("burrow"), "the actual species and role are on disk")
	check(saved.progress.field_kind == "atta_cephalotes" and not m.session.away() and not m.game.progress.practice, "this life is the main saved climb")
	check(m._begin.text == "Continue as a leafcutter ant" and not press("Begin"), "continue is the only way back")
	m.session.practise("ocelot")
	m._save()
	m.session.home()
	check(x.underground() and x.run.caste == "soldier" and x.run.kind == saved.field.kind, "speed test keeps the occupied nest")
	check(m.game.resume(saved), "the saved world reloads from disk")
	m.session._own_again()
	run = x.run
	check(run.kind == "atta_cephalotes" and x.underground() and run.caste == "soldier" and run.task == saved.field.task and is_equal_approx(run.score, saved.field.score), "reloading does not reroll the body, caste or quest")
	check(press(m._begin.text), "continue the current ant")
	while m.mode == M.LOADING: await process_frame
	key(KEY_F)
	check(not x.underground() and m.mode == M.PLAY, "F brings the soldier out")
	key(KEY_C)
	m._field_step(0.04)
	check(m._crouch and x.p.crouched > 0.0, "C crouches in the field")
	var reserve := x.run.stamina
	check(is_equal_approx(reserve.value, 1.0 - Stamina.SPRINT_COST * 0.04 / reserve.capacity), "a stationary ant spends the same stamina as a running one")
	reserve.value = 0.0001
	m._field_step(0.04)
	check(reserve.exhausted and not m._crouch and x.p.crouched == 0.0, "the same exhaustion rule applies after leaving a tunnel")
	reserve.step(8.0, false)
	m._field_step(0.04)
	check(not reserve.exhausted and not m._crouch and x.p.crouched == 0.0, "an ant stands until the next deliberate crouch")
	key(KEY_C)
	key(KEY_SPACE)
	m._field_step(0.04)
	check(not m._crouch and x.lift > 0.0, "a tapped Space leaves the ground")
	run.score = run.goal
	expect_draw(Roles.ALL.tapeti.kind, 2)
	key(KEY_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and not m.game.using_field_body and m.session.climb.rank() == 2 and m.game.player.role == "tapeti", "an ant can rise directly to an animal with a bespoke skill")
	var climb := m.session.climb
	climb.growth = 1.0
	climb.open_quests()
	for q: Dictionary in climb.quests: q.done = true
	expect_draw("ara_macao", 3)
	key(KEY_J)
	check(press("Rise: chance gives you an animal of the next rank"), "a rank-two specialist rises through J")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and x.run.rank == 3 and x.run.kind == "ara_macao" and climb == m.game.progress and climb.best == 3, "a macaw inherits the same progress")
	x.run.score = x.run.goal
	expect_draw(Roles.ALL.piranha.kind, 4)
	key(KEY_KP_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(not m.game.using_field_body and m.game.player.role == "piranha" and climb.rank() == 4 and climb.best == 4, "the 302-species pool owns the rank, including piranhas")
	var reload := Progress.new()
	reload.load_dict(SaveFile.read(m.life_path).data.progress)
	check(reload.rank() == 4 and reload.role == "piranha", "new piranhas stay at rank four after reloading")
	climb.growth = 1.0
	climb.open_quests()
	for q: Dictionary in climb.quests: q.done = true
	expect_draw("trichechus_inunguis", 5)
	key(KEY_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(m.game.using_field_body and x.run.rank == 5 and climb.rank() == 5, "the next draw is stage five")
	x.run.score = x.run.goal
	expect_draw("harpia_harpyja", 6)
	key(KEY_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(m.game.using_field_body and x.run.rank == 6 and climb.rank() == 6 and climb.best == 6, "the final draw includes harpy eagles")
	x.run.score = x.run.goal
	expect_draw("pontoscolex_corethrurus", 1)
	key(KEY_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(climb.legends == 1 and climb.best == 6 and x.run.kind == "pontoscolex_corethrurus", "finish a full climb, keep the record and draw from stage one")
	x.run.health = 0.0
	m._process(0.03)
	check(m.mode == M.DEAD and climb.fallen and SaveFile.read(m.life_path).data.progress.fallen, "death uses the common end screen and is saved")
	expect_draw("symphysodon_aequifasciatus", 1)
	key(KEY_KP_ENTER)
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and x.run.health > 0 and x.run.rank == 1 and x.run.kind == "symphysodon_aequifasciatus" and climb.legends == 1, "death gets a fresh weighted draw from the bottom")
	key(KEY_ESCAPE)
	check(press("Save and go to the start screen") and m.mode == M.TITLE and m.session.has_life(), "fish can save and return to the title")
	print("menus: %d passed, %d failed" % [good, bad])
	SaveFile.remove("user://menus_test.cfg")
	SaveFile.remove("user://menus_test.sav")
	m.queue_free()
	await process_frame
	await process_frame
	quit(1 if bad else 0)
