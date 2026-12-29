class_name Main
extends Node
## Start screen, menus and controls around the running Game.

enum Mode { LOADING, TITLE, PLAY, PAUSE, WEB, GUIDE, DEAD, CHOOSE, STATUS, CHECK, RESULT, SETTINGS }
const INK := Color("eef3e6")
const DIM := Color("b5c2ad")

var mode := Mode.LOADING
var _shelf := _open_shelf()        ## before the settings, which already read from it
var settings := Settings.new()
var game: Game
var session: Session              ## your real life, kept apart from practice
var hud := Hud.new()
var web_view := WebView.new()
var guide := Guide.new()
var sounds := Soundscape.new()
var life := SmallLife.new()
var rain := Rainfall.new()
var close := CloseLife.new()
var life_path := "user://life.sav"
var seed_value := 7
var _font: Font = load(Hud.FONT)          # our own letters: a browser has no others
var _ui := CanvasLayer.new()
var _root := Control.new()
var _screens: Dictionary = {}
var _crouch := false
var _cards: VBoxContainer
var _choose_title: Label
var _choose_text: Label
var _about: RichTextLabel
var _portrait := Portrait.new()
var _status: RichTextLabel
var _status_title: Label
var _rise: VBoxContainer
var _begin: Button
var _next_life: Button
var _from := {}                   ## screen -> the screen it was opened from
var _only_practice: Array = []
var _only_life: Array = []
var _notice: Label
var lessons := Lessons.new()
var _since_save := 0.0
var _speed: SpeedCheck
var _check_bar: ProgressBar
var _load_bar: ProgressBar
var _load_text: Label
var _check_text: Label
var _result: Label
var _marks: Array = []
var _death: Label
var _death_text: Label
var _tongues := HBoxContainer.new()
var _held := false                ## the mouse belongs to the game now
var _tries := 0                   ## clicks that did not catch the mouse
var _page_calls: Array = []
var _check_was := 1

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Say.speak(settings.language if settings.language != "" else Say.guess())
	add_child(_ui)
	_ui.add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # or it would swallow every look and click
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 18
	th.set_font("bold_font", "RichTextLabel", load("res://assets/fonts/Inter-SemiBold.otf"))
	for st: Array in [["normal", 0.0], ["hover", 0.10], ["pressed", 0.18], ["focus", 0.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.97, 0.88, st[1])
		sb.set_content_margin_all(9)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.set_corner_radius_all(3)
		if st[0] == "focus": sb.draw_center = false; sb.set_border_width_all(1); sb.border_color = Color(INK, 0.5)
		th.set_stylebox(st[0], "Button", sb)
	th.set_color("font_color", "Button", INK)
	_root.theme = th
	get_tree().root.size_changed.connect(_fit)
	_fit()
	_build_screens()
	_build_language()
	_go(Mode.LOADING)
	_grow()

## Words keep a readable size on every screen; the 3D picture is drawn at a size the Mac can keep up with.
func _fit() -> void:
	var w := get_tree().root
	var high := float(w.size.y)
	w.content_scale_factor = clampf(high / 900.0, 0.75, 4.0)
	w.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if Plain.light() else Viewport.SCALING_3D_MODE_FSR
	w.scaling_3d_scale = clampf(([540.0, 720.0, 1000.0] if Plain.light() else [720.0, 960.0, 1300.0])[settings.quality] / maxf(high, 1.0), 0.4, 1.0)
	w.mesh_lod_threshold = [4.0, 2.0, 1.0][settings.quality]      # how many wrong dots a simpler body may show

## Makes the forest step by step, so the bar moves and the window never looks frozen.
func _grow() -> void:
	await _stage("Growing 411 species", 0.02)
	var lib := PlantLibrary.start(FoodWeb.load_file("res://data/food_web.json"), seed_value)
	var next := Time.get_ticks_msec() + 60
	while lib.work():
		if Time.get_ticks_msec() < next: continue
		await _stage("Growing 411 species", 0.02 + 0.55 * lib.done())
		next = Time.get_ticks_msec() + 60
	await _stage("Planting the forest around you", 0.6)
	load_world()

## Tells the loading picture, and the web page around the game, how far things are.
func _stage(what: String, part: float) -> void:
	_load_text.text = what
	_load_bar.value = part
	if OS.has_feature("web"): JavaScriptBridge.eval("window.forestStage && forestStage(%s, %.3f)" % [JSON.stringify(Say.t(what)), part])
	await get_tree().process_frame

func load_world() -> void:
	game = Game.new()
	add_child(game)
	game.setup(seed_value, settings.quality)
	game.world.patient = DisplayServer.get_name() != "headless"
	game.atmosphere = Atmosphere.new()
	game.add_child(game.atmosphere)
	game.atmosphere.setup(settings.quality)
	game.player.calm = settings.calm
	session = Session.new(game, settings, life_path)
	session.open()
	game.add_child(life)
	life.setup(game)
	game.add_child(rain)
	rain.setup(game)
	game.add_child(close)
	close.setup(game)
	game.add_child(sounds)
	sounds.setup(game)
	game.died.connect(_on_died)
	game.met.connect(func(_k: String, first: bool) -> void: if first: _soon())
	game.news.connect(func(_t: String) -> void: _soon())
	game.player.wounded.connect(_soon)
	_watch_page()
	hud.setup(game, _font)
	hud.dot = settings.dot
	_root.add_child(hud)
	_root.move_child(hud, 0)
	web_view.setup(game.web, game.eco(), game.player.role)
	_root.add_child(web_view)
	guide.setup(game.web)
	guide.show_in_web.connect(func(id: String) -> void:
		web_view.choose(id)
		_open(Mode.WEB)
		web_view.center_on(id))
	_volume()
	game.step(0.001)
	var measure := OS.has_feature("web") and "measure" in str(JavaScriptBridge.eval("location.hash"))
	if settings.checked == "" and not measure: await check_speed()
	else:
		await _plant("Planting the forest around you", 0.6)
		_go(Mode.TITLE)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.forestStage && forestStage('', 1)")
	if measure: add_child(load("res://ui/probe.gd").new(self))

# ------------------------------------------------------------------ screens

func _screen(m: Mode, shade := 0.72) -> VBoxContainer:
	var back := ColorRect.new()
	back.color = Color(0.025, 0.045, 0.035, shade)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 110
	box.offset_right = 760
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	back.add_child(box)
	_screens[m] = back
	return box

func _label(box: Container, t: String, fs: int, c := INK) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l

func _button(box: Container, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 250
	b.pressed.connect(f)
	box.add_child(b)
	return b

func _bar(box: Container) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(300, 5)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(b)
	return b

func _space(box: Container, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	box.add_child(c)

func _build_screens() -> void:
	var b := _screen(Mode.LOADING, 1.0)
	_label(b, "The forest is growing", 34)
	_load_text = _label(b, "", 18, DIM)
	_load_bar = _bar(b)
	b = _screen(Mode.TITLE, 0.45)
	_label(b, "Jungle Food Web", 54)
	_label(b, "Begin small in the Amazon. Eat, do not be eaten, and rise.", 20, DIM)
	_space(b, 22)
	_begin = _button(b, "Begin", go_climb)
	_button(b, "Try any animal", func() -> void: _choose(true))
	_button(b, "Settings", func() -> void: _open(Mode.SETTINGS))
	if not Plain.page(): _button(b, "Quit", _quit)
	_space(b, 10)
	_notice = _label(b, "", 16, Color("e3a94f"))
	b = _screen(Mode.PAUSE, 0.80)
	_label(b, "Paused", 38)
	_only_practice.append(_label(b, "Practice mode. Your own animal waits for you unchanged.", 17, Color("6db7e0")))
	_space(b, 8)
	_button(b, "Return to the forest", _play)
	_button(b, "Status and quests", func() -> void: _open(Mode.STATUS))
	_button(b, "Food web", func() -> void: _open(Mode.WEB))
	_button(b, "Field guide", func() -> void: _open(Mode.GUIDE))
	_button(b, "Settings", func() -> void: _open(Mode.SETTINGS))
	_space(b, 14)
	_only_practice.append(_button(b, "Return to normal game", leave_practice))
	_only_practice.append(_button(b, "Try another animal", func() -> void: _choose(true)))
	_only_practice.append(_button(b, "Restart practice", func() -> void: try_out(game.player.role)))
	_only_life.append(_button(b, "Save and go to the start screen", to_title))
	if not Plain.page(): _button(b, "Save and quit", _quit)
	b = _screen(Mode.SETTINGS, 0.86)
	_label(b, "Settings", 38)
	_space(b, 8)
	_choice(b, "Picture", ["Low", "Medium", "High"], func() -> int: return settings.quality, func(i: int) -> void:
		settings.quality = i
		game.set_quality(i)
		_fit())
	_choice(b, "Language", ["English", "Korean"], func() -> int: return int(Say.korean()), func(i: int) -> void: speak(["en", "ko"][i]))
	_choice(b, "Camera motion", ["Full", "Less"], func() -> int: return int(settings.calm), func(i: int) -> void:
		settings.calm = i == 1
		game.player.calm = settings.calm
		settings.save())
	_choice(b, "Aiming dot", ["Off", "On"], func() -> int: return int(settings.dot), func(i: int) -> void:
		settings.dot = i == 1
		hud.dot = settings.dot)
	_slider(b, "Mouse speed", 0.2, 3.0, settings.mouse, func(v: float) -> void: settings.mouse = v)
	_slider(b, "Sound", 0.0, 1.0, settings.volume, func(v: float) -> void:
		settings.volume = v
		_volume())
	_button(b, "Check speed again", check_speed)
	_button(b, "Show the first lessons again", func() -> void:
		settings.taught = []
		settings.save()
		if _from.get(Mode.SETTINGS, Mode.TITLE) == Mode.PAUSE:
			lessons.begin(game, [])
			hud.lessons = lessons
			_play()
		else: _notice.text = "The lessons begin with your next life.")
	_space(b, 14)
	_button(b, "Back", _return)
	b = _screen(Mode.DEAD, 0.74)
	_death = _label(b, "", 38)
	_death_text = _label(b, "", 19, DIM)
	_space(b, 18)
	_next_life = _button(b, "Be born again", func() -> void:
		if game.progress.practice: try_out(game.progress.role)
		else: be_born())
	_only_practice.append(_button(b, "Try another animal", func() -> void: _choose(true)))
	_only_practice.append(_button(b, "Return to normal game", leave_practice))
	_button(b, "Food web", func() -> void: _open(Mode.WEB))
	_only_life.append(_button(b, "Return to the start screen", to_title))
	if not Plain.page(): _button(b, "Quit", _quit)
	b = _screen(Mode.CHOOSE, 0.84)
	b.offset_right = 640
	_choose_title = _label(b, "", 36)
	_choose_text = _label(b, "", 17, DIM)
	_space(b, 10)
	_cards = VBoxContainer.new()
	_cards.add_theme_constant_override("separation", 6)
	b.add_child(_cards)
	_space(b, 14)
	_button(b, "Back", _return)
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.anchor_left = 0.0
	side.offset_left = 700
	side.offset_right = -60
	side.offset_top = 40
	side.offset_bottom = -30
	_screens[Mode.CHOOSE].add_child(side)
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait.size_flags_stretch_ratio = 1.3
	side.add_child(_portrait)
	_about = RichTextLabel.new()
	_about.bbcode_enabled = true
	_about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_about)
	b = _screen(Mode.STATUS, 0.88)
	b.offset_right = 900
	_status_title = _label(b, "", 36)
	_status = RichTextLabel.new()
	_status.bbcode_enabled = true
	_status.fit_content = true
	b.add_child(_status)
	_rise = VBoxContainer.new()
	b.add_child(_rise)
	_button(b, "Back", _return)
	b = _screen(Mode.CHECK, 0.0)
	b.alignment = BoxContainer.ALIGNMENT_END
	b.offset_bottom = -70
	_label(b, "Checking your computer", 30)
	_check_text = _label(b, "", 18)
	_check_bar = _bar(b)
	_space(b, 6)
	_button(b, "Skip this", skip_check)
	b = _screen(Mode.RESULT, 0.84)
	_label(b, "Ready", 38)
	_result = _label(b, "", 16, DIM)
	_button(b, "Copy the result to send it", func() -> void: DisplayServer.clipboard_set(settings.checked))
	_space(b, 10)
	_label(b, "How to play", 24)
	for k: Array in [["W A S D", "move; look with the mouse"], ["Shift", "run: fast, but it tires you"], ["C", "slow, low and hard to notice"], ["Click", "attack"], ["Space", "jump"], ["Q", "your skill: every animal has its own"],
			["Hold E", "eat from a dead body; a short press drinks or finds small food"], ["J", "status and quests"], ["Tab and G", "food web, and field guide"], ["Esc", "pause and settings"]]:
		_label(_row(b, k[0]), k[1], 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_space(b, 10)
	_button(b, "Go to the start screen", to_title)
	var back := ColorRect.new()
	back.color = Color(0.025, 0.045, 0.035, 0.95)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	back.add_child(guide)
	_screens[Mode.GUIDE] = back

func _row(box: Container, name_: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	box.add_child(h)
	var l := _label(h, name_, 17, DIM)
	l.custom_minimum_size.x = 130
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h

func _choice(box: Container, name_: String, names: Array, now: Callable, pick: Callable) -> Control:
	var h := _row(box, name_)
	var all := []
	var mark := func() -> void:
		for i in all.size(): all[i].modulate.a = 1.0 if now.call() in [i, -1] else 0.5
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		h.add_child(b)
		all.append(b)
		b.pressed.connect(func() -> void:
			pick.call(i)
			mark.call()
			settings.save())
	mark.call()
	_marks.append(mark)
	return h

func _slider(box: Container, name_: String, low: float, high: float, at: float, set_: Callable) -> void:
	var h := _row(box, name_)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = at
	s.custom_minimum_size = Vector2(230, 30)
	s.value_changed.connect(set_)
	s.drag_ended.connect(func(_c: bool) -> void: settings.save())
	h.add_child(s)

func _volume() -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, settings.volume)))
func _sky() -> void: game.atmosphere.apply(game.cycle, game.forest.weather, game.player.r.night, game.player.is_fish(), game.player.r.colour)

func _go(m: Mode) -> void:
	if mode == Mode.PLAY and m == Mode.PAUSE: _save()
	mode = m
	for k: int in _screens: _screens[k].visible = k == m
	hud.visible = m == Mode.PLAY
	_tongues.visible = m in [Mode.TITLE, Mode.PAUSE, Mode.SETTINGS, Mode.DEAD, Mode.RESULT]
	web_view.visible = m == Mode.WEB
	if session != null:
		for c: Control in _only_practice: c.visible = session.away()
		for c: Control in _only_life: c.visible = not session.away()
	if m == Mode.WEB:
		web_view.journal = game.journal
		web_view.eco = game.eco()
		web_view.you = game.player.role
		lessons.opened_web = true
	if m == Mode.STATUS: _write_status()
	for f: Callable in _marks: f.call()
	if m == Mode.TITLE:
		var climb := session.climb
		_begin.text = "Begin" if climb.role == "" else ("Be born again" if climb.fallen else "Continue as %s" % _a(Roles.ALL[climb.role].name))
		_notice.text = {"old": "Your newest save was damaged, so the one before it was used.", "broken": "Your save could not be read. Your rank and quests are safe, but this life begins in a new place.",
			"full": "This computer does not let the game save. Your life will be lost when you close it."}.get(session.trouble, "")
	if m == Mode.GUIDE: guide.open(game.journal)
	_held = false
	_tries = 0
	if m != Mode.PLAY and game != null: game.player.input = {}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m == Mode.PLAY else Input.MOUSE_MODE_VISIBLE

func _play() -> void:
	if not game.alive: _go(Mode.DEAD)
	else: _go(Mode.PLAY)

## Eng / Kor: every word on the screen changes at once.
func speak(language: String) -> void:
	settings.language = language
	settings.save()
	Say.speak(language)
	if OS.has_feature("web"): JavaScriptBridge.eval("try { localStorage.setItem('language', '%s') } catch (e) {}" % language)
	_go(mode)

## Two small buttons in the corner of every resting screen.
func _build_language() -> void:
	_tongues.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tongues.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tongues.offset_right = -24
	_tongues.offset_top = 20
	_tongues.add_theme_constant_override("separation", 4)
	_root.add_child(_tongues)
	var both := {"en": "Eng", "ko": "Kor"}
	for l: String in both:
		var b := Button.new()
		b.text = both[l]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(speak.bind(l))
		_tongues.add_child(b)
		_marks.append(func() -> void: b.modulate.a = 1.0 if (l == "ko") == Say.korean() else 0.5)

## Opens a screen that knows where to go back to.
func _open(m: Mode) -> void:
	_from[m] = mode
	_go(m)

func _return() -> void:
	var to: Mode = _from.get(mode, Mode.TITLE)
	if to == Mode.PLAY: _play()
	else: _go(to)

func to_title() -> void:
	session.home()
	life._home = Vector3.INF
	hud.reset()
	_save()
	_go(Mode.TITLE)

## Straight back into your own life, or to the start screen if none waits.
func leave_practice() -> void:
	session.home()
	life._home = Vector3.INF
	if session.has_life(): _enter()
	else: to_title()

static func _open_shelf() -> bool:
	if OS.has_feature("web"): SaveFile.twin = PageShelf.new()
	return SaveFile.twin != null

## A web page can be closed or hidden at any moment. This is the last chance to save.
func _watch_page() -> void:
	if not Plain.page() or not OS.has_feature("web"): return
	var gone := JavaScriptBridge.create_callback(func(_a: Array) -> void:
		if JavaScriptBridge.eval("document.visibilityState") == "hidden":
			if mode == Mode.PLAY: _go(Mode.PAUSE)
			_save())
	var bye := JavaScriptBridge.create_callback(func(_a: Array) -> void: _save())
	_page_calls = [gone, bye]
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", gone)
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", bye)

# ------------------------------------------------------------------ speed check

## Walks through the real forest with each picture setting until one is smooth.
func check_speed() -> void:
	_save()
	_check_was = settings.quality
	session.practise("ocelot")   # your own animal is not touched
	life._home = Vector3.INF
	lessons.skip()
	_speed = SpeedCheck.new(1 if Plain.page() else 0)
	_picture(_speed.quality)
	await _plant("Planting the forest around you", 0.6)
	_go(Mode.CHECK)

## Leave the check. The picture stays as it was, or becomes a safe one if none was ever chosen.
func skip_check() -> void:
	var first := settings.checked == ""
	_picture(0 if first and Plain.page() else _check_was)
	if first: settings.checked = "skipped"
	to_title()

func _picture(q: int) -> void:
	settings.quality = q
	game.set_quality(q)
	_fit()

func check_step(dt: float) -> void:
	if not get_window().has_focus() and DisplayServer.get_name() != "headless":
		_speed.again()      # a window in the background is drawn slowly on purpose
		_check_text.text = "Click this window to go on."
	var was := _speed.round_
	_speed.step(dt)
	if _speed.done:
		var mem := roundi(float(OS.get_memory_info().get("physical", 0)) / 1073741824.0)
		settings.checked = _speed.report("%s, %s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name()], mem, "%s %s" % [OS.get_name(), OS.get_version()], get_window().size)
		_result.text = settings.checked
		session.home()
		life._home = Vector3.INF
		_save()
		_go(Mode.RESULT)
		return
	if _speed.round_ != was: _picture(_speed.quality)
	if get_window().has_focus() or DisplayServer.get_name() == "headless": _check_text.text = "Picture: %s. This takes about %d seconds or less." % [SpeedCheck.ROUNDS[_speed.round_][0], 6 * (SpeedCheck.ROUNDS.size() - _speed.round_)]
	_check_bar.value = _speed.part()
	game.player.yaw += dt * 0.35
	game.player.input = {"forward": 1.0}
	advance(dt)

# ------------------------------------------------------------------ lives

func _save() -> void:
	_since_save = 0.0
	if session == null: return
	var was := session.trouble
	if not session.save() and was != "full" and mode == Mode.PLAY: hud.say("This computer does not let the game save.", 6.0)

## Something important happened: save within a second, but not ten times in one fight.
func _soon() -> void: _since_save = maxf(_since_save, 29.0)

## Back to your real climb, or its beginning.
func go_climb() -> void:
	session.home()
	if session.has_life(): _enter()
	else: be_born()

## Practice with any animal, fully grown. Nothing is won or lost.
func try_out(r: String) -> void:
	session.practise(r)
	_enter()

## The forest around a new place, made behind the loading picture.
func _plant(text: String, from := 0.0) -> void:
	if game.world.fill(game.player.pos, 0) >= 1.0: return
	_go(Mode.LOADING)
	get_viewport().disable_3d = true        # drawing a half-made forest would only cost time
	var part := 0.0
	while part < 1.0:
		part = game.world.fill(game.player.pos, 100)
		await _stage(text, lerpf(from, 0.97, part))
	get_viewport().disable_3d = false
	await _stage("Letting in the light", 0.98)      # the first picture prepares the graphics card

func _enter() -> void:
	_crouch = false
	await _plant("The forest grows around you")
	life._home = Vector3.INF
	hud.reset()
	var r := game.player.role
	web_view.you = r
	web_view.selected = r
	lessons = Lessons.new()
	lessons.begin(game, settings.taught)
	hud.lessons = lessons
	_save()
	_play()

func _choose(practice: bool) -> void:
	var climb := session.climb
	var list: Array = Roles.ALL.keys() if practice else climb.choices()
	_choose_title.text = "Try any animal" if practice else ("You are a legend" if climb.stage() == "legend" else "Choose your animal")
	_choose_text.text = "Fully grown, for practice. Your own climb waits for you unchanged." if practice else "Rank %d of 4. You begin young, and must eat to grow." % Roles.ALL[list[0]].rank
	for c: Node in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for r: String in list:
		var box := VBoxContainer.new()
		_cards.add_child(box)
		var b := _button(box, Roles.ALL[r].name, func() -> void:
			if practice: try_out(r)
			else: _live_as(r))
		b.add_theme_font_size_override("font_size", 22)
		b.mouse_entered.connect(_describe.bind(r))
		b.focus_entered.connect(_describe.bind(r))
	_describe(list[0])
	if mode == Mode.CHOOSE: _go(Mode.CHOOSE)
	else: _open(Mode.CHOOSE)

## Nobody chooses what to be born as. It is one of the lowest animals of the web.
func be_born() -> void:
	var r := session.climb.lot()
	await _live_as(r)
	hud.say("You are born: %s." % Roles.ALL[r].name.to_lower(), 6.0)

func _live_as(r: String) -> void:
	session.live_as(r)
	await _enter()

func _describe(r: String) -> void:
	var d: Dictionary = Roles.ALL[r]
	_portrait.show_role(r)
	var t := "[font_size=26]%s[/font_size]  [color=#8fa088]%s[/color]\n[color=#b5c2ad]%s[/color]\n" % [d.name, game.web.kinds[d.kind].sci, d.text]
	for s: Array in _abilities(d): t += "\n[color=#e3a94f]%s[/color]  [b]%s[/b]  [color=#b5c2ad]%s[/color]" % s
	_about.text = t

## The keys are the same for every animal; what they do is its own.
static func _abilities(d: Dictionary) -> Array:
	return [["Q", d.skill[0], d.skill[1]], ["Click", d.strike[0], d.strike[1]], ["Space", d.leap[0], d.leap[1]], ["Always", d.sense[0], d.sense[1]]]

static func _river_words(sky: Weather) -> String:
	var cm := roundi(sky.level() * 100.0)
	var way := sky.tendency()
	var high := ["The river stands %d cm above its middle height and falls.", "The river stands %d cm above its middle height.", "The river stands %d cm above its middle height and rises."]
	var low := ["The river stands %d cm below its middle height and falls.", "The river stands %d cm below its middle height.", "The river stands %d cm below its middle height and rises."]
	return (high if cm >= 0 else low)[way + 1] % absi(cm)

func _write_status() -> void:
	var p := game.progress
	var d: Dictionary = Roles.ALL[p.role]
	_status_title.text = ("Practice: %s" if p.practice else ("Young %s" if p.growth < 1.0 else "%s")) % (d.name.to_lower() if p.growth < 1.0 and not p.practice else d.name)
	var t := ""
	for k in range(4, 0, -1):
		var here := k == p.rank()
		var names := " or ".join(Roles.of_rank(k).map(func(r: String) -> String: return Roles.ALL[r].name))
		t += "[color=#%s]%s  %d   %s[/color]\n" % ["eef3e6" if here else "7d8c76", "\u25cf" if here else "\u25cb", k, d.name if here else names]
	if session.climb.legends > 0: t += "[color=#e3a94f]Legend of the forest \u00d7%d[/color]\n" % session.climb.legends
	t += "\n[color=#8fa088]%s: %s[/color]\n[color=#8fa088]%s[/color]\n\n" % [Weather.season(game.forest.sky.day), game.forest.sky.kind, _river_words(game.forest.sky)]
	if p.growth < 1.0:
		t += "[b]Growth %d%%[/b]\n[color=#b5c2ad]Eat different foods. The same food again and again helps less.\nWhen you are fully grown, your quests open.[/color]\n" % int(p.growth * 100.0)
	else:
		t += "[b]Quests[/b]\n"
		for q: Dictionary in p.quests: t += "[color=#%s]%s  %s[/color]\n" % ["a9d17e" if q.done else "eef3e6", "\u2713" if q.done else "\u25cb", p.line(q)]
	t += "\n"
	for s: Array in _abilities(d): t += "[color=#e3a94f]%s[/color]  [b]%s[/b]  [color=#b5c2ad]%s[/color]\n" % s
	_status.text = t
	for c: Node in _rise.get_children():
		_rise.remove_child(c)
		c.queue_free()
	if not p.options().is_empty(): _button(_rise, "Rise: choose your next animal" if p.rank() < 4 else "Begin a new life, as a legend", func() -> void:
		if p.rank() < 4: _choose(false)
		else: be_born())

func _quit() -> void:
	_save()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY:
		_go(Mode.PAUSE)
		_save()

func _on_died(why: String) -> void:
	if mode == Mode.CHECK:
		session.practise("ocelot")
		return
	var by := ""
	if game.web.species.has(why): by = "You were killed by %s." % _a(game.last_attacker.name if game.last_attacker.group == why else game.web.species[why].name)
	else: by = {"hunger": "You starved.", "poison": "You were killed by poison.", "thirst": "You dried out." if game.player.role == "frog" else "You died of thirst.", "blood loss": "You bled to death.", "a rival": "You were killed by a rival.", "old age": "You died of old age.",
		"the river": "You drowned in the current.", "the dry season": "The water dried up around you.", "a falling branch": "You were killed by a falling branch."}.get(why, "You died: %s." % why)
	_death.text = by
	var names := {}
	for k: String in game.meals: names[game.web.kinds[k].name] = names.get(game.web.kinds[k].name, 0) + 1
	var ate := ", ".join(names.keys().map(func(x: String) -> String: return x if names[x] == 1 else "%s ×%d" % [x, names[x]]))
	_death_text.text = "You lived %s.\n%s\n\nNothing is wasted here. Your body now feeds vultures, beetles and fungi, and they feed the trees." % [_span(game.lived), "You ate: " + ate + "." if ate != "" else "You ate nothing."]
	_next_life.text = "Live again" if game.progress.practice else "Be born again"
	_save()
	_go(Mode.DEAD)

func _a(n: String) -> String: return ("an " if n[0].to_lower() in "aeiou" else "a ") + n.to_lower()
func _span(h: float) -> String:
	if h < 1.0: return "less than an hour"
	var d := int(h / 24.0)
	var r := int(h) % 24
	var out := []
	if d > 0: out.append("%d day%s" % [d, "" if d == 1 else "s"])
	if r > 0: out.append("%d hour%s" % [r, "" if r == 1 else "s"])
	return " and ".join(out)

# ------------------------------------------------------------------ controls

func _unhandled_input(e: InputEvent) -> void:
	if mode in [Mode.LOADING, Mode.CHECK]: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				if mode == Mode.PLAY: _go(Mode.PAUSE)
				elif mode == Mode.PAUSE: _play()
				elif mode == Mode.RESULT: to_title()
				elif mode not in [Mode.TITLE, Mode.DEAD]: _return()
			KEY_TAB:
				if mode == Mode.WEB: _return()
				elif mode == Mode.PLAY: _open(Mode.WEB)
			KEY_G:
				if mode == Mode.GUIDE: _return()
				elif mode == Mode.PLAY: _open(Mode.GUIDE)
			KEY_C: if mode == Mode.PLAY: _crouch = not _crouch
			KEY_X:
				if mode == Mode.PLAY and not lessons.over:
					lessons.skip()
					_learned()
			KEY_E: if mode == Mode.PLAY: game.player.eat()
			KEY_SPACE: if mode == Mode.PLAY: game.player.jump()
			KEY_Q: if mode == Mode.PLAY: game.player.special()
			KEY_J:
				if mode == Mode.STATUS: _return()
				elif mode == Mode.PLAY: _open(Mode.STATUS)
		if e.physical_keycode in [KEY_TAB, KEY_ESCAPE]: get_viewport().set_input_as_handled()
	if mode != Mode.PLAY: return
	if e is InputEventMouseMotion:
		var p := game.player
		p.yaw -= e.screen_relative.x * 0.0021 * settings.mouse
		p.pitch = clampf(p.pitch - e.screen_relative.y * 0.0021 * settings.mouse, -1.25, 1.2)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not Plain.page() or _tries > 2: game.player.attack()
		else:                # this click only takes the mouse back
			_tries += 1
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _key(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0

func _process(dt: float) -> void:
	if mode == Mode.CHECK:
		check_step(dt)
		return
	if mode != Mode.PLAY: return
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Plain.page() and _held and not held:   # in a web page Esc only frees the mouse; the game never sees the key
		_go(Mode.PAUSE)
		return
	_held = held
	hud.waiting = Plain.page() and not held and _tries <= 2
	if hud.waiting: return     # the forest waits until you hold the mouse again
	game.player.input = {"forward": _key(KEY_W) + _key(KEY_UP) - _key(KEY_S) - _key(KEY_DOWN), "side": _key(KEY_D) + _key(KEY_RIGHT) - _key(KEY_A) - _key(KEY_LEFT),
		"sprint": Input.is_physical_key_pressed(KEY_SHIFT), "crouch": _crouch, "eat": Input.is_physical_key_pressed(KEY_E)}
	advance(dt)

func _learned() -> void:
	if game.player.role not in settings.taught: settings.taught.append(game.player.role)
	settings.save()

func advance(dt: float) -> void:
	var before := game.world.origin
	game.step(dt)
	if game.world.origin != before: life.shift(Vector3(before.x - game.world.origin.x, 0, before.y - game.world.origin.y) * World.SHIFT)
	life.step(minf(dt, 0.25))
	rain.step(dt)
	close.step(minf(dt, 0.25))
	sounds.step(dt)
	if not lessons.over:
		lessons.step(dt)
		if lessons.over: _learned()
	_since_save += dt
	if _since_save > 30.0:      # a crash should never cost you more than half a minute
		_since_save = 0.0
		_save()
