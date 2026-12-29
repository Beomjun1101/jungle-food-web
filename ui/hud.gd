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
var _over := {}                   ## the dead body you stand over
var _ring := 0.0
var _near := 0.0                  ## 1 while a click would hit something
var _aim_wait := 0.0
var _hits := false
var _nearby := preload("res://ui/nearby.gd").new()

func setup(g: Game, f: Font) -> void:
	game = g
	font = f
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(map)
	map.fruit = _nearby.fruit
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
	_dangers.clear()
	_nearby.clear()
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
			add.call("danger", "danger", "Something is after you", RED, true)
			break
	if p.poison > 0.004: add.call("poison", "poison", "Poisoned", Color("b58be0"), a.health - p.poison < 0.15)
	if p.bleeding > 0.004: add.call("bleeding", "bleeding", "Bleeding", RED, a.health - p.bleeding < 0.15)
	if a.energy < 0.25: add.call("hunger", "food", "Starving" if a.energy < 0.1 else "Hungry", GOLD, a.energy < 0.1)
	if p.water < 0.25: add.call("thirst", "water", ("Your skin is drying out" if p.role == "frog" else "Dying of thirst") if p.water < 0.1 else ("Dry skin" if p.role == "frog" else "Thirsty"), BLUE, p.water < 0.1)
	if p.stamina.value < 0.15: add.call("tired", "strength", "Exhausted", GREEN, false)
	if p.frenzy > 0.0: add.call("frenzy", "frenzy", "Frenzy", RED, false, p.frenzy / p.frenzy_full)
	if p.slick > 0.0: add.call("slick", "poison", "Your skin is deadly", GREEN, false, p.slick / 10.0)
	if p.frozen: add.call("hidden", "hidden", "Frozen: almost invisible", INK, false)
	elif p.role == "tapeti" and p.crouched > 0.9 and p._still > 0.1: add.call("still", "hidden", "Keep still", INK, false, clampf(p._still / lerpf(2.5, 1.0, p.growth()), 0.0, 1.0))
	elif p.crouched > 0.5 and p.cover() > 0.6: add.call("hidden", "hidden", "Hidden", INK, false)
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

## The prey you look at, if you hunt for it, and whether it knows about you.
func _watched() -> Wildlife.Actor:
	var p := game.player
	if p.r.hit.is_empty(): return null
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
	_follow_dangers(dt)
	var s := skill(game)
	_lit = move_toward(_lit, 1.0 if s.ready < 1.0 or shake > 0.0 or s.on else 0.6, dt * 2.5)
	var c := game.player.near_body() if game.alive else {}
	if not c.is_empty(): _over = c
	var thirsty: bool = game.alive and c.is_empty() and game.player.water < 0.95 and game.player.can_drink()
	_cup = move_toward(_cup, 1.0 if thirsty else 0.0, dt * 5.0)
	_ring = move_toward(_ring, 0.0 if c.is_empty() else 1.0, dt * 5.0)
	_aim_wait -= dt
	# A frog can cross its entire reach between two ordinary aim checks.
	var frog := game.player.role == "frog"
	if frog or _aim_wait <= 0.0:
		_aim_wait = 0.1
		_hits = not waiting and game.player.in_reach()
	var aim := 1.0 if _hits else 0.0
	_near = aim if frog else move_toward(_near, aim, dt * 8.0)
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
	_draw_dangers()
	_draw_middle()
	_draw_cup()
	_draw_lesson()
	_draw_needs(v)
	_draw_skill()
	_draw_meal()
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

const AMBER := Color("f59a3c")
var _dangers := {}                ## id -> {d: the danger, a: how clearly it shows}

func _follow_dangers(dt: float) -> void:
	if game.alive and not waiting: _nearby.step(game, dt)
	else: _nearby.clear()
	for id: int in _dangers: _dangers[id].on = false
	if game.alive and not waiting:
		for d: Dictionary in game.dangers.around.slice(0, 4):
			if not _dangers.has(d.id): _dangers[d.id] = {"d": d, "a": 0.0, "on": true}
			_dangers[d.id].d = d
			_dangers[d.id].on = true
	for id: int in _dangers.keys():
		var e: Dictionary = _dangers[id]
		e.a = move_toward(e.a, 1.0 if e.on else 0.0, dt * (5.0 if e.on else 1.6))
		if e.a <= 0.0: _dangers.erase(id)

## Which way a place lies from where you look: up is ahead, down is behind you.
func _way(at: Vector3) -> Vector2:
	var d := Vector2(at.x - game.player.pos.x, at.z - game.player.pos.z)
	return Vector2.UP if d.length_squared() < 0.00000001 else d.rotated(game.player.yaw).normalized()

## Intersect the bearing with the screen border. Slide along the border at a corner
## occupied by the quests, map, discovery card, needs, or skill. Leave the arrow true.
func _edge(way: Vector2) -> Vector2:
	var half := size * 0.5
	var rim := half - Vector2.ONE * 26.0
	var x := rim.x / maxf(absf(way.x), 0.00001)
	var y := rim.y / maxf(absf(way.y), 0.00001)
	var point := half + way * minf(x, y)
	var quests := _box.end.max(Vector2(276, 168)) + Vector2.ONE * 21.0
	var chart := 2.0 * Minimap.R + 48.0 if map.visible else 26.0
	if y < x:
		var left := quests.x if way.y < 0 else 304.0
		var right := chart if way.y < 0 else 156.0
		if way.y < 0 and not map.visible and _card_left > 0.0: right = 380.0
		point.x = clampf(point.x, minf(left, half.x), maxf(size.x - right, half.x))
	else:
		var top := quests.y if way.x < 0 else chart
		if way.x > 0 and _card_left > 0.0: top = maxf(top, _lesson_box.end.y + 30.0) + 148.0
		var low := size.y - (302.0 if way.x < 0 else 138.0)
		if top > low: # Short window with no space between the two corner panels.
			if way.x > 0: return Vector2(size.x - 156.0, size.y - 26.0)
			return Vector2(quests.x, 26.0) if way.y < 0 else Vector2(304.0, size.y - 26.0)
		point.y = clampf(point.y, top, low)
	return point

## The highest warning gets its place first. A trail of ants or a herd should read
## as one direction, including where distinct bearings meet at the same corner.
func _place_sign(signs: Array, at: Vector3, danger: Dictionary, scent := false) -> bool:
	var way := _way(at)
	var point := _edge(way)
	for other: Dictionary in signs:
		if way.dot(other.way) > 0.94 or point.distance_squared_to(other.point) < 44.0 * 44.0: return false
	signs.append({"way": way, "point": point, "danger": danger, "scent": scent})
	return true

func _edge_signs() -> Array:
	var signs := []
	var warnings := _dangers.values()
	warnings.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x.on != y.on: return x.on
		return x.d.level > y.d.level or x.d.level == y.d.level and x.d.far < y.d.far)
	for e: Dictionary in warnings:
		_place_sign(signs, e.d.at, e)
		if signs.size() == 4: break
	var meals := 0
	for at: Vector3 in _nearby.fruit:
		if _place_sign(signs, at, {}, true): meals += 1
		if meals == 3: return signs
	for at: Vector3 in _nearby.food:
		if _place_sign(signs, at, {}): meals += 1
		if meals == 3: break
	return signs

func _draw_sign(point: Vector2, way: Vector2, icon: String, color: Color) -> void:
	var base := point + way * 14.0
	var side := way.orthogonal() * 5.0
	draw_circle(point, 13.5, Color(0.025, 0.05, 0.04, 0.87 * color.a), true, -1.0, true)
	draw_arc(point, 13.5, 0, TAU, 28, color, 1.7, true)
	draw_colored_polygon([base + way * 8.0, base + side, base - side], color)
	Icons.draw(self, icon, point, 9.5, color)

## A single caption explains the food icon, in the same language as the warning.
func _food_caption(point: Vector2, signs: Array, label: String) -> void:
	var width := _width(label, 13)
	var start := point + Vector2(21.0 if point.x < size.x * 0.5 else -width - 21.0, 5.0)
	var box := Rect2(start - Vector2(4, 16), Vector2(width + 8, 21))
	for other: Dictionary in signs:
		if other.point != point and box.grow(22.0).has_point(other.point): return
	draw_rect(box, Color(0.025, 0.05, 0.04, 0.72))
	_words(start, label, 13, GREEN)

func _draw_dangers() -> void:
	if waiting or not game.alive or (_dangers.is_empty() and _nearby.food.is_empty() and _nearby.fruit.is_empty()): return
	var mid := size * 0.5
	var worst: Dictionary = {}
	var signs := _edge_signs()
	var labelled := false
	for sign_: Dictionary in signs:
		var way: Vector2 = sign_.way
		var e: Dictionary = sign_.danger
		if e.is_empty():
			var icon := "growth" if game.player.role in ["agouti", "tapeti", "paca", "rat"] else "food"
			_draw_sign(sign_.point, way, "sniff" if sign_.scent else icon, Color("dcf59a") if sign_.scent else Color("a9e68e"))
			if not labelled: _food_caption(sign_.point, signs, "Fruit" if sign_.scent else "Food")
			labelled = true
			continue
		if worst.is_empty(): worst = e
		var d: Dictionary = e.d
		var c: Color = [GOLD, AMBER, RED][d.level - 1]
		var beat := 0.5 + 0.5 * sin(_pulse * [2.5, 5.0, 12.0][d.level - 1])
		var a: float = e.a * lerpf(0.75, 1.0, beat)
		_draw_sign(sign_.point, way, "danger", Color(c, a))
		if d.level == 3 and e.on:                                         # the edge of the view on that side glows
			var glow := Color(0.75, 0.05, 0.02, e.a * (0.18 + 0.20 * beat))
			var none := Color(glow, 0.0)
			var m := size * Vector2(0.16, 0.20)
			if way.x < -0.38: draw_polygon([Vector2.ZERO, Vector2(m.x, 0), Vector2(m.x, size.y), Vector2(0, size.y)], [glow, none, none, glow])
			if way.x > 0.38: draw_polygon([Vector2(size.x, 0), Vector2(size.x - m.x, 0), size - Vector2(m.x, 0), size], [glow, none, none, glow])
			if way.y > 0.38: draw_polygon([Vector2(0, size.y), Vector2(0, size.y - m.y), Vector2(size.x, size.y - m.y), size], [glow, none, none, glow])
			if way.y < -0.38: draw_polygon([Vector2.ZERO, Vector2(0, m.y), Vector2(size.x, m.y), Vector2(size.x, 0)], [glow, none, none, glow])
	if worst.is_empty(): return
	var d: Dictionary = worst.d
	var c: Color = [GOLD, AMBER, RED][d.level - 1]
	var text: String = Say.t(d.words)
	var fs: int = [17, 18, 21][d.level - 1]
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := maxf(size.y * 0.29 - 46.0, _lesson_box.end.y + 22.0)
	draw_rect(Rect2(mid.x - w * 0.5 - 40.0, y - 19.0, w + 56.0, 30.0), Color(0.03, 0.02, 0.015, 0.62 * worst.a))
	Icons.draw(self, "danger", Vector2(mid.x - w * 0.5 - 20.0, y - 4.0), 9.0, Color(c, worst.a))
	_plain(Vector2(mid.x - w * 0.5, y + 3.0), text, fs, Color(c.lerp(INK, 0.35), worst.a))

## The aiming cross, always there: pale with a dark rim, so it shows on leaves, water and night.
## It turns gold and closes a little when a click would hit.
func _draw_cross(mid: Vector2) -> void:
	var c := INK.lerp(GOLD, _near)
	var gap := 7.0 - 2.0 * _near
	for pass_ in 2:
		var ink := Color(0, 0, 0, 0.55) if pass_ == 0 else Color(c, 0.9)
		var more := 1.5 if pass_ == 0 else 0.0
		draw_circle(mid, 1.6 + more, ink, true, -1.0, true)
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(mid + way * (gap - more), mid + way * (gap + 7.0 + more), ink, 2.0 + more * 2.0, true)

## Middle of the view: the aiming cross, what your strike did, and whether your prey knows.
func _draw_middle() -> void:
	var mid := size * 0.5
	_draw_cross(mid)
	if _mark_left > 0.0:
		var a := clampf(_mark_left * 4.0, 0.0, 1.0)
		if mark == "miss": draw_arc(mid, 18.0, PI * 0.15, PI * 0.85, 16, Color(INK, a * 0.5), 1.6, true)
		else:
			var c := Color(RED if mark == "kill" else INK, a * 0.9)
			var far := 11.0 + (1.0 - a) * 5.0
			for k in 4:
				var way := Vector2.RIGHT.rotated(PI * 0.25 + k * PI * 0.5)
				draw_line(mid + way * far, mid + way * (far + (11.0 if mark == "kill" else 7.0)), c, 2.4 if mark == "kill" else 1.8, true)
	if _prey != null and is_instance_valid(_prey.body):
		var knows: bool = _prey.brain.state not in [AnimalBrain.CALM, AnimalBrain.STALK] or _prey.brain.alarm > 0.35
		var c := Color(GOLD if knows else GREEN, 0.95)
		var text := "It has noticed you" if knows else ("It is asleep" if _prey.asleep else "It has not noticed you")
		var w := font.get_string_size(Say.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		Icons.draw(self, "seen" if knows else "hidden", Vector2(mid.x - w * 0.5 - 14.0, mid.y + 56.0), 8.0, c)
		_words(Vector2(mid.x - w * 0.5, mid.y + 61.0), text, 13, c)
	elif not _trail.is_empty():
		var text := game.trails.words(_trail)
		var w := font.get_string_size(Say.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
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
	for e: Dictionary in effects(game).filter(func(x: Dictionary) -> bool: return x.id != "danger").slice(0, 5):      # who attacks stands in the middle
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
	var at := Vector2((size.x - wide) * 0.5, 58.0)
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

## At the edge of the water: the same E, pressed once.
var _cup := 0.0
func _draw_cup() -> void:
	if _cup <= 0.01 or _ring > 0.01: return
	var at := Vector2(size.x * 0.5, size.y * 0.62)
	draw_circle(at, 27.0, Color(0.02, 0.035, 0.03, 0.62 * _cup), true, -1.0, true)
	draw_arc(at, 23.0, 0, TAU, 48, Color("6db7e0", 0.8 * _cup), 3.0, true)
	var e := font.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_plain(at + Vector2(-e * 0.5, 8.5), "E", 24, Color(INK, _cup))
	var w := font.get_string_size(Say.t("Press E to drink"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_words(at + Vector2(-w * 0.5, 49.0), "Press E to drink", 16, Color(INK, _cup))

## Over a dead body: a ring with E in its middle. While you hold E its rim fills, and then you have eaten.
func _draw_meal() -> void:
	if _ring <= 0.01 or _over.is_empty(): return
	var p := game.player
	var cam := p.camera
	var at := Vector2(size.x * 0.5, size.y * 0.62)
	if cam.is_inside_tree() and _over in game.wildlife.carcasses:
		var spot: Vector3 = _over.pos + Vector3(0, 0.05, 0)
		if not cam.is_position_behind(spot):
			at = cam.unproject_position(spot)
			at.x = clampf(at.x, size.x * 0.30, size.x * 0.70)
			at.y = clampf(at.y, size.y * 0.36, size.y * 0.66)
	var a := _ring
	var full: bool = p.animal().energy > 0.97
	var eating := p.meal_part > 0.0
	var r := 30.0
	draw_circle(at, r + 5.0, Color(0.02, 0.035, 0.03, 0.62 * a), true, -1.0, true)
	draw_arc(at, r, 0, TAU, 56, Color(INK, (0.18 if full else 0.34) * a), 4.0, true)
	if eating: draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(p.meal_part, 0.0, 1.0), 56, Color(GREEN, a), 5.5, true)
	var e := font.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	_plain(at + Vector2(-e * 0.5, 10.0), "E", 28, Color(INK, (0.4 if full else 1.0) * a))
	var text := "You are full" if full else ("Eating" if eating else "Hold E to eat")
	var w := font.get_string_size(Say.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_words(at + Vector2(-w * 0.5, r + 26.0), text, 16, Color(INK, a))
	var what := "%s, %d%% left" % [game.web.kinds[_over.kind].name, clampi(ceili(_over.kg / _over.full * 100.0), 1, 100)]
	w = font.get_string_size(Say.t(what), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_words(at + Vector2(-w * 0.5, r + 45.0), what, 13, Color(INK, 0.8 * a))

## Compact versions of the full instructions on J. Targets always come from Roles.
const TASKS := {
	"sniffed": "Fruit found by scent",
	"rushfish": "Fish caught in a rush",
	"swim": "Distance swum (m)",
	"bound": "Ambush leap kills",
	"surge": "Shore ambush kills",
	"insects": "Small prey types eaten",
	"tadpole": "Take tadpole to a pool",
	"poison": "Survive a bite with poison",
	"night": "Survive a whole night",
	"far": "Forest floor travelled (m)",
	"larger": "Eat larger prey",
	"hunters": "Escape a hunter",
	"foods": "Food types eaten",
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
	var heading := "After growth" if young else "Quests"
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
	# Mark the actual fallen fruit while following its scent. The border
	# already shows which way to turn when the fruit is behind the player.
	for fruit: Vector3 in _nearby.fruit:
		if cam.is_position_behind(fruit): continue
		var spot := cam.unproject_position(fruit)
		if not Rect2(Vector2.ZERO, size).grow(-45.0).has_point(spot) or spot.distance_to(size * 0.5) < 24.0: continue
		if _box.grow(16.0).has_point(spot) or _lesson_box.grow(16.0).has_point(spot): continue
		if map.visible and map.get_rect().grow(16.0).has_point(spot): continue
		var radius := 9.0 + 2.0 * sin(_pulse * 4.0)
		draw_arc(spot, radius, 0, TAU, 24, Color(0.02, 0.05, 0.03, 0.65), 4.0, true)
		draw_arc(spot, radius, 0, TAU, 24, Color("dcf59a"), 1.8, true)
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

func _plain(p: Vector2, t: String, fs: int, c: Color) -> void: draw_string(font, p, Say.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
