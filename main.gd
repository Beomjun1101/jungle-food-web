class_name Main
extends Node
## Start screen, menus and controls around the running Game.

enum Mode { LOADING, TITLE, PLAY, PAUSE, WEB, GUIDE, DEAD, STATUS, CHECK, RESULT, SETTINGS, CATALOGUE, EXPLORE, REST }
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
var expedition := preload("res://actors/expedition.gd").new()
var catalogue := preload("res://ui/expedition_menu.gd").new()
var explorer_hud := preload("res://ui/expedition_hud.gd").new()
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
var _jump_pressed := false
var _forage_delay := 0.0
var _field_map := Minimap.new()
var _status: RichTextLabel
var _status_title: Label
var _rise: VBoxContainer
var _begin: Button
var _from := {}                   ## screen -> the screen it was opened from
var _notice: Label
var lessons := Lessons.new()
var _since_save := 0.0
var _vista := preload("res://ui/forest_view.gd").new()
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
var _tries := 0                   ## clicks that asked for the mouse
var _asked := 0.0                 ## seconds since the last of them
var _loose := false               ## this browser does not give the mouse away: you play with a free one
var lines: Outlines               ## round everything you can eat
var _page_calls: Array = []
var _check_was := 1
var _story_options := VBoxContainer.new()

func _ready() -> void:
	get_tree().auto_accept_quit = false
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--self-check="): add_child(load("res://ui/self_check.gd").new(self, x.trim_prefix("--self-check=")))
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
		await _stage("Growing 411 species", 0.02 + 0.50 * lib.done())
		next = Time.get_ticks_msec() + 60
	# Avoid constructing a whole flight of insects on one gameplay frame.
	# Lens-only microbes are still made on demand in the catalogue.
	var done := 0
	for id: String in TinyShapes.KINDS:
		done += 1
		if TinyShapes.place_of(id) == "lens": continue
		TinyShapes.of(id)
		if id.begins_with("atta_"): TinyShapes.worker(id,false)
		if Time.get_ticks_msec() >= next:
			await _stage("Growing 411 species", 0.52 + 0.07 * done / TinyShapes.KINDS.size())
			next = Time.get_ticks_msec() + 25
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
	game.add_child(_vista)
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
	hud.map.on = settings.map
	lines = Outlines.new(game)
	lines.on = settings.outline
	_root.add_child(hud)
	_root.move_child(hud, 0)
	web_view.setup(game.web, game.eco(), game.player.role)
	_root.add_child(web_view)
	game.add_child(expedition)
	expedition.setup(game)
	game.wildlife.happened.connect(func(what: String, d: Dictionary) -> void:
		if game.exploring and what == "attacked": expedition.hit(d.force))
	_root.add_child(catalogue)
	catalogue.setup(game.web, game.world.library)
	_screens[Mode.CATALOGUE] = catalogue
	catalogue.selected.connect(explore)
	catalogue.closed.connect(to_title)
	catalogue.hide()
	_root.add_child(explorer_hud)
	explorer_hud.setup(_font)
	explorer_hud.add_child(_field_map)
	_field_map.setup(game)
	_field_map.offset_top += 50.0
	_field_map.offset_bottom += 50.0
	_field_map.hide()
	explorer_hud.hide()
	guide.setup(game.web, game.world.library)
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

# A soft dark edge keeps the words readable over a bright sky, without
# washing out the colours of the forest on the other side.
func _shade(box: Container, low: bool) -> void:
	var colours := Gradient.new()
	colours.offsets = PackedFloat32Array([0.0, 0.26, 0.76, 1.0])
	colours.colors = PackedColorArray([Color(0.015,0.041,0.027,0.93), Color(0.015,0.041,0.027,0.70), Color(0.015,0.041,0.027,0.07), Color(0.015,0.041,0.027,0.0)])
	var shadow := GradientTexture2D.new()
	shadow.gradient = colours
	shadow.fill_from = Vector2(0.0, 1.0)
	shadow.fill_to = Vector2(0.63, 0.43) if low else Vector2(0.89, 1.0)
	var edge := TextureRect.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.texture = shadow
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.get_parent().add_child(edge)
	box.get_parent().move_child(edge,0)

func _build_screens() -> void:
	var b := _screen(Mode.LOADING, 1.0)
	_label(b, "The forest is growing", 34)
	_load_text = _label(b, "", 18, DIM)
	_load_bar = _bar(b)
	b = _screen(Mode.TITLE, 0.0)
	_shade(b, false)
	_label(b, "Jungle Food Web", 54)
	_label(b, "Begin small in the Amazon. Eat, do not be eaten, and rise.", 20, DIM)
	_space(b, 22)
	_begin = _button(b, "Begin", go_climb)
	_button(b, "Species expedition · 302", _catalogue)
	_button(b, "Settings", func() -> void: _open(Mode.SETTINGS))
	if not Plain.page(): _button(b, "Quit", _quit)
	_space(b, 10)
	_notice = _label(b, "", 16, Color("e3a94f"))
	b = _screen(Mode.REST, 0.68)
	_label(b, "Species expedition", 38)
	_button(b, "Return to the forest", func() -> void: _go(Mode.EXPLORE))
	_button(b, "Status and quests", func() -> void: _open(Mode.STATUS))
	_button(b, "Settings", func() -> void: _open(Mode.SETTINGS))
	_button(b, "Choose another species", _catalogue)
	_button(b, "Leave expedition", to_title)
	b = _screen(Mode.PAUSE, 0.80)
	_label(b, "Paused", 38)
	_space(b, 8)
	_button(b, "Return to the forest", _play)
	_button(b, "Status and quests", func() -> void: _open(Mode.STATUS))
	_button(b, "Food web", func() -> void: _open(Mode.WEB))
	_button(b, "Field guide", func() -> void: _open(Mode.GUIDE))
	_button(b, "Settings", func() -> void: _open(Mode.SETTINGS))
	_space(b, 14)
	_button(b, "Save and go to the start screen", to_title)
	if not Plain.page(): _button(b, "Save and quit", _quit)
	b = _screen(Mode.SETTINGS, 0.86)
	_label(b, "Settings", 38)
	_space(b, 8)
	# Only the choices scroll on short displays. Back stays in view.
	var panel := b
	var choices := ScrollContainer.new()
	choices.follow_focus = true
	choices.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(choices)
	b = VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 8)
	choices.add_child(b)
	var options := b
	var fit := func() -> void:
		choices.custom_minimum_size.y = minf(options.get_combined_minimum_size().y, maxf(60.0, _root.size.y - 180.0))
	options.minimum_size_changed.connect(fit)
	_root.resized.connect(fit)
	_choice(b, "Picture", ["Low", "Medium", "High"], func() -> int: return settings.quality, func(i: int) -> void:
		settings.quality = i
		game.set_quality(i)
		_fit())
	_choice(b, "Language", ["English", "Korean"], func() -> int: return int(Say.korean()), func(i: int) -> void: speak(["en", "ko"][i]))
	_choice(b, "Camera shake", ["Normal", "Min"], func() -> int: return int(settings.calm), func(i: int) -> void:
		settings.calm = i == 1
		game.player.calm = settings.calm
		settings.save())
	_choice(b, "Outline food", ["Off", "On"], func() -> int: return int(settings.outline), func(i: int) -> void:
		settings.outline = i == 1
		lines.on = settings.outline)
	_choice(b, "Small map", ["Off", "On"], func() -> int: return int(settings.map), func(i: int) -> void:
		settings.map = i == 1
		hud.map.on = settings.map)
	_slider(b, "Mouse speed", 0.2, 3.0, settings.mouse, func(v: float) -> void: settings.mouse = v)
	_slider(b, "Sound", 0.0, 1.0, settings.volume, func(v: float) -> void:
		settings.volume = v
		_volume())
	# Running a benchmark replaces the practice world. Keep an expedition
	# alive while its owner adjusts picture, audio and input settings.
	_story_options.add_theme_constant_override("separation", 8)
	b.add_child(_story_options)
	_button(_story_options, "Check speed again", check_speed)
	_button(_story_options, "Show the first lessons again", func() -> void:
		settings.taught = []
		settings.save()
		if _from.get(Mode.SETTINGS, Mode.TITLE) == Mode.PAUSE:
			lessons.begin(game, [])
			hud.lessons = lessons
			_play()
		else: _notice.text = "The lessons begin with your next life.")
	_space(panel, 14)
	_button(panel, "Back", _return)
	b = _screen(Mode.DEAD, 0.74)
	_death = _label(b, "", 38)
	_death_text = _label(b, "", 19, DIM)
	_space(b, 18)
	_button(b, "Be born again", be_born)
	_button(b, "Food web", func() -> void: _open(Mode.WEB))
	_button(b, "Return to the start screen", to_title)
	if not Plain.page(): _button(b, "Quit", _quit)
	b = _screen(Mode.STATUS, 0.88)
	# Keep the title, rise and back buttons in view when a short window needs scrolling.
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.anchor_left = 0.065
	b.anchor_right = 0.935
	b.offset_top = 36
	b.offset_bottom = -30
	_status_title = _label(b, "", 36)
	_status = RichTextLabel.new()
	_status.bbcode_enabled = true
	_status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_status.scroll_active = true
	b.add_child(_status)
	_rise = VBoxContainer.new()
	b.add_child(_rise)
	_button(b, "Back", _return)
	b = _screen(Mode.CHECK, 0.0)
	_shade(b, true)
	b.alignment = BoxContainer.ALIGNMENT_END
	b.offset_bottom = -70
	_label(b, "Checking your computer", 30)
	_check_text = _label(b, "", 18)
	_check_bar = _bar(b)
	for part: String in ["background","fill"]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(0.96,0.97,0.88,0.24) if part == "background" else Color("c7e898")
		strip.set_corner_radius_all(2)
		_check_bar.add_theme_stylebox_override(part,strip)
	_space(b, 6)
	_button(b, "Skip this", skip_check)
	b = _screen(Mode.RESULT, 0.84)
	_label(b, "Ready", 38)
	_result = _label(b, "", 16, DIM)
	_button(b, "Copy the result to send it", func() -> void: DisplayServer.clipboard_set(settings.checked))
	_space(b, 10)
	_label(b, "How to play", 24)
	for k: Array in [["W A S D", "move; look with the mouse"], ["Shift", "run: fast, but it tires you"], ["C", "slow, low and hard to notice"], ["Click", "attack"], ["Space", "jump"], ["Q", "your skill: every animal has its own"],
			["F and M", "outlines round food, and the small map"], ["Hold E", "eat from a dead body; a short press drinks or finds small food"], ["J", "status and quests"], ["Tab and G", "food web, and field guide"], ["Esc", "pause and settings"]]:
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
	if m not in [Mode.PLAY, Mode.EXPLORE]:
		_crouch = false
		_jump_pressed = false
		_forage_delay = 0.0
	if mode == Mode.PLAY and m == Mode.PAUSE: _save()
	if game != null:
		var backdrop: bool = m in [Mode.CHECK, Mode.TITLE, Mode.RESULT] or (m == Mode.SETTINGS and _from.get(m) == Mode.TITLE)
		if backdrop:
			if m != Mode.SETTINGS: _vista.frame(game.world,game.player)
			_vista.make_current()
			game.player.hide()
			lines.step(1.0)
		elif _vista.current or not game.player.visible:
			game.player.show()
			game.player.camera.make_current()
	mode = m
	for k: int in _screens: _screens[k].visible = k == m
	hud.visible = m == Mode.PLAY
	explorer_hud.visible = m == Mode.EXPLORE
	_tongues.visible = m in [Mode.TITLE, Mode.PAUSE, Mode.SETTINGS, Mode.DEAD, Mode.RESULT]
	web_view.visible = m == Mode.WEB
	if m == Mode.WEB:
		web_view.journal = _field_notes()
		web_view.eco = game.eco()
		web_view.you = expedition.run.group if game.exploring else game.player.role
		if not game.exploring: lessons.opened_web = true
	if m == Mode.SETTINGS: _story_options.visible = not game.exploring
	if m == Mode.STATUS: _write_status()
	for f: Callable in _marks: f.call()
	if m == Mode.TITLE:
		var climb := session.climb
		_begin.text = "Begin" if climb.role == "" else ("Be born again" if climb.fallen else "Continue as %s" % _a(Roles.ALL[climb.role].name))
		_notice.text = {"old": "Your newest save was damaged, so the one before it was used.", "broken": "Your save could not be read. Your rank and quests are safe, but this life begins in a new place.",
			"full": "This computer does not let the game save. Your life will be lost when you close it."}.get(session.trouble, "")
	if m == Mode.GUIDE:
		guide.open(_field_notes())
		if game.exploring and expedition.run.kind in guide._ids: guide.choose(expedition.run.kind)
	if m == Mode.EXPLORE: _field_aids(1.0)
	_held = false
	_tries = 0
	if m != Mode.PLAY and game != null: game.player.input = {}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m in [Mode.PLAY, Mode.EXPLORE] else Input.MOUSE_MODE_VISIBLE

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
		# Keep both choices readable on sunlit foliage as well as at night.
		for state: String in ["normal", "hover", "pressed"]:
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0.025,0.065,0.048,0.82) if state == "normal" else Color(0.14,0.27,0.16,0.93)
			bg.set_corner_radius_all(5)
			bg.set_content_margin_all(9)
			bg.content_margin_left = 14
			bg.content_margin_right = 14
			b.add_theme_stylebox_override(state,bg)
		b.pressed.connect(speak.bind(l))
		_tongues.add_child(b)
		_marks.append(func() -> void: b.modulate = Color("cff7ad") if (l == "ko") == Say.korean() else Color(0.90,0.92,0.90,0.84))

## Opens a screen that knows where to go back to.
func _open(m: Mode) -> void:
	_from[m] = mode
	_go(m)

func _return() -> void:
	var to: Mode = _from.get(mode, Mode.TITLE)
	if to == Mode.PLAY: _play()
	else: _go(to)

func to_title() -> void:
	if game.exploring: expedition.release()
	session.home()
	hud.reset()
	_save()
	_go(Mode.TITLE)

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
		_save()
		_go(Mode.RESULT)
		return
	if _speed.round_ != was: _picture(_speed.quality)
	if get_window().has_focus() or DisplayServer.get_name() == "headless": _check_text.text = "Picture: %s. This takes about %d seconds or less." % [SpeedCheck.ROUNDS[_speed.round_][0], 6 * (SpeedCheck.ROUNDS.size() - _speed.round_)]
	_check_bar.value = _speed.part()
	game.player.yaw += dt * 0.35
	game.player.input = {"forward": 1.0}
	advance(dt)
	_vista.pan(dt)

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
	hud.reset()
	var r := game.player.role
	web_view.you = r
	web_view.selected = r
	lessons = Lessons.new()
	lessons.begin(game, settings.taught)
	hud.lessons = lessons
	_save()
	_play()

## Nobody chooses what to be: at birth it is one of the lowest animals of the web, and when you rise one of the next rank.
func be_born() -> void:
	var rising := session.climb.stage() == "ready" and not session.climb.fallen
	var r := session.climb.lot()
	if r.is_empty(): return
	await _live_as(r)
	hud.say(("You have risen. Now you are: %s." if rising else "You are born: %s.") % Roles.ALL[r].name.to_lower(), 6.0)

func _live_as(r: String) -> void:
	session.live_as(r)
	await _enter()

## The keys are the same for every animal; what they do is its own.
static func _abilities(d: Dictionary) -> Array:
	return [["Q", d.skill[0], d.skill[1]], ["Click", d.strike[0], d.strike[1]], ["Space", d.leap[0], d.leap[1]], ["Always", d.sense[0], d.sense[1]]]

static func _river_words(sky: Weather) -> String:
	var cm := roundi(sky.level() * 100.0)
	var way := sky.tendency()
	var high := ["The river stands %d cm above its middle height and falls.", "The river stands %d cm above its middle height.", "The river stands %d cm above its middle height and rises."]
	var low := ["The river stands %d cm below its middle height and falls.", "The river stands %d cm below its middle height.", "The river stands %d cm below its middle height and rises."]
	return (high if cm >= 0 else low)[way + 1] % absi(cm)

func _field_notes() -> Dictionary:
	if not game.exploring: return game.journal
	var notes := game.journal.duplicate()
	if not notes.has(expedition.run.kind): notes[expedition.run.kind] = {"seen":1}
	return notes

func _strength_line() -> String:
	var st := game.player.stamina
	return "[color=#bce594]%s   %d / %d[/color]" % [Say.t("Strength"), roundi(st.value * st.capacity * 100), roundi(st.capacity * 100)]

func _write_status() -> void:
	for c: Node in _rise.get_children():
		_rise.remove_child(c)
		c.queue_free()
	if game.exploring:
		var r := expedition.run
		explorer_hud.refresh(r, expedition.warning, expedition.message, true)
		_status_title.text = explorer_hud._title
		var details := "[b]%s[/b]    %s    [color=#bce594]%s[/color]\n" % [
			Say.t("Stage %d of %d" % [r.rank, Roles.MAX_RANK]), explorer_hud._goal, explorer_hud._progress()]
		details += _strength_line() + "\n"
		if r.finished() and r.health > 0:
			details += "[color=#e3a94f]Enter[/color]   %s\n" % Say.t("Begin a new expedition" if r.rank == Roles.MAX_RANK else "Advance to the next stage")
		details += "\n%s   %s\n\n" % [Say.t(Weather.season(game.forest.sky.day)), Say.t(game.forest.sky.kind)]
		for tip: Array in explorer_hud._tips:
			details += "[color=#e3a94f]%s[/color]    %s\n" % [tip[0], tip[1]]
		_status.text = details
		_status.scroll_to_line(0)
		return
	var p := game.progress
	var d: Dictionary = Roles.ALL[p.role]
	_status_title.text = ("Young %s" if p.growth < 1.0 else "%s") % (d.name.to_lower() if p.growth < 1.0 else d.name)
	var t := "[b]%s[/b]  [color=#e3a94f]%s[/color]\n" % ["Stage %d of %d" % [p.rank(), Roles.MAX_RANK], "Next animal is drawn at random" if p.rank() < Roles.MAX_RANK else "Legend"]
	t += _strength_line() + "\n"
	for k in range(Roles.MAX_RANK, 0, -1):
		var here := k == p.rank()
		var names := PackedStringArray()
		for who: String in Roles.of_rank(k):
			var species: String = Roles.ALL[who].name
			names.append("[color=#d8f19f][b]%s[/b][/color]" % species if who == p.role else species)
		var colour := "eef3e6" if k == p.rank() + 1 else "a7b5a1"
		t += "[color=#%s]%s  %d   %s[/color]\n" % [colour, "\u25cf" if here else "\u25cb", k, "  \u00b7  ".join(names)]
	if session.climb.legends > 0: t += "[color=#e3a94f]Legend of the forest \u00d7%d[/color]\n" % session.climb.legends
	t += "\n[color=#a9bba0]%s: %s[/color]  [color=#a9bba0]%s[/color]\n" % [Weather.season(game.forest.sky.day), game.forest.sky.kind, _river_words(game.forest.sky)]
	var heat := game.player.heat_state()
	t += "[color=#%s]%s[/color]\n\n" % ["b5c2ad" if heat == "Comfortable" else "e3a94f", {
		"Comfortable": "Body temperature is comfortable.",
		"Cold": "Cold. Warm up in sunlight to heal faster.",
		"Hot": "Hot. Rest in shade to heal faster.",
	}[heat]]
	if p.growth < 1.0:
		t += "[b]Growth %d%%[/b]  [color=#a9d17e]%s[/color]\n" % [int(p.growth * 100.0), Hud.food_line(p)]
		t += "[color=#b5c2ad]The amount left accounts for diet. Varied, preferred food helps you grow faster.\nQuest progress starts at full growth.[/color]\n\n"
	if not p.goals().is_empty():
		t += "[b]%s[/b]\n" % ("One random quest to rise" if p.rank() < Roles.MAX_RANK else "Quests")
		for q: Dictionary in p.goals():
			t += "[color=#%s]%s  %s[/color]\n" % ["a9d17e" if q.done else "eef3e6", "\u2713" if q.done else "\u25cb", p.line(q)]
	t += "\n"
	for s: Array in _abilities(d): t += "[color=#e3a94f]%s[/color]  [b]%s[/b]  [color=#b5c2ad]%s[/color]\n" % s
	_status.text = t
	_status.scroll_to_line(0)
	if not p.options().is_empty(): _button(_rise, "Rise: chance gives you an animal of the next rank" if p.rank() < Roles.MAX_RANK else "Begin a new life, as a legend", be_born)

func _quit() -> void:
	_save()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.EXPLORE: _go(Mode.REST)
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

func _catalogue() -> void:
	if game.exploring: expedition.release()
	_go(Mode.CATALOGUE)
	catalogue.open(expedition.run.kind)

func explore(id: String, stage := 1) -> void:
	if mode == Mode.LOADING or (id != "" and not expedition.Run.playable(game.web, id)): return
	if game.exploring: expedition.release()
	_go(Mode.LOADING)
	var habitat := expedition.choose(id, stage)
	session.practise(habitat)
	await _plant("The forest grows around you")
	expedition.start()
	explorer_hud.refresh(expedition.run, INF, "", _has_mouse())
	_go(Mode.EXPLORE)

func _toggle_aid(key: Key) -> void:
	var what := "outline" if key == KEY_F else "map"
	settings.set(what, not settings.get(what))
	settings.save()
	lines.on = settings.outline
	hud.map.on = settings.map
	for f: Callable in _marks: f.call()
	if what == "outline":
		var notice := "What you can eat has an outline." if settings.outline else "Outlines are off."
		if game.exploring: expedition.tell(notice)
		else: game.said.emit(notice, 1.8)
	if game.exploring: _field_aids(1.0)

func _field_aids(dt: float) -> void:
	_field_map.on = settings.map and not expedition.underground()
	_field_map.step(dt, expedition.run, expedition.body.extent)
	lines.step(dt, expedition.run)

func _explore_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: _go(Mode.REST)
			KEY_ENTER, KEY_KP_ENTER:
				if expedition.run.health <= 0.0: explore(expedition.run.kind)
				elif expedition.run.finished(): explore("", expedition.run.rank % Roles.MAX_RANK + 1)
			KEY_TAB:
				_open(Mode.WEB)
				get_viewport().set_input_as_handled()
			KEY_J: _open(Mode.STATUS)
			KEY_E:
				if not waits():
					expedition.feed()
					_forage_delay = 0.45
			KEY_SPACE: if not waits(): _jump_pressed = true
			KEY_C:
				if not waits() and expedition.run.style in ["walk", "colony"] and not expedition.underground() and not game.player.stamina.exhausted:
					_crouch = not _crouch
			KEY_Q: if not waits(): expedition.special()
			KEY_F, KEY_M:
				if waits(): return
				if e.physical_keycode == KEY_F and (expedition.underground() or not expedition._entrance().is_empty()):
					expedition.nest_action()
					_crouch = false
				else: _toggle_aid(e.physical_keycode)
			KEY_G:
				if not expedition.underground(): _open(Mode.GUIDE)
				elif not waits(): expedition.switch_ant()
	elif e is InputEventMouseMotion and not waits():
		game.player.yaw -= e.screen_relative.x * 0.0021 * settings.mouse
		game.player.pitch = clampf(game.player.pitch - e.screen_relative.y * 0.0021 * settings.mouse, -1.25, 1.2)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: expedition.zoom(0.86)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: expedition.zoom(1.16)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if not waits(): expedition.attack()
			else:
				_tries += 1
				_asked = 0.0
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _explore_step(dt: float) -> void:
	var held := _has_mouse()
	if _held and not held:
		_go(Mode.REST)
		return
	_held = held
	if held: _loose = false
	elif _tries > 0 and not _loose:
		_asked += dt
		if _asked > 0.7: _loose = true
	if not waits():
		if _loose:
			var turn := edge_turn(get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size) * dt * settings.mouse
			game.player.yaw -= turn.x * 2.4
			game.player.pitch = clampf(game.player.pitch - turn.y * 1.4, -1.25, 1.2)
		var axis := _movement()
		var origin := game.world.origin
		var sprint := Input.is_physical_key_pressed(KEY_SHIFT)
		var grounded := expedition.run.style in ["walk", "colony"]
		if sprint or _jump_pressed or expedition.underground(): _crouch = false
		var up := 1.0 if _jump_pressed else _key(KEY_SPACE)
		up -= float(_crouch) if grounded else _key(KEY_C)
		_jump_pressed = false
		expedition.step(dt, axis, up, sprint)
		if game.player.stamina.exhausted: _crouch = false
		# Holding E may continue a meal. Entering a nest, handing over
		# supplies and tending a clutch always take a fresh key press.
		_forage_delay = maxf(0, _forage_delay - dt)
		if _forage_delay <= 0 and expedition.run.wait <= 0 and not sprint and Input.is_physical_key_pressed(KEY_E):
			if expedition.run.style != "colony" and not expedition._flight.at_nest:
				expedition.feed()
				_forage_delay = 0.25
		_field_aids(dt)
		if game.world.origin != origin: life.shift(Vector3(origin.x - game.world.origin.x,0,origin.y - game.world.origin.y) * World.SHIFT)
		if not expedition.underground():
			life.step(minf(dt,0.12))
			close.step(minf(dt,0.12))
			rain.step(dt, expedition.body.extent)
		sounds.step(dt, expedition)
	explorer_hud.refresh(expedition.run, expedition.warning, expedition.message, not waits())

func _unhandled_input(e: InputEvent) -> void:
	if mode == Mode.EXPLORE:
		_explore_input(e)
		return
	if mode in [Mode.REST, Mode.CATALOGUE]:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
			if mode == Mode.REST: _go(Mode.EXPLORE)
			else: to_title()
		return
	if mode in [Mode.LOADING, Mode.CHECK]: return
	if e is InputEventKey and e.pressed and not e.echo:
		if waits() and e.physical_keycode in [KEY_C, KEY_X, KEY_E, KEY_SPACE, KEY_Q, KEY_F, KEY_M]: return      # the forest stands still, and so do you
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
			KEY_F, KEY_M: if mode == Mode.PLAY: _toggle_aid(e.physical_keycode)
			KEY_C: if mode == Mode.PLAY and not game.player.stamina.exhausted: _crouch = not _crouch
			KEY_X:
				if mode == Mode.PLAY and not lessons.over:
					lessons.skip()
					_learned()
			KEY_E: if mode == Mode.PLAY: game.player.eat()
			KEY_SPACE:
				if mode == Mode.PLAY:
					_crouch = false
					game.player.jump()
			KEY_Q: if mode == Mode.PLAY: game.player.special()
			KEY_J:
				if mode == Mode.STATUS: _return()
				elif mode == Mode.PLAY: _open(Mode.STATUS)
		if e.physical_keycode in [KEY_TAB, KEY_ESCAPE]: get_viewport().set_input_as_handled()
	if mode != Mode.PLAY: return
	if e is InputEventMouseMotion and not waits():
		var p := game.player
		p.yaw -= e.screen_relative.x * 0.0021 * settings.mouse
		p.pitch = clampf(p.pitch - e.screen_relative.y * 0.0021 * settings.mouse, -1.25, 1.2)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var held := _has_mouse()
		if held or _loose: game.player.attack()
		if not held:         # this click takes the mouse back
			_tries += 1
			if _tries == 1: _asked = 0.0
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## In a web page only a click may take the mouse, and some browsers never give it.
func _has_mouse() -> bool: return not on_page or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
var on_page := Plain.page()

## The forest stands still until you click. If the browser then keeps the mouse for itself, you play without it.
func waits() -> bool: return mode in [Mode.PLAY, Mode.EXPLORE] and not _has_mouse() and not _loose

## With a free mouse the view goes on turning while the pointer is near an edge of the picture.
static func edge_turn(at: Vector2, all: Vector2) -> Vector2:
	var q := (at / all.max(Vector2.ONE) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	return Vector2(signf(q.x) * maxf(0.0, absf(q.x) - 0.72), signf(q.y) * maxf(0.0, absf(q.y) - 0.78)) / Vector2(0.28, 0.22)

func _key(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0

func _movement() -> Vector2:
	return Vector2(_key(KEY_D) + _key(KEY_RIGHT) - _key(KEY_A) - _key(KEY_LEFT),
		_key(KEY_W) + _key(KEY_UP) - _key(KEY_S) - _key(KEY_DOWN)).clamp(-Vector2.ONE, Vector2.ONE)

func _process(dt: float) -> void:
	if mode == Mode.EXPLORE:
		_explore_step(dt)
		return
	if mode == Mode.CHECK:
		check_step(dt)
		return
	if mode != Mode.PLAY: return
	var held := _has_mouse()
	if _held and not held:   # in a web page Esc only frees the mouse; the game never sees the key
		_go(Mode.PAUSE)
		return
	_held = held
	if held: _loose = false
	elif _tries > 0 and not _loose:
		_asked += dt
		if _asked > 0.7:
			_loose = true
			game.said.emit("This browser keeps the mouse. Move it to the edge of the picture to turn.", 6.0)
	hud.waiting = waits()
	if hud.waiting:            # the forest waits until you hold the mouse again, but it is all there
		_still(dt)
		return
	if _loose:
		var turn := edge_turn(get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size) * dt * settings.mouse
		game.player.yaw -= turn.x * 2.4
		game.player.pitch = clampf(game.player.pitch - turn.y * 1.4, -1.25, 1.2)
	if Input.is_physical_key_pressed(KEY_SHIFT): _crouch = false
	var axis := _movement()
	game.player.input = {"forward": axis.y, "side": axis.x,
		"sprint": Input.is_physical_key_pressed(KEY_SHIFT), "crouch": _crouch, "eat": Input.is_physical_key_pressed(KEY_E)}
	advance(dt)

## The picture while time stands still: weeds, small animals and fish are there, nothing moves.
func _still(dt: float) -> void:
	close.step(0.0)
	rain.step(0.0)
	game.bugs.step(0.0)
	game.shoals.step(0.0)
	game.smalls.step(0.0)
	lines.step(dt)

func _learned() -> void:
	if game.player.role not in settings.taught: settings.taught.append(game.player.role)
	settings.save()

func advance(dt: float) -> void:
	var before := game.world.origin
	game.step(dt)
	if game.player.stamina.exhausted: _crouch = false
	if game.world.origin != before: life.shift(Vector3(before.x - game.world.origin.x, 0, before.y - game.world.origin.y) * World.SHIFT)
	life.step(minf(dt, 0.25))
	rain.step(dt)
	close.step(minf(dt, 0.25))
	lines.step(dt)
	sounds.step(dt)
	if not lessons.over:
		lessons.step(dt)
		if lessons.over: _learned()
	_since_save += dt
	var was := session.trouble
	var ok := true
	if _since_save > 30.0:      # capture a consistent life now, then spread the file work over frames
		_since_save = 0.0
		ok = session.autosave()
	else: ok = session.continue_save()
	if not ok and was != "full" and mode == Mode.PLAY: hud.say("This computer does not let the game save.", 6.0)
