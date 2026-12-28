class_name Main
extends Node
## Start screen, menus and controls around the running Game.

enum Mode { LOADING, TITLE, PLAY, PAUSE, WEB, GUIDE, DEAD }
const INK := Color("eef3e6")
const DIM := Color("b5c2ad")

var mode := Mode.LOADING
var settings := Settings.new()
var game: Game
var hud := Hud.new()
var web_view := WebView.new()
var sounds := Soundscape.new()
var life := SmallLife.new()
var seed_value := 7
var _font := SystemFont.new()
var _ui := CanvasLayer.new()
var _root := Control.new()
var _screens: Dictionary = {}
var _crouch := false
var _taught := 0.0
var _lesson := 0
var _guide: RichTextLabel
var _guide_title: Label
var _death: Label
var _death_text: Label

const LESSONS := [[2.0, "W A S D to walk. Move the mouse to look."], [11.0, "Shift runs. C stalks: slow, low and hard to notice."],
	[21.0, "Creep close, then click to pounce. A miss costs strength."], [31.0, "E eats remains, or crabs and insects near you."],
	[41.0, "Tab opens the food web. G opens your field guide."], [51.0, "Jaguars, pumas and big snakes hunt you too. Listen."]]

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_font.font_names = ["Avenir Next", "Helvetica Neue", "Noto Sans", "DejaVu Sans"]
	add_child(_ui)
	_ui.add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # or it would swallow every look and click
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 18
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
	_go(Mode.LOADING)
	await get_tree().process_frame
	await get_tree().process_frame
	load_world()

## Words keep a readable size on every screen; the 3D picture is drawn at a size the Mac can keep up with.
func _fit() -> void:
	var w := get_tree().root
	var high := float(w.size.y)
	w.content_scale_factor = clampf(high / 900.0, 0.75, 4.0)
	w.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	w.scaling_3d_scale = clampf([720.0, 960.0, 1300.0][settings.quality] / maxf(high, 1.0), 0.4, 1.0)

func load_world() -> void:
	game = Game.new()
	add_child(game)
	game.setup(seed_value, settings.quality)
	game.journal = settings.journal
	game.atmosphere = Atmosphere.new()
	game.add_child(game.atmosphere)
	game.atmosphere.setup(settings.quality)
	game.atmosphere.fog_on = settings.fog
	game.begin()
	game.add_child(life)
	life.setup(game)
	game.add_child(sounds)
	sounds.setup(game)
	game.died.connect(_on_died)
	game.met.connect(func(_k: String, first: bool) -> void: if first: settings.save())
	hud.setup(game, _font)
	_root.add_child(hud)
	_root.move_child(hud, 0)
	web_view.setup(game.web, game.eco(), "ocelot")
	web_view.journal = game.journal
	_root.add_child(web_view)
	_volume()
	game.step(0.001)
	_go(Mode.TITLE)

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

func _space(box: Container, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	box.add_child(c)

func _build_screens() -> void:
	var b := _screen(Mode.LOADING, 1.0)
	_label(b, "The forest is growing", 34)
	_label(b, "391 species are finding their places. This takes a few seconds.", 18, DIM)
	b = _screen(Mode.TITLE, 0.45)
	_label(b, "Jungle Food Web", 54)
	_label(b, "You are an ocelot in the Amazon. Eat, and do not be eaten.", 20, DIM)
	_space(b, 22)
	_button(b, "Enter the forest", _play)
	_button(b, "Settings", func() -> void: _go(Mode.PAUSE))
	_button(b, "Quit", _quit)
	b = _screen(Mode.PAUSE, 0.80)
	_label(b, "Paused", 38)
	_space(b, 8)
	_button(b, "Return to the forest", _play)
	_button(b, "Food web", func() -> void: _go(Mode.WEB))
	_button(b, "Field guide", func() -> void: _go(Mode.GUIDE))
	_space(b, 14)
	_choice(b, "Picture", ["Low", "Medium", "High"], func() -> int: return settings.quality, func(i: int) -> void:
		settings.quality = i
		game.set_quality(i)
		_fit())
	_choice(b, "Mist", ["Off", "On"], func() -> int: return int(settings.fog), func(i: int) -> void:
		settings.fog = i == 1
		game.atmosphere.fog_on = settings.fog
		_sky())
	_choice(b, "Go to", ["Dawn", "Noon", "Dusk", "Night"], func() -> int: return -1, func(i: int) -> void:
		game.skip_to([6.4, 12.0, 17.6, 21.5][i])
		_sky())
	_slider(b, "Mouse speed", 0.2, 3.0, settings.mouse, func(v: float) -> void: settings.mouse = v)
	_slider(b, "Sound", 0.0, 1.0, settings.volume, func(v: float) -> void:
		settings.volume = v
		_volume())
	_space(b, 14)
	_button(b, "Quit", _quit)
	b = _screen(Mode.DEAD, 0.74)
	_death = _label(b, "", 38)
	_death_text = _label(b, "", 19, DIM)
	_space(b, 18)
	_button(b, "Live again", func() -> void:
		game.live_again()
		life._home = Vector3.INF
		hud.reset()
		_play())
	_button(b, "Food web", func() -> void: _go(Mode.WEB))
	_button(b, "Quit", _quit)
	b = _screen(Mode.GUIDE, 0.90)
	b.offset_right = 1000
	b.offset_top = 60
	b.offset_bottom = -40
	b.alignment = BoxContainer.ALIGNMENT_BEGIN
	_guide_title = _label(b, "", 32)
	_label(b, "Every species you have seen clearly or eaten. G closes this.", 16, DIM)
	_guide = RichTextLabel.new()
	_guide.bbcode_enabled = true
	_guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(_guide)

func _row(box: Container, name_: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	box.add_child(h)
	var l := _label(h, name_, 17, DIM)
	l.custom_minimum_size.x = 130
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h

func _choice(box: Container, name_: String, names: Array, now: Callable, pick: Callable) -> void:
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
func _sky() -> void: game.atmosphere.apply(game.cycle, game.forest.weather, 1.0)

func _go(m: Mode) -> void:
	mode = m
	for k: int in _screens: _screens[k].visible = k == m
	hud.visible = m == Mode.PLAY
	web_view.visible = m == Mode.WEB
	if m == Mode.WEB: web_view.eco = game.eco()
	if m == Mode.GUIDE: _write_guide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m == Mode.PLAY else Input.MOUSE_MODE_VISIBLE

func _play() -> void:
	if not game.alive: _go(Mode.DEAD)
	else: _go(Mode.PLAY)

func _quit() -> void:
	settings.save()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY: _go(Mode.PAUSE)

func _write_guide() -> void:
	var n := game.journal.size()
	_guide_title.text = "Field guide: %d of %d species" % [n, game.web.kinds.size()]
	var by := {}
	for id: String in game.journal:
		if not game.web.kinds.has(id): continue
		var k: Dictionary = game.web.kinds[id]
		by.get_or_add(game.web.species[k.group].group, []).append(k)
	var t := ""
	for g: String in WebView.NAMES:
		if not by.has(g): continue
		by[g].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name < b.name)
		t += "\n[font_size=21]%s[/font_size]\n" % WebView.NAMES[g]
		for k: Dictionary in by[g]:
			var e: int = game.journal[k.id].eaten
			t += "[color=#%s]%s[/color]  [color=#8fa088]%s[/color]%s\n[color=#b5c2ad]%s[/color]\n" % [WebView.COLORS[g].to_html(false), k.name, k.sci, "  eaten %d" % e if e > 0 else "", k.difference]
	_guide.text = t if t != "" else "\nNothing yet. Look closely at an animal to learn its name."

func _on_died(why: String) -> void:
	var by := ""
	if game.web.species.has(why): by = "You were killed by %s." % _a(game.last_attacker.name if game.last_attacker.group == why else game.web.species[why].name)
	else: by = {"hunger": "You starved.", "poison": "You were killed by poison.", "a rival": "You were killed by a rival.", "old age": "You died of old age."}.get(why, "You died: %s." % why)
	_death.text = by
	var names := {}
	for k: String in game.meals: names[game.web.kinds[k].name] = names.get(game.web.kinds[k].name, 0) + 1
	var ate := ", ".join(names.keys().map(func(x: String) -> String: return x if names[x] == 1 else "%s ×%d" % [x, names[x]]))
	_death_text.text = "You lived %s.\n%s\n\nNothing is wasted here. Your body now feeds vultures, beetles and fungi, and they feed the trees." % [_span(game.lived), "You ate: " + ate + "." if ate != "" else "You ate nothing."]
	settings.save()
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
	if mode == Mode.LOADING: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				if mode == Mode.PLAY: _go(Mode.PAUSE)
				elif mode != Mode.TITLE: _play()
			KEY_TAB:
				if mode == Mode.WEB: _play()
				elif mode == Mode.PLAY: _go(Mode.WEB)
			KEY_G:
				if mode == Mode.GUIDE: _play()
				elif mode == Mode.PLAY: _go(Mode.GUIDE)
			KEY_C: _crouch = not _crouch
			KEY_E: if mode == Mode.PLAY: game.player.bite_or_eat()
		if e.physical_keycode in [KEY_TAB, KEY_ESCAPE]: get_viewport().set_input_as_handled()
	if mode != Mode.PLAY: return
	if e is InputEventMouseMotion:
		var p := game.player
		p.yaw -= e.screen_relative.x * 0.0021 * settings.mouse
		p.pitch = clampf(p.pitch - e.screen_relative.y * 0.0021 * settings.mouse, -1.25, 1.2)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: game.player.pounce()

func _key(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0

func _process(dt: float) -> void:
	if mode != Mode.PLAY: return
	game.player.input = {"forward": _key(KEY_W) + _key(KEY_UP) - _key(KEY_S) - _key(KEY_DOWN), "side": _key(KEY_D) + _key(KEY_RIGHT) - _key(KEY_A) - _key(KEY_LEFT),
		"sprint": Input.is_physical_key_pressed(KEY_SHIFT), "crouch": _crouch}
	advance(dt)

func advance(dt: float) -> void:
	var before := game.world.origin
	game.step(dt)
	if game.world.origin != before: life.shift(Vector3(before.x - game.world.origin.x, 0, before.y - game.world.origin.y) * World.SHIFT)
	life.step(minf(dt, 0.25))
	sounds.step(dt)
	_taught += dt
	if _lesson < LESSONS.size() and _taught > LESSONS[_lesson][0]:
		hud.say(LESSONS[_lesson][1], 7.0)
		_lesson += 1
