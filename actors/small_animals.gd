class_name SmallAnimals
extends Node3D
## Every species of the food web that has no skeleton, alive where it belongs: on the ground, on bark, in the air,
## on the river bed, on the water and in it. Their kinds and numbers are those the forest really has here.

const CELL := 1.6                 ## m; one place on the ground or in the water
const REACH := 3
const BACK := 420.0               ## seconds until an eaten one is followed by another
const GROUPS := ["ants", "armyants", "termites", "mites", "worms", "beetles", "crickets", "butterflies", "bees", "flies", "spiders", "aquatic", "prawns", "crabs", "snails", "plankton", "algae"]
## m per second; how many live together; a hunter's catch often fails: slip
const WAYS := {"ant": [0.022, 5], "termite": [0.010, 5], "beetle": [0.008, 1], "spider": [0.0, 1], "scorpion": [0.004, 1], "whip": [0.0, 1], "centipede": [0.05, 1], "worm": [0.002, 1], "snail": [0.0012, 2],
	"crab": [0.03, 1], "prawn": [0.03, 3], "katydid": [0.0, 1], "bee": [0.7, 2], "fly": [0.7, 2], "mosquito": [0.35, 4], "damselfly": [0.6, 1], "mayfly": [0.35, 4], "waterbug": [0.01, 1], "whirligig": [0.22, 6], "strider": [0.12, 4],
	"mite": [0.002, 4], "springtail": [0.002, 4], "butterfly": [0.0, 1], "waterflea": [0.006, 9], "copepod": [0.012, 9], "rotifer": [0.003, 6], "threads": [0.0, 2], "scum": [0.0, 1]}

var game: Game
var all: Array = []               ## {group, kind, p, up, yaw, v, home, key, place, size, noted}
var gone: Dictionary = {}         ## key -> the player's clock when it was eaten
var _places: Dictionary = {}      ## place -> its animals
var _draw: Dictionary = {}        ## kind -> MultiMeshInstance3D
var _here: Dictionary = {}        ## where -> [[weight, group, kind]]
var _wait := 0.0
var _seen := 0.0
var _t := 0.0
var _n := 0
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.seed = 31

func forget() -> void:
	all.clear(); _places.clear(); gone.clear(); _here.clear(); _wait = 0.0

func shift(move: Vector3) -> void:
	for b: Dictionary in all: b.p += move; b.home += move

## Does the frog's own small food already show this kind?
func _is_bug(group: String, kind: String) -> bool:
	return game.player.role == "frog" and Bugs.KINDS.has(group) and Bugs.fits(kind)

## Which kinds live in this part of the forest, by the place they need.
func _census() -> void:
	_here = {"soil": [], "trunk": [], "air": [], "bed": [], "top": [], "drift": []}
	var e := game.eco()
	var size := game.bugs.player_length()
	for group: String in GROUPS:
		var full: float = e.biomass(group)
		if full < 0.04 or not e.mix.has(group): continue
		for kind: String in e.mix[group]:
			if not TinyShapes.has(kind) or _is_bug(group, kind): continue
			var where := TinyShapes.place_of(kind)
			# the butterflies in the air are flown by SmallLife
			if where == "lens" or group == "butterflies" and where == "air": continue
			# a mite is seen only by eyes that are nearly as small
			if group == "mites" and size > 0.1: continue
			_here[where].append([float(e.mix[group][kind]) * clampf(full, 0.2, 1.2), group, kind])

func _pick(where: String, dice: RandomNumberGenerator) -> Array:
	var total := 0.0
	for x: Array in _here[where]: total += x[0]
	var r := dice.randf() * total
	for x: Array in _here[where]:
		r -= x[0]
		if r <= 0.0: return x
	return []

func _new(x: Array, at: Vector3, key: Array, dice: RandomNumberGenerator, up := Basis()) -> Dictionary:
	var k: Array = TinyShapes.KINDS[x[2]]
	var yaw := dice.randf() * TAU
	var v := float(WAYS[k[0]][0]) * dice.randf_range(0.7, 1.3)
	if k[0] in ["spider","whip","katydid"] and not k[4].has("web"):
		v = clampf(k[1] * 0.66,0.012,0.09)
	return {"group": x[1], "kind": x[2], "p": at, "home": at, "up": up, "yaw": yaw, "v": v, "shape": k[0], "key": key, "place": k[2],
		"size": float(k[1]) * dice.randf_range(0.82, 1.12), "ph": dice.randf() * TAU, "noted": false, "run": 0.0}

func _free(key: Array) -> bool:
	if not gone.has(key): return true
	if game.player._clock - gone[key] < BACK: return false
	gone.erase(key)
	return true

## The ground or water of one place. The same place always gives the same answer.
func _live_at(c: Vector2i) -> Array:
	var out := []
	var w := game.world
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, "small"])
	for go in 3:
		var g := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * CELL
		var home := Vector3(g.x - w.origin.x * World.SHIFT, 0, g.y - w.origin.y * World.SHIFT)
		var h := w.ground(home)
		var where: String
		if h > 0.03: where = ["soil", "air", "soil"][go]
		elif h < -0.25: where = ["bed", "drift" if dice.randf() < 0.6 else "bed", "top"][go]
		else: continue
		if dice.randf() > {"soil": 0.67, "air": 0.38, "bed": 0.75, "drift": 0.7, "top": 0.35}[where]: continue
		var x := _pick(where, dice)
		if x.is_empty(): continue
		var shape: String = TinyShapes.KINDS[x[2]][0]
		var size: float = TinyShapes.size_of(x[2])
		var way := dice.randf() * TAU
		var row: bool = shape in ["ant", "termite"]
		var high := dice.randf_range(0.25, 1.4)
		var many: int = WAYS[shape][1]
		if x[1] == "armyants": many = 26       # a column on the march
		for i in many:
			var key := [c.x, c.y, go, i]
			var wide: float = maxf(size * 2.5, 0.10) if where != "drift" else 0.16
			var at := home + (Vector3(-sin(way), 0, -cos(way)) * (i - many * 0.5) * size * 2.6 + Vector3(dice.randfn(0, size), 0, dice.randfn(0, size)) if row else Vector3(dice.randfn(0, wide), 0, dice.randfn(0, wide)) * (1.0 if many > 1 else 0.0))
			if not _free(key): continue
			h = w.ground(at)
			match where:
				"soil":
					if h < 0.02: continue
					at.y = h
				"air": at.y = maxf(h, 0.0) + high + dice.randfn(0, 0.08)
				"bed":
					if h > -0.12: continue
					at.y = h
				"top":
					if h > -0.1: continue
					at.y = 0.002
				"drift": at.y = clampf(lerpf(h, 0.0, 0.3 + 0.5 * fposmod(high, 1.0)) + dice.randfn(0, 0.12), h + 0.04, -0.04)
			var b := _new(x, at, key, dice)
			if row: b.yaw = way
			out.append(b)
	return out

## What sits on one trunk.
func _live_on(t: Dictionary, id: Array) -> Array:
	var out := []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	for go in 1 + int(t.r > 0.15) + int(t.r > 0.4):
		if dice.randf() > 0.7: continue
		var x := _pick("trunk", dice)
		if x.is_empty(): continue
		var k: Array = TinyShapes.KINDS[x[2]]
		var size: float = k[1]
		if size > t.r * 2.0: continue
		var turn := dice.randf() * TAU
		var high := 0.08 + 1.5 * pow(dice.randf(), 1.5)
		var many: int = 14 if k[0] in ["ant", "termite"] and size < 0.015 else 1
		var web: float = float(k[4].get("web", 0.0)) * size * 0.5
		for i in many:
			var key := id + [go, i]
			if not _free(key): continue
			var bark: Transform3D = game.world.bark_at(t.tree, turn + dice.randfn(0, 0.02) * float(many > 1), high + i * size * 3.0)
			var at: Vector3 = bark.origin + t.off
			if at.y < 0.02: continue
			var up := Basis(bark.basis.x, bark.basis.z, -bark.basis.y)        # its back away from the bark, its head up the trunk
			if web > 0.0:       # a web stands out from the trunk
				up = Basis(bark.basis.z, bark.basis.x, bark.basis.y)
				at += bark.basis.z * web * 0.85
				at.y = maxf(at.y, game.world.ground(at) + web)
			var b := _new(x, at, key, dice, up)
			b.yaw = (0.0 if i % 3 > 0 else PI) if many > 1 else (0.0 if web > 0.0 else dice.randfn(0, 0.8))
			b["way"] = up * Vector3.FORWARD
			b["span"] = size * 3.0 * many
			out.append(b)
	return out

func step(dt: float) -> void:
	dt = minf(dt, 0.1)
	_t += dt
	_n += 1
	var p := game.player
	visible = game.alive
	if not game.alive:
		if not all.is_empty(): all.clear(); _places.clear()
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.4
		_gather()
	var size := game.bugs.player_length()
	var fast := p.vel.length() > game.bugs.player_walk() * 0.6
	for i in all.size():
		var b: Dictionary = all[i]
		if b.v > 0.0 and dt > 0.0: _live(b, dt, p, (i + _n) % 6 == 0, fast, size)
	_show()
	if dt > 0.0: _notice(dt)

func _gather() -> void:
	var p := game.player
	var w := game.world
	if _here.is_empty() or _rng.randf() < 0.05: _census()
	var mid := Vector2i((Vector2(w.gx(p.pos.x), w.gz(p.pos.z)) / CELL).floor())
	var now := {}
	for x in range(-REACH, REACH + 1): for z in range(-REACH, REACH + 1): now[mid + Vector2i(x, z)] = null
	for t: Dictionary in w.trees_near(p.pos, 4.5):
		if t.tree.tree.rings.is_empty(): continue          # palms: too smooth to hold on to
		now[Vector3i(roundi(w.gx(t.at.x) * 10.0), 7, roundi(w.gz(t.at.z) * 10.0))] = t
	var change := false
	for k: Variant in _places.keys(): if not now.has(k): _places.erase(k); change = true
	for k: Variant in now:
		if _places.has(k): continue
		_places[k] = _live_at(k) if now[k] == null else _live_on(now[k], [k.x, k.y, k.z])
		change = true
	if change:
		all.clear()
		for list: Array in _places.values(): all.append_array(list)

func _live(b: Dictionary, dt: float, p: Player, look: bool, fast: bool, size: float) -> void:
	var v: float = b.v
	var off: Vector3 = b.p - p.pos
	if b.shape in ["spider","whip","katydid"]:
		# Stop to feel for movement, then scuttle a short distance. A web
		# stays anchored to the same branch and never walks with a spider.
		var alarm := off.length_squared() < 0.21 and p.vel.length_squared() > 0.008
		var pulse := sin(b.ph + _t * 1.9) + 0.43 * cos(b.ph * 2.0 + _t * 3.1)
		if not alarm and pulse < 0.16: return
		v *= 2.9 if alarm else 1.0
	match b.place:
		"air":       # round and round its spot, never the same way twice
			var f: float = b.ph + _t * v * 2.0
			var wide := 0.28 if b.shape in ["mosquito", "mayfly"] else 0.55
			var at: Vector3 = b.home + Vector3(sin(f) + 0.5 * sin(f * 2.3 + 1.0), 0.35 * sin(f * 1.7) + 0.05 * sin(_t * 9.0 + b.ph), cos(f * 1.13) + 0.5 * sin(f * 1.9)) * wide
			if off.length() < size: at += off.normalized() * size * 0.6
			var to: Vector3 = at - b.p
			if to.length() > 0.001: b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 8.0))
			b.p = (b.p as Vector3).lerp(at, minf(1.0, dt * 5.0))
			return
		"trunk":     # up and down its road on the bark
			if not b.has("way"): return
			var s: float = b.span * 0.5
			var phase: float = b.get("phase", b.ph) + dt * v
			b.phase = phase
			var at := pingpong(phase, s) - s * 0.5
			b.p = b.home + (b.way as Vector3) * at
			var heading := 0.0 if fposmod(phase, s * 2.0) < s else PI
			b.yaw = lerp_angle(b.yaw,heading,minf(1.0,dt * 12.0))
			return
		"drift":
			b.p = b.home + Vector3(sin(_t * 0.4 + b.ph), 0.5 * sin(_t * 1.1 + b.ph) + 0.12 * absf(sin(_t * 2.6 + b.ph)), cos(_t * 0.33 + b.ph * 2.0)) * 0.05
			b.yaw += dt * 0.4
			return
		"top":
			b.p.y = 0.002
			if b.shape == "whirligig": b.yaw += dt * (5.0 + 3.0 * sin(_t * 0.7 + b.ph))
			else: v *= 2.6 * pow(maxf(0.0, sin(_t * 2.2 + b.ph)), 6.0)       # one stroke, then a slide
	if b.shape in ["crab", "prawn", "centipede"] and off.length() < 0.35 + size and fast: b.run = 0.8
	if b.run > 0.0:
		b.run -= dt
		v = maxf(v, 0.32)
		b.yaw = lerp_angle(b.yaw, atan2(-off.x, -off.z), minf(1.0, dt * 9.0))
	elif b.shape != "whirligig": b.yaw += _rng.randfn(0.0, 1.0) * sqrt(dt) * (0.35 if b.group == "armyants" else 1.0)
	b.p += Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * v * dt
	var far := Vector2(b.p.x - b.home.x, b.p.z - b.home.z)
	if far.length() > 0.4 and b.run <= 0.0: b.yaw = lerp_angle(b.yaw, atan2(far.x, far.y), minf(1.0, dt * 2.0))
	if look and b.place != "top":
		var h := game.world.ground(b.p)
		if absf(h - b.p.y) > 0.12 or (h < 0.01) != (b.place == "bed"): b.p = b.home
		else: b.p.y = h

func _show() -> void:
	var eye := game.player.camera.position
	var wet := eye.y < 0.0
	var lists := {}
	for b: Dictionary in all:
		var far := 1.2 + float(b.size) * (260.0 if b.group != "plankton" else 700.0)
		if eye.distance_squared_to(b.p) > far * far or b.group == "plankton" and not wet: continue
		if not lists.has(b.kind): lists[b.kind] = []
		lists[b.kind].append(b)
	for k: String in _draw: if not lists.has(k): _draw[k].visible = false
	for k: String in lists:
		if not _draw.has(k): _draw[k] = _make(k)
		var m: MultiMeshInstance3D = _draw[k]
		var mm := m.multimesh
		var list: Array = lists[k]
		if mm.instance_count < list.size(): mm.instance_count = list.size() + 8
		mm.visible_instance_count = list.size()
		m.visible = true
		for i in list.size():
			var b: Dictionary = list[i]
			mm.set_instance_transform(i, Transform3D(((b.up as Basis) * Basis(Vector3.UP, b.yaw)).scaled_local(Vector3.ONE * float(b.size)), b.p))

func _make(kind: String) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = TinyShapes.of(kind)
	m.material_override = TinyShapes.articulated(kind)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	m.set_meta("group", game.web.kinds[kind].group)
	add_child(m)
	return m

## You learn the name of what you look at from close by.
func _notice(dt: float) -> void:
	_seen -= dt
	if _seen > 0.0: return
	_seen = 0.5
	var eye := game.player.camera.position
	var fwd := game.player.fwd() if absf(game.player.pitch) < 0.3 else game.player.aim()
	var best := {}
	var least := INF
	for b: Dictionary in all + game.bugs.all:
		if b.get("noted", false) or b.get("state", "") != "": continue
		var to: Vector3 = b.p - eye
		var d := to.length()
		var size: float = b.size if b.has("size") else 0.006
		if d < clampf(size * 45.0 + 0.3, 0.4, 5.0) and d < least and (d < 0.02 or to.normalized().dot(fwd) > 0.8): least = d; best = b
	if best.is_empty() or not game.world.clear_view(eye, best.p + Vector3(0, 0.03, 0)): return
	best["noted"] = true
	if not game.journal.has(best.kind): _seen = 5.0        # one name at a time
	game.meet(best.kind)

## The nearest one that you can eat, or {}.
func within(from: Vector3, look: Vector3, reach: float, angle := 0.9) -> Dictionary:
	var best := {}
	var workers := game.player.role != "frog" and not game.web.link(game.player.role, "ants").is_empty()
	for b: Dictionary in (all + game.bugs.all if workers else all):
		if b.get("state", "") != "": continue
		var to: Vector3 = b.p - from
		var d := to.length()
		if d < reach and not game.web.link(game.player.role, b.group).is_empty() and (d < reach * 0.4 or look.angle_to(to) < angle): reach = d; best = b
	return best

func take(b: Dictionary) -> void:
	if b.has("road"):
		game.bugs.take(b)
		return
	gone[b.key] = game.player._clock
	all.erase(b)
	for list: Array in _places.values(): list.erase(b)
