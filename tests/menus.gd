extends SceneTree
## Walks through the real menus with real key events: nothing in a menu may reach the animal.
var bad := 0
var good := 0
var m: Main

func check(ok: bool, what: String) -> void:
	if ok: good += 1
	else: bad += 1; print("FAIL  ", what)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	m._unhandled_input(e)

func press(text: String) -> bool:
	for b: Node in m._screens[m.mode].find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false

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
	for k: Key in [KEY_TAB, KEY_G, KEY_J, KEY_ESCAPE, KEY_E, KEY_Q]: key(k)
	check(m.mode == M.TITLE, "no key opens the game from the start screen")
	check(press("Settings") and m.mode == M.SETTINGS, "Settings opens settings, not the pause menu")
	check(not press("Return to the forest") and not press("Status and quests"), "settings hold no game actions")
	key(KEY_ESCAPE)
	check(m.mode == M.TITLE, "Escape goes back from settings to the start screen")
	press("Begin")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and Roles.ALL[m.game.player.role].rank == 1, "nobody chooses: you are born as one of the lowest animals")
	m.session.climb = Progress.new(4)         # a new climb, whatever the draw gave
	m._live_as("frog")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and m.game.player.role == "frog", "life begins")
	for i in 3: m._process(0.03)
	key(KEY_C)
	check(m._crouch, "C crouches")
	key(KEY_ESCAPE)
	check(m.mode == M.PAUSE, "Escape pauses")
	check(absf(SaveFile.read("user://menus_test.sav").data.world.lived - m.game.lived) < 0.001, "pausing saves")
	key(KEY_C)
	check(m._crouch, "C does nothing in a menu")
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
	key(KEY_TAB)
	key(KEY_TAB)
	check(m.mode == M.PLAY and m._crouch, "Tab and Tab again: you go on as you were")
	m.game.player.animal().health = 0.5
	key(KEY_ESCAPE)
	press("Save and go to the start screen")
	check(m.mode == M.TITLE and m._begin.text == "Continue as a poison dart frog", "the start screen offers your life: " + m._begin.text)
	# nowhere may a player pick an animal, except the next rank after the quests
	for screen: int in [M.TITLE, M.PAUSE, M.DEAD, M.STATUS, M.SETTINGS]:
		for x: Node in m._screens[screen].find_children("*", "Button", true, false):
			check(not "animal" in x.text.to_lower() and not "practice" in x.text.to_lower(), "no choice of animal on this screen: " + x.text)
	m._choose()
	check(m.mode == M.TITLE, "the list of animals does not open before you may rise")
	press("Continue as a poison dart frog")
	while m.mode == M.LOADING: await process_frame
	check(m.mode == M.PLAY and m.game.player.role == "frog" and absf(m.game.player.animal().health - 0.5) < 0.01, "your own life goes on, wounds and all")
	var drawn := {}
	for i in 60: drawn[Progress.new().lot()] = true
	check(drawn.size() == Roles.of_rank(1).size(), "chance gives every one of the lowest animals")
	m.game.eco_of(m.game.player.id).kill(m.game.player.id, "viper")
	m._process(0.03)
	check(m.mode == M.DEAD and press("Return to the start screen") and m.mode == M.TITLE and m._begin.text == "Be born again", "after death you can go to the start screen")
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
	check(press("Skip this") and m.mode == M.TITLE and m.settings.quality == 0 and m.settings.checked == "done" and m.session.climb.fallen, "and can be skipped, leaving everything as it was")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(m.mode == M.TITLE, "losing the window on the start screen changes nothing")
	print("menus: %d passed, %d failed" % [good, bad])
	SaveFile.remove("user://menus_test.cfg")
	SaveFile.remove("user://menus_test.sav")
	m.queue_free()
	await process_frame
	await process_frame
	quit(1 if bad else 0)
