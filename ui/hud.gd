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
const FIXED_COST := {"sniff": 0.06, "roll": 0.30, "frenzy": 0.10, "roar": 0.15}
## The sign for the skill of each animal.
const SKILLS := {"frog": "poison", "piranha": "frenzy", "tapeti": "strength", "ocelot": "claw", "caiman": "roll", "jaguar": "roar",
	"agouti": "sniff", "otter": "rush", "puma": "bound", "blackcaiman": "surge",
	"rat": "scurry", "paca": "splash", "armadillo": "dig", "tegu": "lash", "tayra": "sniff", "margay": "claw", "catfish": "whiskers",
	"eel": "shock", "boa": "coil", "arapaima": "gulp", "dolphin": "echo", "anaconda": "coil"}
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
var shake := 0.0                  ## a skill that is not ready shakes its sign
var _lit := 0.0
var _near := 0.0                  ## 1 while a click would hit something
var _aim_wait := 0.0
var _hits := false

func setup(g: Game, f: Font) -> void:
	game = g
	font = f
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(map)
	map.setup(g)
	g.said.connect(say)
	g.player.struck.connect(func(what: String, _n: Variant) -> void: mark = what; _mark_left = {"miss": 0.35, "hit": 0.35, "kill": 0.8}[what])
	g.player.refused.connect(func(what: int) -> void: if what == 2: shake = 0.35)
	g.news.connect(func(t: String) -> void: if t not in _news: _news.append(t))
	g.met.connect(func(k: String, first: bool) -> void:
		if first and _queue.size() < 4: _queue.append(k))

var map := Minimap.new()
var lessons: Lessons
var _lesson_box := Rect2()
var _box := Rect2()                ## where your animal and its quests stand

func say(t: String, secs: float) -> void:
	_text = t
	_left = secs

func reset() -> void:
	_pain = 0.0
	_last = 1.0
	_left = 0.0
	_aim_wait = 0.0
	_hits = false
	_near = 0.0
	_queue.clear()
	_news.clear()
	_news_left = 5.0

## Everything that is wrong or special with you now. What can kill you soon comes first.
static func effects(g: Game) -> Array:
	var p := g.player
	var a := p.animal()
	var out := []
	var add := func(id: String, icon: String, text: String, c: Color, urgent: bool, part := -1.0) -> void: out.append({"id": id, "icon": icon, "text": text, "color": c, "urgent": urgent, "part": part})
	if p.air < 0.22: add.call("air", "air", "Swim up for air", BLUE, true, p.air)
	if a.health < 0.3: add.call("health", "health", "Badly wounded", RED, true)
	for n: Wildlife.Actor in g.wildlife.actors:
		if n.hunting and n.other is String and n.brain.state == AnimalBrain.CHARGE:
			add.call("danger", "danger", "", RED, true)
			break
	if p.poison > 0.004: add.call("poison", "poison", "Poisoned", Color("b58be0"), a.health - p.poison < 0.15)
	if p.bleeding > 0.004: add.call("bleeding", "bleeding", "Bleeding", RED, a.health - p.bleeding < 0.15)
	if a.energy < 0.25: add.call("hunger", "food", "Starving" if a.energy < 0.1 else "Hungry", GOLD, a.energy < 0.1)
	if p.water < 0.25: add.call("thirst", "water", ("Your skin is drying out" if p.role == "frog" else "Dying of thirst") if p.water < 0.1 else ("Dry skin" if p.role == "frog" else "Thirsty"), BLUE, p.water < 0.1)
	if p.stamina.value < 0.15: add.call("tired", "strength", "Exhausted", GREEN, false)
	if p.frenzy > 0.0: add.call("frenzy", "frenzy", "Frenzy", RED, false, p.frenzy / p.frenzy_full)
	if p.slick > 0.0: add.call("slick", "poison", "Your skin is deadly", GREEN, false, p.slick / 10.0)
	if p._still > 0.0 and p.frozen: add.call("hidden", "hidden", "Frozen: almost invisible", INK, false)
	elif p.role == "tapeti" and p.crouched > 0.9 and p._still > 0.1: add.call("still", "hidden", "Keep still", INK, false, clampf(p._still / lerpf(2.5, 1.0, p.growth()), 0.0, 1.0))
	elif p._still > 0.0 and p.crouched > 0.5 and p.cover() > 0.6: add.call("hidden", "hidden", "Hidden", INK, false)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.urgent and not y.urgent)
	return out

## Your skill and how ready it is, 0..1.
static func skill(g: Game) -> Dictionary:
	var p := g.player
	var active: bool = p.frenzy > 0.0 or p.slick > 0.0 or p.sniff > 0.0 or p.scan > 0.0 or (p._leap >= 0.0 and p._kind == p.r.special)
	var locked: bool = p.r.special in ["scurry", "splash", "dig", "lash", "shock", "coil", "gulp"]
	var busy: bool = g.dangers.stun > 0.0 or (locked and p._feed > 0.0)
	if locked or p.r.special in ["rush", "bound", "surge"]: busy = busy or p._leap >= 0.0 or p.cool > 0.0
	if p.r.special in ["pounce", "zigzag"] and p._leap >= 0.0: busy = true
	if p.r.special in ["dig", "gulp"] and p.animal().energy > 0.97: busy = true
	var cost: float = p.r.dash[2] if not p.r.dash.is_empty() else p.r.get("cost", FIXED_COST.get(p.r.special, 0.12))
	var need := ""
	if p.r.special in ["rush", "surge"] and not p.swimming: need = "Swim first"
	if p.r.special in ["bound", "scurry", "dig", "pounce", "zigzag"] and p.swimming: need = "Go ashore"
	return {"name": p.r.skill[0], "key": "Q", "icon": SKILLS[p.role], "ready": clampf(1.0 - p.rest_special / maxf(p.rest_full, 0.001), 0.0, 1.0),
		"tired": p.stamina.exhausted or p.stamina.value < cost, "on": active, "busy": busy, "need": need}

func _values() -> Array:
	var a := game.player.animal()
	return [clampf(a.health, 0, 1), clampf(a.energy, 0, 1), game.player.stamina.value, game.player.water]

func _process(dt: float) -> void:
	if game == null or not visible: return
	map.step(dt)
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
	shake = maxf(0.0, shake - dt)
	var s := skill(game)
	_lit = move_toward(_lit, 1.0 if s.ready < 1.0 or shake > 0.0 or s.on else 0.6, dt * 2.5)
	_aim_wait -= dt
	# A frog can cross its entire reach between two ordinary aim checks.
	var frog := game.player.role == "frog"
	if frog or _aim_wait <= 0.0:
		_aim_wait = 0.1
		_hits = not waiting and game.player.in_reach()
	var aim := 1.0 if _hits else 0.0
	_near = aim if frog else move_toward(_near, aim, dt * 8.0)
	for i in 4: _shown[i] = move_toward(_shown[i], 1.0 if v[i] < [0.95, 0.75, 0.97, 0.7][i] else 0.0, dt * 1.2)
	queue_redraw()

func _words(p: Vector2, t: String, fs: int, c: Color) -> void:
	t = Say.t(t)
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
	if waiting:
		var w := font.get_string_size(Say.t("Click to go on"), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		_words(Vector2((size.x - w) * 0.5, size.y * 0.5 - 44.0), "Click to go on", 28, INK)
	_draw_warning()
	_draw_middle()
	_draw_lesson()
	_draw_needs(v)
	_draw_skill()
	_draw_interaction()
	if _left > 0.0:
		var w := font.get_string_size(Say.t(_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_words(Vector2((size.x - w) * 0.5, size.y - 92), _text, 19, Color(INK, minf(1.0, _left * 2.0)))
	if not _news.is_empty():
		var w := font.get_string_size(Say.t(_news[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_words(Vector2((size.x - w) * 0.5, size.y * 0.2), _news[0], 22, Color(Color("f0c46a"), clampf(minf(_news_left, 5.0 - _news_left) * 3.0, 0.0, 1.0)))
	if _card_left > 0.0:
		var a := minf(1.0, minf(_card_left, (6.0 - _card_left) * 2.5))
		var w := 330.0
		var x := size.x - w - 30.0
		var lines := font.get_multiline_string_size(Say.t(_card.difference), HORIZONTAL_ALIGNMENT_LEFT, w - 36, 14).y
		var high_: float = 22.0 + Minimap.R * 2.0 + 14.0 if map.visible else 30.0
		var top := high_ if not _lesson_box.intersects(Rect2(x - 8, high_, w, 78 + lines)) else _lesson_box.end.y + 10.0
		draw_rect(Rect2(x, top, w, 78 + lines), Color(0.035, 0.055, 0.045, 0.78 * a))
		draw_rect(Rect2(x, top, 3, 78 + lines), Color(WebView.COLORS[game.web.species[_card.group].group], a))
		_plain(Vector2(x + 18, top + 30), _card.name, 19, Color(INK, a))
		_plain(Vector2(x + 18, top + 50), _card.sci.replace(" ", "\u00a0"), 13, Color(WebView.COLORS[game.web.species[_card.group].group], a))
		draw_multiline_string(font, Vector2(x + 18, top + 72), Say.t(_card.difference), HORIZONTAL_ALIGNMENT_LEFT, w - 36, 14, -1, Color(INK, 0.8 * a))

## The notch moves with the camera. A hazard directly underfoot has no bearing.
func _way(at: Vector3) -> Vector2:
	var d := Vector2(at.x - game.player.pos.x, at.z - game.player.pos.z)
	return d.rotated(game.player.yaw).normalized()

func _alert() -> Dictionary:
	return game.dangers.warning() if game.alive and not waiting else {}

func _draw_warning() -> void:
	var d := _alert()
	if d.is_empty(): return
	var at := Vector2(size.x * 0.5, 34.0)
	var c: Color = [GOLD, Color("ff993d"), Color("ff6757")][d.level - 1]
	var beat := 0.5 + 0.5 * sin(_pulse * (2.0 + 2.0 * float(d.level)))
	var dark := Color(0.055, 0.035, 0.025, 0.9)
	draw_circle(at, 21.0, dark, true, -1.0, true)
	draw_circle(at, 18.5, Color(c, 0.65 + 0.35 * beat), false, 2.0, true)
	Icons.draw(self, "danger", at + Vector2.UP, 13.0, c.lerp(INK, 0.23 * beat))
	var way := _way(d.at)
	if way.is_zero_approx(): return
	var base := at + way * 18.0
	var side := way.orthogonal() * 6.0
	draw_colored_polygon([base - side * 1.4, at + way * 30.0, base + side * 1.4], dark)
	draw_colored_polygon([base - side, at + way * 27.0, base + side], c)

## The aiming cross, always there: pale with a dark rim, so it shows on leaves, water and night.
## It turns gold and closes a little when a click would hit.
static func draw_cross(canvas: Control, mid: Vector2, near_ := 0.0) -> void:
	var c := INK.lerp(GOLD, near_)
	var gap := 7.0 - 2.0 * near_
	for pass_ in 2:
		var ink := Color(0, 0, 0, 0.55) if pass_ == 0 else Color(c, 0.9)
		var more := 1.5 if pass_ == 0 else 0.0
		canvas.draw_circle(mid, 1.6 + more, ink, true, -1.0, true)
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			canvas.draw_line(mid + way * (gap - more), mid + way * (gap + 7.0 + more), ink, 2.0 + more * 2.0, true)

## Middle of the view: the aiming cross and what your strike did.
func _draw_middle() -> void:
	var mid := size * 0.5
	draw_cross(self, mid, _near)
	if _mark_left > 0.0:
		var a := clampf(_mark_left * 4.0, 0.0, 1.0)
		if mark == "miss": draw_arc(mid, 18.0, PI * 0.15, PI * 0.85, 16, Color(INK, a * 0.5), 1.6, true)
		else:
			var c := Color(RED if mark == "kill" else INK, a * 0.9)
			var far := 11.0 + (1.0 - a) * 5.0
			for k in 4:
				var way := Vector2.RIGHT.rotated(PI * 0.25 + k * PI * 0.5)
				draw_line(mid + way * far, mid + way * (far + (11.0 if mark == "kill" else 7.0)), c, 2.4 if mark == "kill" else 1.8, true)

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
	for e: Dictionary in effects(game).filter(func(x: Dictionary) -> bool: return x.id != "danger").slice(0, 5):      # the danger icon stays above the view
		var a: float = 0.95 if not e.urgent else 0.85 + 0.15 * sin(_pulse * 7.0)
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
	var w := font.get_string_size(Say.t(s.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var key := 0.0
	if s.key != "": key = font.get_string_size(Say.t(s.key), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 34.0
	var more := font.get_string_size(Say.t(s.more), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var wide := maxf(w + key, more) + 44.0
	var tall := 92.0 if s.more != "" else 68.0
	var at := Vector2((size.x - wide) * 0.5, 70.0)
	var left := _box.end.x + 12.0
	var right := (map.get_rect().position.x if map.visible else size.x) - 12.0
	if wide <= right - left: at.x = clampf(at.x, left, right - wide)
	else: at.y = maxf(_box.end.y, map.get_rect().end.y if map.visible else 0.0) + 12.0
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
	_plain(Vector2(at.x + (wide - font.get_string_size(Say.t(hint), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) * 0.5, at.y + tall - 11), hint, 12, Color(INK, 0.5))

## Something dark behind a sign, so it can be read in front of bright leaves.
func _dim(at: Vector2, r: float, a: float) -> void: draw_circle(at, r + 1.0, Color(0.02, 0.035, 0.03, 0.5 * a), true, -1.0, true)

## Lower right: your one skill. It is faint until it matters.
func _draw_skill() -> void:
	var s := skill(game)
	var a := maxf(_lit, 0.80 if s.need != "" else 0.70)
	var at := Vector2(size.x - 58.0 + sin(shake * 60.0) * shake * 14.0, size.y - 66.0)
	var ready: bool = s.on or (s.ready >= 1.0 and not s.tired and not s.busy and s.need == "")
	_dim(at, 24.0, a * 1.5)
	Icons.draw(self, s.icon, at, 13.0, Color(INK if ready else INK.darkened(0.32), a if ready else a * 0.82))
	if s.on: draw_arc(at, 26.0, 0, TAU, 44, Color(GREEN, a), 2.4, true)
	elif s.ready < 1.0:
		draw_arc(at, 26.0, 0, TAU, 44, Color(0, 0, 0, 0.4 * a), 2.8, true)
		if s.ready > 0.0: draw_arc(at, 26.0, -PI * 0.5, -PI * 0.5 + TAU * s.ready, 44, Color(GOLD, a), 2.8, true)
	var active_time := maxf(game.player.sniff, game.player.scan)
	if active_time > 0.0 or (not s.on and s.ready < 1.0):
		var seconds := str(ceili(active_time if s.on else game.player.rest_special))
		var badge := at + Vector2(17, 14)
		_dim(badge, 10.0, a * 1.8)
		_words(badge + Vector2(-_width(seconds, 12) * 0.5, 4.0), seconds, 12, Color(GREEN if s.on else GOLD, a))
	elif not s.on and s.need != "":
		_words(at + Vector2(-_width(s.need, 12) * 0.5, -34.0), s.need, 12, Color(INK, 0.85))
	var word := "Q  " + Say.t(s.name)
	var w := font.get_string_size(Say.t(word), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_words(Vector2(minf(at.x - w * 0.5, size.x - w - 14.0), at.y + 44.0), word, 13, Color(INK, a * 0.95))

## No beacon over edible objects. Show progress only during the interaction.
func _interaction() -> float:
	if waiting or not game.alive: return -1.0
	var p := game.player
	if p._sip and p._feed > 0.0: return 1.0 - p._feed / maxf(p._fed, 0.01)
	return p.meal_part if p.meal_part > 0.0 else -1.0

func _draw_interaction() -> void:
	var part := _interaction()
	if part < 0.0: return
	var at := Vector2(size.x * 0.5, size.y * 0.62)
	_dim(at, 24.0, 1.0)
	draw_arc(at, 21.0, 0.0, TAU, 48, Color(INK, 0.3), 3.0, true)
	if part > 0.0:
		draw_arc(at, 21.0, -PI * 0.5, -PI * 0.5 + TAU * part, 48, BLUE if game.player._sip else GREEN, 3.5, true)
	_plain(at + Vector2(-_width("E", 22) * 0.5, 8.0), "E", 22, INK)

## Compact versions of the full instructions on J. Targets always come from Roles.
const TASKS := {
	"fallen": "Fruit meals",
	"waterdash": "Escapes into water",
	"dug": "Meals dug up",
	"tiny": "Small animals eaten",
	"pounced": "Pounce kills",
	"kinds": "Species eaten",
	"felt": "Meals found by touch",
	"shocked": "Stunned fish eaten",
	"coiled": "Kills by constriction",
	"gulped": "Fish gulped down",
	"echoed": "Meals found by sound",
	"sniffed": "Fruit found by scent",
	"rushfish": "Fish caught in a rush",
	"swim": "Distance swum (m)",
	"bound": "Ambush leap kills",
	"surge": "Shore ambush kills",
	"insects": "Invertebrate species eaten",
	"tadpole": "Take tadpole to a pool",
	"poison": "Survive a bite with poison",
	"night": "Survive a whole night",
	"far": "Forest floor travelled (m)",
	"larger": "Eat larger prey",
	"hunters": "Escape a hunter",
	"foods": "Food species eaten",
	"frenzy": "Meals in a frenzy",
	"plants": "Plant species eaten",
	"chases": "Escape in a row unbitten",
	"frozen": "Freeze near a hunter",
	"unseen": "Unseen kills",
	"places": "Hunt at night, by day, by water",
	"keep": "Return to a guarded kill",
	"prey": "Species hunted",
	"shore": "Catch land prey at shore",
	"territory": "Keep the same waters (h)",
	"species": "Species hunted",
	"days": "Days lived",
}

static func task_title(role: String, id: String) -> String:
	if id == "hunters" and role == "caiman": return "Survive a great hunter"
	return TASKS[id]

static func food_line(p: Progress) -> String:
	# Round up so a final mouthful never says 0.00 while still growing.
	return "Food left: %.2f daily rations" % (ceilf(p.food_left() * 100.0) / 100.0)

func _width(label: String, fs: int) -> float:
	return font.get_string_size(Say.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func status_box() -> Rect2:
	var p := game.progress
	var young := p.growth < 1.0
	var title: String = Roles.ALL[p.role].name
	if young: title = "Young " + title.to_lower()
	var wide := maxf(236, _width("Stage %d" % p.rank(), 13) + _width(title, 15) + 76)
	if young: wide = maxf(wide, _width(food_line(p), 14))
	for q: Dictionary in p.goals():
		wide = maxf(wide, _width(task_title(p.role, q.id), 14) + 82)
	var tall := 38.0 if p.goals().is_empty() else 59.0 + 19.0 * p.goals().size()
	return Rect2(20, 22, wide + 24, tall + (28.0 if young else 0.0))

func _right(x: float, y: float, label: String, fs: int, c: Color) -> void:
	_plain(Vector2(x - _width(label, fs), y), label, fs, c)

func _draw_status() -> void:
	var p := game.progress
	var young := p.growth < 1.0
	var title: String = Roles.ALL[p.role].name
	if young: title = "Young " + title.to_lower()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.026, 0.062, 0.052, 0.77)
	box.set_corner_radius_all(7)
	_box = status_box()
	draw_style_box(box, _box)
	var right := _box.end.x - 12.0
	var width := right - 32.0
	var stage := "Stage %d" % p.rank()
	_plain(Vector2(32, 44), stage, 13, GOLD)
	_plain(Vector2(44 + _width(stage, 13), 44), title, 15, INK)
	if p.goals().is_empty(): return
	var y := 68.0
	var ready := true
	var completed := 0
	for q: Dictionary in p.goals():
		if q.done: completed += 1
		else: ready = false
	if young:
		_right(right, 44, "%d%%" % int(p.growth * 100.0), 15, GREEN)
		draw_rect(Rect2(32, 52, width, 3), Color(INK, 0.18))
		draw_rect(Rect2(32, 52, width * p.growth, 3), GREEN)
		_plain(Vector2(32, 73), food_line(p), 14, GREEN)
		y += 28.0
	else:
		_right(right, 44, "%d/%d" % [completed, p.quests.size()], 15, GREEN)
	draw_line(Vector2(32, y - 17), Vector2(right, y - 17), Color(INK, 0.19))
	var heading := "After growth" if young else ("Rise quest" if p.rank() < Roles.MAX_RANK else "Quests")
	var target := "Rank %d" % (p.rank() + 1) if p.rank() < Roles.MAX_RANK else "Legend"
	if ready and not p.practice:
		heading = "Press J to rise" if p.rank() < Roles.MAX_RANK else "New life as a legend"
	_plain(Vector2(32, y), heading, 13, GOLD)
	_right(right, y, Say.t(target) + "   J", 13, Color(INK, 0.85))
	for q: Dictionary in p.goals():
		y += 19
		var c := GREEN if q.done else Color(INK, 0.81 if young else 1.0)
		Icons.draw(self, "done" if q.done else "open", Vector2(38, y - 5), 5.0, c)
		_plain(Vector2(51, y), task_title(p.role, q.id), 14, c)
		_right(right, y, "%d/%d" % [int(q.count), p.quest(q.id).goal], 13, c)

const SENSE := {"move": Color("e8f0c0"), "blood": Color("e0503c"), "sound": Color("cfe3f2"), "ripple": Color("6db7e0"), "scent": Color("e3a94f"), "fear": Color("f0805f"), "goal": Color("a9d17e")}
## What your special sense tells you: a soft mark where it comes from, or a glow at that side.
func _draw_senses() -> void:
	var cam := game.player.camera
	if not cam.is_inside_tree(): return
	# While the warning is up, don't duplicate a hunter with a sensory mark.
	var all: Array = game.player.sensed.duplicate() if _alert().is_empty() else []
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

func _plain(p: Vector2, t: String, fs: int, c: Color) -> void: draw_string(font, p, Say.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
