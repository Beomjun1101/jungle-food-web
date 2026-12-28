class_name Hud
extends Control
## As little as possible: three thin lines that appear when they matter, one line of words, and
## a card when you meet a new species.

const INK := Color("eef3e6")
var game: Game
var font: Font
var _text := ""
var _left := 0.0
var _card: Dictionary = {}
var _card_left := 0.0
var _queue: Array = []
var _shown := [0.0, 0.0, 0.0]
var _pain := 0.0
var _last := 1.0

func setup(g: Game, f: Font) -> void:
	game = g
	font = f
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	g.said.connect(say)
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

func _values() -> Array:
	var a := game.player.animal()
	return [clampf(a.health, 0, 1), clampf(a.energy, 0, 1), game.player.stamina.value]

func _process(dt: float) -> void:
	if game == null or not visible: return
	_left = maxf(0.0, _left - dt)
	_card_left -= dt
	if _card_left <= -0.4 and not _queue.is_empty():
		_card = game.web.kinds[_queue.pop_front()]
		_card_left = 6.0
	var v := _values()
	if v[0] < _last - 0.01: _pain = 1.0
	_last = v[0]
	_pain = maxf(0.0, _pain - dt * 0.7)
	for i in 3: _shown[i] = move_toward(_shown[i], 1.0 if v[i] < [0.95, 0.75, 0.97][i] else 0.0, dt * 1.2)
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
	var y := size.y - 34.0
	for i in [2, 1, 0]:
		var a: float = _shown[i]
		if a <= 0.0: continue
		var low: bool = v[i] < 0.25
		var c: Color = [Color("e06a55"), Color("e3a94f"), Color("a9d17e")][i]
		if low: c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		_words(Vector2(32, y + 5), ["Health", "Food", "Strength"][i], 13, Color(INK, a * 0.9))
		draw_rect(Rect2(98, y - 2, 150, 4), Color(0, 0, 0, 0.45 * a))
		draw_rect(Rect2(98, y - 2, 150 * v[i], 4), Color(c, a))
		y -= 22.0
	if _left > 0.0:
		var w := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_words(Vector2((size.x - w) * 0.5, size.y - 92), _text, 19, Color(INK, minf(1.0, _left * 2.0)))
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

func _plain(p: Vector2, t: String, fs: int, c: Color) -> void: draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
