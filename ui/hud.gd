class_name Hud
extends Control
## As little as possible: three thin lines that appear when they matter, one line of words, and
## a card when you meet a new species.

const INK := Color("eef3e6")
const FONT := "res://assets/fonts/Inter-Regular.otf"
const RED := Color("e06a55")
const GOLD := Color("e3a94f")
const GREEN := Color("a9d17e")
const BLUE := Color("6db7e0")
## Signs for the two skills of each animal.
const SKILLS := {"frog": ["paw", "poison"], "piranha": ["frenzy", "bleeding"], "tapeti": ["strength", "hidden"], "ocelot": ["claw", "paw"], "caiman": ["frenzy", "roll"], "jaguar": ["claw", "roar"]}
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
var mark := ""                    ## how your last strike ended: miss, hit or kill
var _mark_left := 0.0
var shake := [0.0, 0.0]           ## a skill that is not ready shakes its sign
var _lit := [0.0, 0.0]
var dot := false                  ## the player wants a dot in the middle of the view

func setup(g: Game, f: Font) -> void:
	game = g
	font = f
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	g.said.connect(say)
	g.player.struck.connect(func(what: String, _n: Variant) -> void: mark = what; _mark_left = {"miss": 0.35, "hit": 0.35, "kill": 0.8}[what])
	g.player.refused.connect(func(skill: int) -> void: shake[skill - 1] = 0.35)
	g.news.connect(func(t: String) -> void: if t not in _news: _news.append(t))
	g.met.connect(func(k: String, first: bool) -> void:
		if first and _queue.size() < 4: _queue.append(k))

var lessons: Lessons
var _lesson_box := Rect2()
var _box := Rect2()                ## where your animal and its quests stand
var _look_wait := 0.0
var _prey: Wildlife.Actor
var _trail: Dictionary = {}       ## the smell at a jaguar's feet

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

## Everything that is wrong or special with you now. What can kill you soon comes first.
static func effects(g: Game) -> Array:
	var p := g.player
	var a := p.animal()
	var out := []
	var add := func(id: String, icon: String, text: String, c: Color, urgent: bool, part := -1.0) -> void: out.append({"id": id, "icon": icon, "text": text, "color": c, "urgent": urgent, "part": part})
	if a.health < 0.3: add.call("health", "health", "Badly wounded", RED, true)
	for n: Wildlife.Actor in g.wildlife.actors:
		if n.hunting and n.other is String and n.brain.state == AnimalBrain.CHARGE:
			add.call("danger", "danger", "Something is after you", RED, true)
			break
	if p.poison > 0.004: add.call("poison", "poison", "Poisoned", Color("b58be0"), a.health - p.poison < 0.15)
	if p.bleeding > 0.004: add.call("bleeding", "bleeding", "Bleeding", RED, a.health - p.bleeding < 0.15)
	if a.energy < 0.25: add.call("hunger", "food", "Starving" if a.energy < 0.1 else "Hungry", GOLD, a.energy < 0.1)
	if p.water < 0.25: add.call("thirst", "water", ("Your skin is drying out" if p.role == "frog" else "Dying of thirst") if p.water < 0.1 else ("Dry skin" if p.role == "frog" else "Thirsty"), BLUE, p.water < 0.1)
	if p.stamina.value < 0.15: add.call("tired", "strength", "Exhausted", GREEN, false)
	if p.frenzy > 0.0: add.call("frenzy", "frenzy", "Frenzy", RED, false, p.frenzy / p.frenzy_full)
	if p.frozen: add.call("hidden", "hidden", "Frozen: almost invisible", INK, false)
	elif p.role == "tapeti" and p.crouched > 0.9 and p._still > 0.1: add.call("still", "hidden", "Keep still", INK, false, clampf(p._still / lerpf(2.5, 1.0, p.growth()), 0.0, 1.0))
	elif p.crouched > 0.5 and p.cover() > 0.6: add.call("hidden", "hidden", "Hidden", INK, false)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.urgent and not y.urgent)
	return out

## Your two skills and how ready they are, 0..1.
static func skills(g: Game) -> Array:
	var p := g.player
	var signs: Array = SKILLS[p.role]
	var wait := 1.0 - p.cool / 0.9 if p._leap < 0.0 else 0.0
	return [{"name": p.r.skill1[0], "key": "Click", "icon": signs[0], "ready": clampf(wait, 0.0, 1.0), "tired": p.stamina.value < p.r.leap_cost, "always": false},
		{"name": p.r.skill2[0], "key": "" if p.role == "frog" else ("C" if p.r.special == "" else "Q"), "icon": signs[1], "ready": 1.0 if p.r.special == "" else clampf(1.0 - p.rest_special / maxf(p.rest_full, p.rest_special + 0.001), 0.0, 1.0), "tired": false, "always": p.role == "frog",
			"on": p.frozen or p.frenzy > 0.0 or p.role == "ocelot" and p.crouched > 0.5}]

## The prey you look at, if you hunt for it, and whether it knows about you.
func _watched() -> Wildlife.Actor:
	var p := game.player
	if p.r.attack not in ["pounce", "lunge", "bite"]: return null
	var from := p.pos
	var best: Wildlife.Actor = null
	var least := 0.22
	for n: Wildlife.Actor in game.wildlife.actors:
		var to := n.pos - from
		var d := to.length()
		if d > 8.0 + p.body.length * 9.0 or d < 0.05: continue
		var off := absf(angle_difference(p.yaw, atan2(-to.x, -to.z)))
		if off < least and p._can_eat(n) and game.world.clear_view(p.camera.position, n.pos + Vector3(0, n.body.length * 0.2, 0)):
			least = off
			best = n
	return best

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
	_mark_left = maxf(0.0, _mark_left - dt)
	for i in 2: shake[i] = maxf(0.0, shake[i] - dt)
	var s := skills(game)
	for i in 2: _lit[i] = move_toward(_lit[i], 1.0 if s[i].ready < 1.0 or shake[i] > 0.0 or s[i].get("on", false) else 0.38, dt * 2.5)
	_look_wait -= dt
	if _look_wait <= 0.0:
		_look_wait = 0.15
		var n := _watched()
		_prey = null if n == null else n
		_trail = {}
		if game.player.role == "jaguar" and game.alive and not game.player.swimming: _trail = game.trails.near(game.player.pos + game.player.fwd() * 0.8, 2.4)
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
		_words(Vector2(maxf((size.x - w) * 0.5, _box.end.x + 14.0), 38), "Practice mode", 17, Color("6db7e0"))
	if waiting:
		var w := font.get_string_size("Click to go on", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		_words(Vector2((size.x - w) * 0.5, size.y * 0.5), "Click to go on", 28, INK)
	_draw_middle()
	_draw_lesson()
	_draw_needs(v)
	_draw_skills()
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
		var top := 30.0 if not _lesson_box.intersects(Rect2(x - 8, 30, w, 78 + lines)) else _lesson_box.end.y + 10.0
		draw_rect(Rect2(x, top, w, 78 + lines), Color(0.035, 0.055, 0.045, 0.78 * a))
		draw_rect(Rect2(x, top, 3, 78 + lines), Color(WebView.COLORS[game.web.species[_card.group].group], a))
		_plain(Vector2(x + 18, top + 30), _card.name, 19, Color(INK, a))
		_plain(Vector2(x + 18, top + 50), _card.sci, 13, Color(WebView.COLORS[game.web.species[_card.group].group], a))
		draw_multiline_string(font, Vector2(x + 18, top + 72), _card.difference, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 14, -1, Color(INK, 0.8 * a))

## Middle of the view: an aiming dot if wanted, what your strike did, and whether your prey knows.
func _draw_middle() -> void:
	var mid := size * 0.5
	if dot: draw_circle(mid, 2.0, Color(INK, 0.55), true, -1.0, true)
	if _mark_left > 0.0:
		var a := clampf(_mark_left * 4.0, 0.0, 1.0)
		if mark == "miss": draw_arc(mid, 13.0, PI * 0.15, PI * 0.85, 16, Color(INK, a * 0.5), 1.6, true)
		else:
			var c := Color(RED if mark == "kill" else INK, a * 0.9)
			var far := 9.0 + (1.0 - a) * 5.0
			for k in 4:
				var way := Vector2.RIGHT.rotated(PI * 0.25 + k * PI * 0.5)
				draw_line(mid + way * far, mid + way * (far + (11.0 if mark == "kill" else 7.0)), c, 2.4 if mark == "kill" else 1.8, true)
	if _prey != null and is_instance_valid(_prey.body):
		var knows: bool = _prey.brain.state not in [AnimalBrain.CALM, AnimalBrain.STALK] or _prey.brain.alarm > 0.35
		var c := Color(GOLD if knows else GREEN, 0.95)
		var text := "It has noticed you" if knows else "It has not noticed you"
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		Icons.draw(self, "seen" if knows else "hidden", Vector2(mid.x - w * 0.5 - 14.0, mid.y + 56.0), 8.0, c)
		_words(Vector2(mid.x - w * 0.5, mid.y + 61.0), text, 13, c)
	elif not _trail.is_empty():
		var text := game.trails.words(_trail)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var c := Color(RED if _trail.blood else GOLD, 0.75 + 0.25 * game.trails.strength(_trail))
		_words(Vector2(mid.x - w * 0.5, mid.y + 61.0), text, 13, c)
		# a small arrow: the way it went, seen from where you look
		var turn := angle_difference(game.player.yaw, _trail.yaw)
		var at := Vector2(mid.x - w * 0.5 - 16.0, mid.y + 56.0)
		var way := Vector2.UP.rotated(-turn)
		draw_line(at - way * 6.0, at + way * 6.0, c, 2.0, true)
		for k: float in [-1.0, 1.0]: draw_line(at + way * 6.0, at + way * 1.0 + way.orthogonal() * 4.0 * k, c, 2.0, true)

## Lower left: thin lines for what you need, and above them what is wrong with you.
func _draw_needs(v: Array) -> void:
	var y := size.y - 34.0
	for i in [2, 3, 1, 0]:
		var a: float = _shown[i]
		if a <= 0.0: continue
		var c: Color = [RED, GOLD, GREEN, BLUE][i]
		if v[i] < 0.25: c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		_dim(Vector2(41, y), 11.0, a)
		Icons.draw(self, ["health", "food", "strength", "water"][i], Vector2(41, y), 7.5, Color(c, a))
		_words(Vector2(60, y + 5), ["Health", "Food", "Strength", "Skin" if game.player.role == "frog" else "Water"][i], 13, Color(INK, a * 0.9))
		draw_rect(Rect2(124, y - 2, 150, 4), Color(0, 0, 0, 0.45 * a))
		draw_rect(Rect2(124, y - 2, 150 * v[i], 4), Color(c, a))
		y -= 24.0
	y -= 8.0
	for e: Dictionary in effects(game).slice(0, 5):
		var a: float = 0.95 if not e.urgent else 0.7 + 0.3 * sin(_pulse * 7.0)
		_dim(Vector2(41, y), 13.0, a)
		Icons.draw(self, e.icon, Vector2(41, y), 9.0, Color(e.color, a))
		if e.part >= 0.0: draw_arc(Vector2(41, y), 14.5, -PI * 0.5, -PI * 0.5 + TAU * e.part, 32, Color(e.color, a), 2.0, true)
		_words(Vector2(63, y + 5), e.text, 15, Color(e.color.lerp(INK, 0.35), a))
		y -= 32.0

## One lesson at a time, high in the middle, on a dark plate so it can be read before bright leaves.
func _draw_lesson() -> void:
	_lesson_box = Rect2()
	if lessons == null or lessons.over or lessons.quiet or waiting: return
	var s := lessons.current()
	if s.is_empty(): return
	var lines: Array = [s.text]
	var w := font.get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var key := 0.0
	if s.key != "": key = font.get_string_size(s.key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 34.0
	var more := font.get_string_size(s.more, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var wide := maxf(w + key, more) + 44.0
	var tall := 92.0 if s.more != "" else 68.0
	var at := Vector2((size.x - wide) * 0.5, 58.0)
	if at.x < _box.end.x + 12.0:         # never over the quests: beside them, or below
		if _box.end.x + 24.0 + wide < size.x: at.x = _box.end.x + 12.0
		else: at.y = _box.end.y + 12.0
	_lesson_box = Rect2(at, Vector2(wide, tall))
	draw_rect(_lesson_box, Color(0.035, 0.055, 0.045, 0.82))
	draw_rect(Rect2(at + Vector2(0, tall - 3), Vector2(wide * (1.0 if lessons.ticked() else lessons.part), 3)), GREEN)
	var x := at.x + (wide - w - key) * 0.5
	if key > 0.0:
		draw_rect(Rect2(x, at.y + 12, key - 14.0, 26), Color(INK, 0.16))
		_plain(Vector2(x + 10, at.y + 30), s.key, 15, INK)
	if lessons.ticked(): Icons.draw(self, "done", at + Vector2(wide - 16, 14), 7.0, GREEN)
	_plain(Vector2(x + key, at.y + 32), s.text, 20, GREEN if lessons.ticked() else INK)
	if s.more != "": _plain(Vector2(at.x + (wide - more) * 0.5, at.y + 57), s.more, 15, Color(INK, 0.75))
	var hint := "X skips the lessons"
	_plain(Vector2(at.x + (wide - font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) * 0.5, at.y + tall - 11), hint, 12, Color(INK, 0.5))

## Something dark behind a sign, so it can be read in front of bright leaves.
func _dim(at: Vector2, r: float, a: float) -> void: draw_circle(at, r + 1.0, Color(0.02, 0.035, 0.03, 0.5 * a), true, -1.0, true)

## Lower right: your two skills. They stay faint until you use them.
func _draw_skills() -> void:
	var list := skills(game)
	for i in 2:
		var s: Dictionary = list[i]
		var a: float = _lit[i]
		var at := Vector2(size.x - 104.0 + i * 62.0 + sin(shake[i] * 60.0) * shake[i] * 14.0, size.y - 58.0)
		var ready: bool = s.ready >= 1.0 and not s.tired
		_dim(at, 19.0, a * 1.5)
		Icons.draw(self, s.icon, at, 10.5, Color(INK if ready else INK.darkened(0.45), a if ready else a * 0.75))
		if s.get("on", false): draw_arc(at, 21.0, 0, TAU, 40, Color(GREEN, a), 2.0, true)
		elif s.ready < 1.0:
			draw_arc(at, 21.0, 0, TAU, 40, Color(0, 0, 0, 0.4 * a), 2.4, true)
			draw_arc(at, 21.0, -PI * 0.5, -PI * 0.5 + TAU * s.ready, 40, Color(GOLD, a), 2.4, true)
		var word: String = s.key if s.key != "" else "always"
		var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_words(Vector2(at.x - w * 0.5, at.y + 37.0), word, 12, Color(INK, a * 0.9))

## Growth or quests, small, in the corner.
func _draw_status() -> void:
	var p := game.progress
	var name_: String = Roles.ALL[p.role].name
	var lines: Array = [name_] if p.growth < 1.0 else p.quests.map(func(q: Dictionary) -> String: return p.line(q))
	var wide := 0.0
	for l: String in lines: wide = maxf(wide, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	var high := 46.0 if p.growth < 1.0 else 38.0 + lines.size() * 19.0 + (22.0 if not p.options().is_empty() else 0.0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.05, 0.04, 0.55)
	box.set_corner_radius_all(4)
	_box = Rect2(20, 22, maxf(wide + (20.0 if p.growth >= 1.0 else 0.0), 160.0) + 26.0, high)
	draw_style_box(box, _box)
	if p.growth < 1.0:
		_words(Vector2(32, 44), "Young " + name_.to_lower(), 15, Color(INK, 0.85))
		draw_rect(Rect2(32, 54, 150, 3), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(32, 54, 150 * p.growth, 3), Color("a9d17e"))
		return
	_words(Vector2(32, 44), name_, 15, Color(INK, 0.85))
	var y := 66.0
	for q: Dictionary in p.quests:
		var c := Color(GREEN, 0.9) if q.done else Color(INK, 0.9)
		Icons.draw(self, "done" if q.done else "open", Vector2(38, y - 5), 6.0, c)
		_words(Vector2(52, y), p.line(q), 14, c)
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
