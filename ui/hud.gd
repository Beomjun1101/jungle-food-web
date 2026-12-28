class_name Hud
extends Control
## As little as possible: three thin lines that appear when they matter, one line of words, and
## a card when you meet a new species.

const INK := Color("eef3e6")
var game: Game
var font: Font
var waiting := false              ## the page has let go of the mouse
var _text := ""
var _left := 0.0
var _news: Array = []             ## growth and quest news, one after another
var _news_left := 5.0
var _card: Dictionary = {}
var _card_left := 0.0
var _queue: Array = []
var _shown := [0.0, 0.0, 0.0, 0.0]
var _pulse := 0.0
var _pain := 0.0
var _last := 1.0

func setup(g: Game, f: Font) -> void:
	game = g
	font = f
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	g.said.connect(say)
	g.news.connect(func(t: String) -> void: if t not in _news: _news.append(t))
	g.met.connect(func(k: String, first: bool) -> void:
		if first and _queue.size() < 4: _queue.append(k))

func say(t: String, secs: float) -> void:
	_text = t
	_left = secs

func reset() -> void:
	_pain = 0.0
	_last = 1.0
	_left = 0.0
	_queue.clear()
	_news.clear()
	_news_left = 5.0

func _values() -> Array:
	var a := game.player.animal()
	return [clampf(a.health, 0, 1), clampf(a.energy, 0, 1), game.player.stamina.value, game.player.water]

func _process(dt: float) -> void:
	if game == null or not visible: return
	_left = maxf(0.0, _left - dt)
	_card_left -= dt
	if not _news.is_empty():
		_news_left -= dt
		if _news_left <= 0.0:
			_news.pop_front()
			_news_left = 5.0
	if _card_left <= -0.4 and not _queue.is_empty():
		_card = game.web.kinds[_queue.pop_front()]
		_card_left = 6.0
	var v := _values()
	if v[0] < _last - 0.01: _pain = 1.0
	_last = v[0]
	_pain = maxf(0.0, _pain - dt * 0.7)
	_pulse += dt
	for i in 4: _shown[i] = move_toward(_shown[i], 1.0 if v[i] < [0.95, 0.75, 0.97, 0.7][i] else 0.0, dt * 1.2)
	queue_redraw()

func _words(p: Vector2, t: String, fs: int, c: Color) -> void:
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.55 * c.a))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _draw() -> void:
	if game == null: return
	var v := _values()
	# wounds darken the edges of what you see
	var hurt := clampf(_pain * 0.8 + (0.45 - v[0]) * 1.2, 0.0, 0.85)
	if hurt > 0.0:
		var dark := Color(0.22, 0.01, 0.0, hurt)
		var none := Color(dark, 0.0)
		var m := size * Vector2(0.24, 0.30)
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - m.x, m.y), m], [dark, dark, none, none])
		draw_polygon([Vector2(0, size.y), size, size - m, Vector2(m.x, size.y - m.y)], [dark, dark, none, none])
		draw_polygon([Vector2.ZERO, m, Vector2(m.x, size.y - m.y), Vector2(0, size.y)], [dark, none, none, dark])
		draw_polygon([Vector2(size.x, 0), Vector2(size.x - m.x, m.y), size - m, size], [dark, none, none, dark])
	_draw_senses()
	_draw_status()
	if game.progress.practice:
		var w := font.get_string_size("Practice mode", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_words(Vector2((size.x - w) * 0.5, 38), "Practice mode", 17, Color("6db7e0"))
	if waiting:
		var w := font.get_string_size("Click to go on", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		_words(Vector2((size.x - w) * 0.5, size.y * 0.5), "Click to go on", 28, INK)
	var y := size.y - 34.0
	for i in [2, 3, 1, 0]:
		var a: float = _shown[i]
		if a <= 0.0: continue
		var low: bool = v[i] < 0.25
		var c: Color = [Color("e06a55"), Color("e3a94f"), Color("a9d17e"), Color("6db7e0")][i]
		if low: c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		_words(Vector2(32, y + 5), ["Health", "Food", "Strength", "Skin" if game.player.role == "frog" else "Water"][i], 13, Color(INK, a * 0.9))
		draw_rect(Rect2(98, y - 2, 150, 4), Color(0, 0, 0, 0.45 * a))
		draw_rect(Rect2(98, y - 2, 150 * v[i], 4), Color(c, a))
		y -= 22.0
	if _left > 0.0:
		var w := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_words(Vector2((size.x - w) * 0.5, size.y - 92), _text, 19, Color(INK, minf(1.0, _left * 2.0)))
	if not _news.is_empty():
		var w := font.get_string_size(_news[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_words(Vector2((size.x - w) * 0.5, size.y * 0.2), _news[0], 22, Color(Color("f0c46a"), clampf(minf(_news_left, 5.0 - _news_left) * 3.0, 0.0, 1.0)))
	if _card_left > 0.0:
		var a := minf(1.0, minf(_card_left, (6.0 - _card_left) * 2.5))
		var w := 330.0
		var x := size.x - w - 30.0
		var lines := font.get_multiline_string_size(_card.difference, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 14).y
		draw_rect(Rect2(x, 30, w, 78 + lines), Color(0.035, 0.055, 0.045, 0.78 * a))
		draw_rect(Rect2(x, 30, 3, 78 + lines), Color(WebView.COLORS[game.web.species[_card.group].group], a))
		_plain(Vector2(x + 18, 60), _card.name, 19, Color(INK, a))
		_plain(Vector2(x + 18, 80), _card.sci, 13, Color(WebView.COLORS[game.web.species[_card.group].group], a))
		draw_multiline_string(font, Vector2(x + 18, 102), _card.difference, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 14, -1, Color(INK, 0.8 * a))

## Growth or quests, small, in the corner.
func _draw_status() -> void:
	var p := game.progress
	var name_: String = Roles.ALL[p.role].name
	var lines: Array = [name_] if p.growth < 1.0 else p.quests.map(func(q: Dictionary) -> String: return "\u25cb " + p.line(q))
	var wide := 0.0
	for l: String in lines: wide = maxf(wide, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	var high := 46.0 if p.growth < 1.0 else 38.0 + lines.size() * 19.0 + (22.0 if not p.options().is_empty() else 0.0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.05, 0.04, 0.55)
	box.set_corner_radius_all(4)
	draw_style_box(box, Rect2(20, 22, maxf(wide, 160.0) + 26.0, high))
	if p.growth < 1.0:
		_words(Vector2(32, 44), "Young " + name_.to_lower(), 15, Color(INK, 0.85))
		draw_rect(Rect2(32, 54, 150, 3), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(32, 54, 150 * p.growth, 3), Color("a9d17e"))
		return
	_words(Vector2(32, 44), name_, 15, Color(INK, 0.85))
	var y := 66.0
	for q: Dictionary in p.quests:
		_words(Vector2(32, y), ("\u2713 " if q.done else "\u25cb ") + p.line(q), 14, Color("a9d17e", 0.9) if q.done else Color(INK, 0.9))
		y += 19.0
	if not p.options().is_empty(): _words(Vector2(32, y + 4), "Press J to rise", 15, Color("e3a94f"))

const SENSE := {"move": Color("e8f0c0"), "blood": Color("e0503c"), "sound": Color("cfe3f2"), "ripple": Color("6db7e0"), "scent": Color("e3a94f"), "fear": Color("f0805f"), "goal": Color("a9d17e")}
## What your special sense tells you: a soft mark where it comes from, or a glow at that side.
func _draw_senses() -> void:
	var cam := game.player.camera
	if not cam.is_inside_tree(): return
	var all: Array = game.player.sensed.duplicate()
	if not game.errand.is_empty(): all.append({"pos": game.errand.pos, "power": 1.0, "kind": "goal"})
	var mid := size * 0.5
	for s: Dictionary in all:
		var c: Color = SENSE[s.kind]
		var a := clampf(float(s.power), 0.1, 1.0) * 0.6
		var ripple := fposmod(_pulse * 0.8 + s.pos.x * 0.37, 1.0)
		var at := cam.unproject_position(s.pos)
		if not cam.is_position_behind(s.pos) and Rect2(Vector2.ZERO, size).grow(-20).has_point(at):
			draw_arc(at, 7.0 + ripple * 16.0, 0, TAU, 28, Color(c, a * (1.0 - ripple)), 1.6, true)
			draw_circle(at, 2.2, Color(c, a))
		else:
			var l: Vector3 = cam.global_basis.inverse() * (s.pos - cam.global_position)
			var way := Vector2(l.x, -l.y * 0.3).normalized() if absf(l.x) > 0.01 else Vector2.DOWN
			if l.z > 0.0 and absf(way.x) < 0.5: way = Vector2(signf(l.x) * 0.5, 0.86)
			var edge := mid + way * minf(mid.x / maxf(absf(way.x), 0.01), mid.y / maxf(absf(way.y), 0.01)) * 0.95
			draw_arc(edge, 20.0, way.angle() + PI - 0.9, way.angle() + PI + 0.9, 12, Color(c, a * 0.9), 3.0, true)

func _plain(p: Vector2, t: String, fs: int, c: Color) -> void: draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
