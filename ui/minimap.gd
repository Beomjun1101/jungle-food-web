class_name Minimap
extends Control
## A round map of the ground near you, turned the way you look. It shows water, high and low ground and big
## trunks, and only those animals that you see or sense: a hidden hunter stays hidden here too.

const N := 48                       ## squares on each side of the picture
const R := 74.0                     ## dots from its middle to its rim
const DEEP := Color(0.09, 0.22, 0.30)
const SHALLOW := Color(0.25, 0.47, 0.52)
const LOW := Color(0.20, 0.29, 0.13)
const HIGH := Color(0.50, 0.52, 0.29)
var game: Game
var on := true
var _cell := 1.0
var _role := ""
var _img := Image.create(N, N, false, Image.FORMAT_RGB8)
var _tex: ImageTexture
var _has: Array = []                ## which square of the world each dot of the picture holds
var _from := 0
var _mid := Vector2i(1 << 30, 0)
var fruit: Array[Vector3] = []     ## places the agouti or tayra can smell while its skill lasts
var _marks: Array = []              ## [place, colour, size]
var _trunks: Array = []
var _wait := 0.0
var _tide := 0.0                    ## how high the river stood when the picture was painted
var _origin := Vector2i.ZERO

func setup(g: Game) -> void:
	game = g
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(R, R) * 2.0
	size = custom_minimum_size
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -R * 2.0 - 24.0; offset_right = -24.0; offset_top = 22.0; offset_bottom = 22.0 + R * 2.0
	_img.fill(LOW)
	_tex = ImageTexture.create_from_image(_img)
	_has.resize(N * N)

## Metres from you to the rim: small animals live in a small world.
func reach() -> float: return _cell * (N * 0.5 - 1.0)

func step(dt: float) -> void:
	visible = on and game.alive
	if not visible: return
	var p := game.player
	if _role != p.role:
		_role = p.role
		_cell = {"frog": 0.5, "piranha": 1.4, "tapeti": 1.2, "agouti": 1.2, "rat": 0.9, "paca": 1.4, "armadillo": 1.2, "tegu": 1.4, "tayra": 1.4, "margay": 1.4, "otter": 1.6}.get(_role, 2.2)
		_has.fill(null)
		_wait = 0.0
		_mid = Vector2i(1 << 30, 0)
	_paint(110)
	if _origin != game.world.origin: _origin = game.world.origin; _wait = 0.0      # all places have moved
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.25
		_look_round()
	queue_redraw()

## Paints the squares that came into reach, a few in each picture.
func _paint(most: int) -> void:
	var w := game.world
	var g := w.global_xz(game.player.pos)
	var mid := Vector2i((g / _cell).floor())
	if absf(w.tide - _tide) > 0.05: _tide = w.tide; _has.fill(null); _from = 0
	if mid != _mid: _mid = mid; _from = 0
	if _from >= N * N: return
	var low := mid - Vector2i(N, N) / 2
	var changed := false
	while _from < N * N and most > 0:
		var i := _from
		_from += 1
		var c := Vector2i(low.x + posmod(i % N - low.x, N), low.y + posmod(i / N - low.y, N))
		if _has[i] == c: continue
		_has[i] = c
		most -= 1
		changed = true
		var x := (c.x + 0.5) * _cell; var z := (c.y + 0.5) * _cell
		var h := w.land.height(x, z) - w.tide
		_img.set_pixel(i % N, i / N, colour(h, h - w.land.height(x + _cell, z + _cell) + w.tide, _cell))
	if changed: _tex.update(_img)

static func colour(h: float, falls: float, cell: float) -> Color:
	if h < 0.0: return SHALLOW.lerp(DEEP, clampf(-h / 1.6, 0.0, 1.0))
	return LOW.lerp(HIGH, clampf(h / 5.0, 0.0, 1.0)) * clampf(1.0 + falls / cell * 0.9, 0.65, 1.35)

func _look_round() -> void:
	var p := game.player
	var w := game.world
	_marks = []
	_trunks = []
	var far := reach()
	for t: Dictionary in w.trees_near(p.pos, far):
		if t.r > (0.10 if _role == "frog" else 0.22): _trunks.append([t.at, maxf(1.6, t.r / _cell * R / (N * 0.5))])
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.pos.distance_to(p.pos) > far or not sees(n): continue
		var hunts := not game.web.link(n.a.species, p.role).is_empty()
		_marks.append([n.pos, Hud.RED if hunts else (Hud.GREEN if p._can_eat(n) else Color(Hud.INK, 0.65)), 3.4 if hunts else 2.8])
	for c: Dictionary in game.wildlife.carcasses:
		if c.pos.distance_to(p.pos) < far and Wildlife.meat(c) and p._likes_dead(c) and w.clear_view(p.camera.position, c.pos + Vector3(0, 0.1, 0)): _marks.append([c.pos, Hud.GOLD, 2.8])
	for s: Dictionary in p.sensed: if s.pos.distance_to(p.pos) < far: _marks.append([s.pos, Color(Hud.SENSE[s.kind], 0.7), 2.4])

## In front of your eyes, and nothing between.
func sees(n: Wildlife.Actor) -> bool:
	var p := game.player
	var to := n.pos - p.camera.position
	if absf(angle_difference(p.yaw, atan2(-to.x, -to.z))) > 1.0 and to.length() > 1.0 + p.body.length * 2.0: return false
	return game.world.clear_view(p.camera.position, n.pos + Vector3(0, n.body.length * 0.2, 0))

## Where a place in the forest lies on the map, from its middle. Up is where you look.
func at(place: Vector3) -> Vector2:
	var d := Vector2(place.x - game.player.pos.x, place.z - game.player.pos.z) / reach() * R
	return d.rotated(game.player.yaw)

func _draw() -> void:
	if game == null: return
	var mid := Vector2(R, R)
	draw_circle(mid, R + 3.0, Color(0.02, 0.035, 0.03, 0.75), true, -1.0, true)
	var g := game.world.global_xz(game.player.pos) / _cell / N
	g -= g.floor()
	var pts := PackedVector2Array(); var uvs := PackedVector2Array()
	for i in 56:
		var way := Vector2.RIGHT.rotated(TAU * i / 56.0)
		pts.append(mid + way * R)
		uvs.append(g + way.rotated(-game.player.yaw) * reach() / _cell / N)
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, _tex)
	for t: Array in _trunks:
		var q := at(t[0])
		if q.length() < R - 2.0: draw_circle(mid + q, t[1], Color(0.10, 0.15, 0.07, 0.85), true, -1.0, true)
	if not game.errand.is_empty():         # a goal outside the map waits at its rim
		var q := at(game.errand.pos)
		Icons.draw(self, "open", mid + q.limit_length(R - 7.0), 5.0, Hud.GOLD)
	for m: Array in _marks:
		var q := at(m[0])
		if q.length() > R - 3.0: continue
		draw_circle(mid + q, m[2] + 1.2, Color(0, 0, 0, 0.6), true, -1.0, true)
		draw_circle(mid + q, m[2], m[1], true, -1.0, true)
	for place: Vector3 in fruit:
		var q := at(place)
		if q.length() > R - 5.0: continue
		draw_circle(mid + q, 5.0, Color(0.02, 0.05, 0.03, 0.9), true, -1.0, true)
		draw_circle(mid + q, 3.6, Color("dcf59a"), true, -1.0, true)
	draw_colored_polygon([mid + Vector2(0, -8), mid + Vector2(5.5, 6), mid + Vector2(0, 3), mid + Vector2(-5.5, 6)], Hud.INK)
	draw_arc(mid, R, 0, TAU, 72, Color(Hud.INK, 0.35), 1.5, true)
	var north := Vector2(0, -R).rotated(game.player.yaw)
	draw_circle(mid + north, 8.0, Color(0.02, 0.035, 0.03, 0.9), true, -1.0, true)
	draw_string(get_theme_default_font(), mid + north + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Hud.INK)
