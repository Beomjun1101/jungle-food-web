class_name Bugs
extends Node3D
## The small animals a frog lives on, one by one. Every place holds the kinds that the forest really
## has there, as many as there is food in that region. What you eat is gone, and grows back slowly.

const CELL := 0.7                 ## m; one place holds one group of animals
const REACH := 2                  ## places shown to each side of you
const BACK := 420.0               ## seconds until an eaten animal is followed by another
const MOST := 160                  ## of one group, drawn at once
## meal: part of a day's food. v: metres per second. many: how many live together. slip: how often it escapes a tongue
const KINDS := {
	"ants": {"meal": 0.030, "v": 0.022, "many": Vector2i(7, 12), "slip": 0.03},
	"mites": {"meal": 0.022, "v": 0.004, "many": Vector2i(8, 14), "slip": 0.0},
	"termites": {"meal": 0.034, "v": 0.012, "many": Vector2i(6, 11), "slip": 0.02},
	"beetles": {"meal": 0.075, "v": 0.010, "many": Vector2i(1, 3), "slip": 0.10},
	"flies": {"meal": 0.050, "v": 0.0, "many": Vector2i(3, 5), "slip": 0.28}}

var colonies := preload("res://actors/ant_colonies.gd").new()
var _dirty := false
var game: Game
var all: Array = []               ## {group, kind, p, yaw, v, home, cell, i, state, wait, air}
var gone: Dictionary = {}         ## Vector3i(place, number) -> the player's clock when it was eaten
var tasted: Dictionary = {}       ## places you already ate from
var _places: Dictionary = {}      ## Vector2i -> its animals
var _draw: Dictionary = {}
var _n := 0
var _t := 0.0
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.seed = 11

## A field animal borrows a scout to find a habitat. Nearby animals
## react to the current body, including changes of caste.
func player_length() -> float:
	if game.using_field_body and game.field_actor != null: return game.field_actor.body.extent
	return game.player.body.length

func player_walk() -> float:
	if game.using_field_body and game.field_actor != null: return game.field_actor._stride()
	return game.player.r.walk

## A frog can only swallow the small kinds.
static func fits(kind: String) -> bool: return TinyShapes.size_of(kind) <= 0.012 and TinyShapes.place_of(kind) != "lens"

func _mesh(kind: String, cargo := "") -> MultiMesh:
	var key := kind + cargo
	if not _draw.has(key):
		var m := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		if cargo == "": mm.mesh = TinyShapes.of(kind)
		elif cargo in ["guard", "soldier"]: mm.mesh = TinyShapes.caste(kind, cargo)
		else: mm.mesh = TinyShapes.worker(kind, cargo == "+")
		mm.instance_count = MOST
		mm.visible_instance_count = 0
		m.multimesh = mm
		m.set_meta("group", game.web.kinds[kind].group)
		if cargo != "":
			var shell := TinyShapes.articulated(kind)
			shell.set_shader_parameter("forest_trail", true)
			m.material_override = shell
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
		add_child(m)
		_draw[key] = mm
	return _draw[key]

func forget() -> void:
	all.clear(); _places.clear(); gone.clear(); tasted.clear()
	colonies.clear(game.world)
	for mm: MultiMesh in _draw.values(): mm.visible_instance_count = 0

## A coordinate alone is never an entrance. Reject unloaded or replaced
## dictionaries too, including a cached home after a raid or a flood.
func nest_open(n: Dictionary, kind := "") -> bool:
	if n.is_empty() or (kind != "" and n.kind != kind): return false
	var w := game.world
	if not is_same(w.ant_hills.get(n.cell), n) or n.raided or n.p.y < 0.02: return false
	return game.forest.region_at(w.global_xz(n.p)).biomass("ants") >= 0.05

## The nearest accessible entrance. Calling this at birth works before the first frame.
func nearest_nest(from: Vector3, radius := 4.0, kind := "") -> Dictionary:
	if colonies.refresh(game, from, 1.0, maxf(4.6, radius)): _dirty = true
	var best := {}
	for n: Dictionary in game.world.ant_hills.values():
		var d := from.distance_to(n.p)
		if d >= radius or not nest_open(n, kind): continue
		radius = d
		best = n
	return best

## Only at expedition birth. A worker can never acquire a foreign mound by
## walking up to it. Radius is the preferred distance, 15 m the outer limit.
func nest_for(kind: String, from: Vector3, radius := 8.0) -> Dictionary:
	if not TinyShapes.has(kind) or TinyShapes.place_of(kind) != "soil": return {}
	if game.web.kinds.get(kind, {}).get("group") != "ants": return {}
	var reach := clampf(radius, 0.0, 15.0)
	var n := nearest_nest(from, reach, kind)
	if n.is_empty(): n = colonies.found(game, kind, from, reach)
	if n.is_empty() and reach < 15.0: n = colonies.found(game, kind, from, 15.0)
	if not n.is_empty():
		# The chosen trail can start beyond the old camera's active radius.
		colonies.refresh(game, n.p, 1.0)
		_dirty = true
	return n

func dig(n: Dictionary) -> void:
	colonies.dig(game, n)
	_dirty = true

func shift(move: Vector3) -> void:
	colonies.shift(game.world, move)
	for b: Dictionary in all:
		if b.has("road"): continue      # shifted with its nest
		b.p += move; b.home += move
		if b.has("from"): b.from += move

## Which animals live in one place. The same place always gives the same answer.
func _live_at(c: Vector2i) -> Array:
	var out := []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, "bugs"])
	var w := game.world
	if dice.randf() > 0.81: return out
	var g := (Vector2(c) + Vector2(dice.randf_range(0.2, 0.8), dice.randf_range(0.2, 0.8))) * CELL
	var home := Vector3(g.x - w.origin.x * World.SHIFT, 0, g.y - w.origin.y * World.SHIFT)
	var high := w.ground(home)
	if high < 0.03: return out
	home.y = high
	var e := game.eco()
	var wood := high > w.soil(home) + 0.02 or w.ground(home + Vector3(0.3, 0, 0)) > w.soil(home + Vector3(0.3, 0, 0)) + 0.02 or w.ground(home - Vector3(0, 0, 0.3)) > w.soil(home - Vector3(0, 0, 0.3)) + 0.02
	var total := 0.0
	var weigh := []
	for group: String in KINDS:
		var l := game.web.link("frog", group)
		var full: float = e.biomass(group)
		if l.is_empty() or full < 0.05: continue
		var x: float = (0.25 + l.pref) * (0.3 + minf(full, 1.2)) * ((3.0 if wood else 0.5) if group == "termites" else (1.6 if wood else 0.9) if group == "beetles" else 1.0)
		total += x
		weigh.append([x, group, full])
	if weigh.is_empty(): return out
	var pick := dice.randf() * total
	var chosen: Array = weigh[-1]
	for x: Array in weigh:
		pick -= x[0]
		if pick <= 0.0: chosen = x; break
	var k: Dictionary = KINDS[chosen[1]]
	var kinds: Dictionary = {}
	var sum := 0.0
	for id: String in e.mix[chosen[1]]: if fits(id): kinds[id] = e.mix[chosen[1]][id]; sum += kinds[id]
	if kinds.is_empty(): return out
	var r := dice.randf() * sum
	var kind := ""
	for id: String in kinds:
		kind = id
		r -= kinds[id]
		if r <= 0.0: break
	var way := dice.randf() * TAU
	for i in maxi(1, roundi(dice.randi_range(k.many.x, k.many.y) * clampf(chosen[2] * 1.4, 0.4, 1.0))):
		var key := Vector3i(c.x, c.y, i)
		if gone.has(key):
			if game.player._clock - gone[key] < BACK: continue
			gone.erase(key)
			tasted.erase(c)
		# ants and termites follow one another, the others sit where they like
		var row: bool = chosen[1] in ["ants", "termites"]
		var at := home + (Vector3(-sin(way), 0, -cos(way)) * (i - 3) * dice.randf_range(0.015, 0.03) if row else Vector3(dice.randfn(0, 0.09), 0, dice.randfn(0, 0.09)))
		at.y = w.ground(at)
		if at.y < 0.01: continue
		out.append({"group": chosen[1], "kind": kind, "p": at, "home": at, "yaw": way + (PI if row and i % 3 == 0 else 0.0) if row else dice.randf() * TAU, "way": way if row else INF, "v": k.v * dice.randf_range(0.7, 1.3),
			"cell": c, "i": i, "state": "", "wait": dice.randf_range(1.0, 7.0), "air": 0.0, "big": dice.randf_range(0.85, 1.2), "tone": dice.randf_range(0.75, 1.25)})
	return out

## Is this spot kept free of leaves by the animals that live there?
func ant_trail(at: Vector3) -> bool:
	var w := game.world
	var n: Variant = w.ant_hills.get(Vector2i((w.global_xz(at) / World.AntHill.CELL).floor()))
	if n == null: return false
	var d := Vector2(at.x - n.p.x, at.z - n.p.z)
	if d.length_squared() > 0.72: return false
	if d.length() < n.r: return true
	for j in range(0, n.road.size(), 3):
		var q: Vector3 = n.road[j]
		if d.distance_squared_to(Vector2(q.x, q.z)) < 0.004: return true
	return false

func swept(at: Vector3) -> bool:
	if ant_trail(at): return true
	for list: Array in _places.values():
		if not list.is_empty() and Vector2(at.x - list[0].home.x, at.z - list[0].home.z).length() < 0.13: return true
	return false

func step(dt: float) -> void:
	var p := game.player
	visible = game.alive
	if not game.alive:
		if not all.is_empty() or not game.world.ant_hills.is_empty(): forget()
		return
	_t += dt
	_n += 1
	var w := game.world
	var mid := Vector2i((Vector2(w.gx(p.pos.x), w.gz(p.pos.z)) / CELL).floor())
	var change := colonies.refresh(game, p.pos, dt) or _dirty
	_dirty = false
	for c: Vector2i in _places.keys():
		if maxi(absi(c.x - mid.x), absi(c.y - mid.y)) > REACH + 1: _places.erase(c); change = true
	if p.role == "frog":
		for x in range(-REACH, REACH + 1): for z in range(-REACH, REACH + 1):
			var c := mid + Vector2i(x, z)
			if not _places.has(c): _places[c] = _live_at(c); change = true
	if change:
		all.clear()
		for list: Array in _places.values(): all.append_array(list)
		for n: Dictionary in w.ant_hills.values(): all.append_array(n.workers)
	var count := {}
	# A mite becomes a pixel before the far end of the patch. Keep the whole
	# hunting distance at every quality, and keep the workers on a trail together.
	var far: float = [1.25, 1.6, 2.1][w.quality]
	var speed := maxf(p.vel.length(), p.tongue.get("approach", 0.0))
	var fast := speed > player_walk() * 0.8
	var size := player_length()
	for g: String in _draw: count[g] = 0
	for i in all.size():
		var b: Dictionary = all[i]
		if b.state == "gone" or b.state == "mouth": continue
		if b.state != "stuck":
			if not b.has("road") and b.p.distance_squared_to(p.pos) > far * far:
				if (i + _n) % 4 == 0: _live(b, dt * 4.0, p, (i + _n) % 5 == 0, fast, size)
				continue
			_live(b, dt, p, (i + _n) % 5 == 0, fast, size)
		# Even in a dense column of ants the insect on the tongue stays visible.
		var caught: bool = b.state == "stuck"
		var cargo := ""
		if b.has("road"):
			cargo = b.get("caste", "+" if b.back and b.kind.begins_with("atta_") else "-")
		var key: String = b.kind + cargo
		if count.get(key, 0) >= MOST and not caught: continue
		var s: float = TinyShapes.caste_scale(b.kind, b.get("caste","")) * b.big
		var trip := Vector3(0, s * 0.02 * sin(_t * 30.0 + i), 0) if b.v > 0.0 and not caught else Vector3.ZERO
		var mm := _mesh(b.kind, cargo)
		var at := mini(count.get(key, 0), MOST - 1)
		var basis: Basis = b.turn if b.has("road") else Basis(Vector3.UP, b.yaw)
		mm.set_instance_transform(at, Transform3D(basis.scaled(Vector3.ONE * s), b.p + trip))
		mm.set_instance_color(at, Color(b.tone, b.tone, b.tone))
		count[key] = at + 1
	for g: String in _draw: _draw[g].visible_instance_count = count[g]

func _live(b: Dictionary, dt: float, p: Player, look: bool, fast: bool, size: float) -> void:
	if b.has("road"):
		if b.v > 0.0: colonies.walk(game.world, b, dt)
		return
	var d: float = b.p.distance_to(p.pos)
	b.wait -= dt
	if b.group == "flies":
		if b.air > 0.0:       # in the air, on the way to another spot
			b.air = maxf(0.0, b.air - dt * 1.4)
			b.p = (b.from as Vector3).lerp(b.home, 1.0 - b.air) + Vector3(sin(_t * 31.0) * 0.004, sin(b.air * PI) * 0.09, cos(_t * 27.0) * 0.004)
		elif b.wait < 0.0 or d < size * 1.1 and fast: fly_off(b)
		return
	var v: float = b.v
	if v <= 0.0: return
	if b.group == "beetles" and d < size * 2.0 and fast:
		v = 0.03
		b.yaw = atan2(p.pos.x - b.p.x, p.pos.z - b.p.z)       # away from you
	if b.way != INF: b.yaw += angle_difference(b.yaw, b.way + (PI if angle_difference(b.yaw, b.way) > 1.7 or angle_difference(b.yaw, b.way) < -1.7 else 0.0)) * minf(1.0, dt * 2.0)
	b.yaw += _rng.randfn(0.0, 1.4) * sqrt(minf(dt, 0.1))
	b.p += Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * v * dt
	if Vector2(b.p.x - b.home.x, b.p.z - b.home.z).length() > 0.16: b.yaw = atan2(b.p.x - b.home.x, b.p.z - b.home.z)
	if look:
		var h := game.world.ground(b.p)
		if absf(h - b.p.y) > 0.03 or h < 0.01: b.yaw += PI; b.p = b.home
		else: b.p.y = h

## A fly takes off and lands somewhere near.
func fly_off(b: Dictionary) -> void:
	b.from = b.p
	var at: Vector3 = b.p + Vector3(_rng.randf_range(0.08, 0.3), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
	at.y = game.world.ground(at)
	if at.y < 0.01: at = b.home
	b.home = at
	b.yaw = atan2(b.p.x - at.x, b.p.z - at.z)
	b.air = 1.0
	b.wait = _rng.randf_range(3.0, 8.0)

## The animal a tongue would reach from here: near the middle of the view, close enough, nothing between.
func target(eye: Vector3, look: Vector3, reach: float, diet := []) -> Dictionary:
	var best := {}
	var least := INF
	for b: Dictionary in all:
		if b.state != "" or (b.has("road") and not fits(b.kind)): continue
		if not diet.is_empty() and b.group not in diet: continue
		var to: Vector3 = b.p - eye
		var d := to.length()
		if d > reach or d < 0.002: continue
		var off := look.angle_to(to)
		if off > 0.8: continue
		var cost := off * 1.6 + d / reach * 0.5
		if cost < least and game.world.clear_way(eye, b.p + Vector3(0, 0.004, 0)):
			least = cost
			best = b
	return best

## The nearest one you see in front of you, near enough to walk to.
func seen(from: Vector3, look: Vector3, r: float) -> Dictionary:
	var best := {}
	for b: Dictionary in all:
		if b.has("road") and not fits(b.kind): continue
		var d: float = b.p.distance_to(from)
		if b.state == "" and d < r and look.angle_to(b.p - from) < 0.8: r = d; best = b
	return best

func take(b: Dictionary) -> void:
	b.state = "gone"
	gone[Vector3i(b.cell.x, b.cell.y, b.i)] = game.player._clock
