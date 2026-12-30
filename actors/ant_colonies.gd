extends RefCounted
## The visible entrances belong to real local species. Each has one curving road,
## with separate inward and outward traffic. Individual workers are Bugs, so a tongue
## can take one without erasing its neighbours or discovering another ant by mistake.

const Hill := preload("res://world/ant_hill.gd")
const Rules := preload("res://sim/expedition.gd")
const TRAIL := 0.032
const RECOVER := 420.0
const ACTIVE := 2.7
var _model: Mesh
var _profile: Hill.Profile
var _leaf: Mesh
var _tried := {}
# Only player-founded homes need a record. Natural colonies already have
# stable sites and owners given by the world seed.
var _settled := {}
var _last := Vector3.INF
var _check := 0.0

func clear(w: World) -> void:
	for n: Dictionary in w.ant_hills.values(): n.node.queue_free()
	w.ant_hills.clear()
	_tried.clear()
	_settled.clear()
	_last = Vector3.INF
	_check = 0.0

## Replay only valid founding attempts for this species. Natural sites still
## regenerate from terrain, local population and seed in refresh().
func restore_sites(w: World, kind: String, saved: Dictionary) -> void:
	clear(w)
	for cell: Variant in saved:
		if not cell is Vector2i or not saved[cell] is Dictionary: continue
		var record: Dictionary = saved[cell]
		if record.get("kind") is String and record.kind == kind and record.get("attempt") is int and record.attempt >= 0 and record.attempt < 8:
			_settled[cell] = {"kind": kind, "attempt": record.attempt}

func shift(w: World, move: Vector3) -> void:
	for n: Dictionary in w.ant_hills.values():
		n.p += move
		n.node.position += move
		for b: Dictionary in n.workers:
			b.home += move
			b.p += move
	_last += move

## Keep the location independent of the order you approach it and of the game RNG.
func _place(g: Game, cell: Vector2i, owner := "", attempt := 0, from := Vector3.ZERO, radius := INF) -> Dictionary:
	var w := g.world
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.land.seed_value, "colony", cell]) if owner == "" else hash([g.land.seed_value, cell, owner, attempt])
	var here := Vector2(cell) + Vector2(rng.randf_range(0.19, 0.81), rng.randf_range(0.19, 0.81))
	here *= Hill.CELL
	var at := Vector3(here.x - w.origin.x * World.SHIFT, 0, here.y - w.origin.y * World.SHIFT)
	at.y = w.soil(at)
	if at.distance_squared_to(from) > radius * radius: return {}
	var r := rng.randf_range(0.12, 0.2)
	if at.y < 0.07 or w.push_out(at, r) != at: return {}
	var normal := w.slope(at, r)
	if normal.y < 0.92: return {}
	var grade := Vector2(-normal.x, -normal.z) / normal.y
	for offset: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(-0.7, -0.7), Vector2(0.7, -0.7)]:
		var spot := at + Vector3(offset.x, 0.0, offset.y) * r
		var y := w.ground(spot)
		if y <= 0.01 or absf(y - (at.y + grade.dot(offset) * r)) > r * 0.035 or y > w.soil(spot) + 0.001: return {}
	var eco := g.forest.region_at(here)
	if eco.biomass("ants") < 0.05: return {}
	var kind := owner
	if kind == "":
		var best := INF
		for id: String in eco.mix.ants:
			if TinyShapes.place_of(id) != "soil" or TinyShapes.size_of(id) > 0.012: continue
			var score := -log(maxf(rng.randf(), 0.001)) / float(eco.mix.ants[id])
			if id.begins_with("atta_"): score *= 0.38
			if score < best: best = score; kind = id
	if kind.is_empty(): return {}
	# No trail through a trunk or over a steep log. Try the other side if blocked.
	var road := PackedVector3Array()
	var angle := rng.randf() * TAU
	for try_i in 3:
		var path := PackedVector3Array([Vector3.ZERO])
		var dir := angle + try_i * 2.1
		var prev := at
		for j in range(1, 23):
			dir += rng.randfn(0.0, 0.11)
			var pt := prev + Vector3(sin(dir), 0, cos(dir)) * TRAIL
			pt.y = w.ground(pt)
			if pt.y < 0.01 or absf(pt.y - prev.y) > 0.016 or pt.y > w.soil(pt) + 0.002: break
			if j % 3 == 0 and w.push_out(pt, 0.055) != pt: break
			path.append(pt - at)
			prev = pt
		if path.size() > road.size(): road = path
		if road.size() > 12: break
	if road.size() <= 8: return {}
	var node := MeshInstance3D.new()
	if _model == null:
		_profile = Hill.Profile.new()
		_model = Hill.make(73, w.library.grain, _profile)
	node.mesh = _model
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.bugs.add_child(node)
	var n := {"p": at, "cell": cell, "kind": kind, "r": r, "grade": grade, "road": road,
		"node": node, "profile": _profile, "workers": [], "lift": 1.0, "raided": false}
	if kind.begins_with("atta_"):
		# Keep the cut edge at the end of the column, following the slope.
		var leaf := MeshInstance3D.new()
		if _leaf == null: _leaf = Hill.forage_leaf(w.library.grain)
		leaf.mesh = _leaf
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(leaf)
		var up := w.slope(at + road[-1], 0.036)
		var forward := (road[-1] - road[-2]).slide(up).normalized()
		n.leaf = Transform3D(Basis.looking_at(forward, up), road[-1])
	_shape(n, false)
	return n

## A new life can belong to a species rarer than the regional
## sample. Try alternate sites in empty cells, keeping the same terrain,
## foraging path and local ant biomass checks as a naturally occurring home.
func found(g: Game, kind: String, from: Vector3, radius: float) -> Dictionary:
	var w := g.world
	var mid := Vector2i((w.global_xz(from) / Hill.CELL).floor())
	for ring in range(ceili(radius / Hill.CELL) + 1):
		for x in range(-ring, ring + 1): for z in range(-ring, ring + 1):
			if maxi(absi(x), absi(z)) != ring: continue
			var cell := mid + Vector2i(x, z)
			if w.ant_hills.has(cell) or _settled.has(cell): continue
			if g.bugs.gone.has(Vector3i(cell.x, cell.y, -1)): continue
			for attempt in 8:
				var n := _place(g, cell, kind, attempt, from, radius)
				if n.is_empty(): continue
				_settled[cell] = {"kind": kind, "attempt": attempt}
				_tried[cell] = true
				w.ant_hills[cell] = n
				_check = 0.0
				return n
	return {}

func _shape(n: Dictionary, dug: bool) -> void:
	n.raided = dug
	n.lift = 0.29 if dug else 1.0
	var plane := Basis(Vector3(1, n.grade.x, 0), Vector3.UP * float(n.lift), Vector3(0, n.grade.y, 1))
	var basis := plane.scaled_local(Vector3.ONE * float(n.r))
	n.node.transform = Transform3D(basis, n.p)
	if n.has("leaf"): n.node.get_child(0).transform = Transform3D(basis.inverse(), Vector3.ZERO) * n.leaf

## Negative worker indices share the existing insect save file without overlapping
## any of the ordinary food keys. -1 is the whole entrance after an armadillo raid.
static func _key(n: Dictionary, i: int) -> Vector3i: return Vector3i(n.cell.x, n.cell.y, i)

func dig(g: Game, n: Dictionary) -> void:
	g.bugs.gone[_key(n, -1)] = g.player._clock
	for b: Dictionary in n.workers: b.state = "gone"
	n.workers.clear()
	_shape(n, true)
	_check = 0.0

func _workers(g: Game, n: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(["traffic", n.cell])
	var many := clampi(roundi(n.road.size() * 1.35), 10, 30)
	# Dinoponera workers are several times longer than the smaller ants.
	# Preserve enough room for the feet of individuals passing each other.
	var large := TinyShapes.size_of(n.kind) > 0.012
	if large: many = maxi(6, roundi(n.road.size() * 0.55))
	for i in many:
		var key := _key(n, -2 - i)
		var big := dice.randf_range(0.76, 1.23)
		var phase := (i + dice.randf_range(-0.18, 0.18)) * 2.0 / many
		var colour := dice.randf_range(0.84, 1.27)
		if g.bugs.gone.has(key):
			if g.player._clock - g.bugs.gone[key] < RECOVER: continue
			g.bugs.gone.erase(key)
		var b := {"group": "ants", "kind": n.kind, "p": n.p, "home": n.p, "cell": n.cell, "i": key.z,
			"v": 0.035, "big": big, "tone": colour, "state": "", "yaw": 0.0, "phase": phase, "air": 0.0,
			"wait": 0.0, "road": n.road, "back": false, "turn": Basis(), "large": large}
		# These are existing members of the colony. A patrol keeps the same
		# persistent food key as any other individual on the trail.
		if i == 2 or (many >= 20 and i == many - 3):
			var toward: Vector3 = n.road[3]
			b.caste = Rules.defender(n.kind)
			b.big = 1.0
			b.rim = n.r
			b.heading = atan2(toward.z, toward.x)
			b.side = 1.0 if i == 2 else -1.0
			b.phase *= PI
		walk(g.world, b, 0.0)
		n.workers.append(b)

## Patrol a curved lane either side of the trail. The radius changes at
## each turn so the guard loops around without snapping through 180 degrees.
static func _patrol(w: World, b: Dictionary, dt: float) -> void:
	b.phase = fposmod(b.phase + dt * b.v / (0.51 * b.rim), TAU)
	var angle: float = b.heading + b.side * (1.65 + 1.02 * cos(b.phase))
	var r: float = b.rim * (0.62 + 0.13 * sin(b.phase))
	var ray := Vector3(cos(angle), 0, sin(angle))
	var p: Vector3 = b.home + ray * r
	p.y = w.ground(p)
	var radial: float = 0.13 * b.rim * cos(b.phase)
	var along: float = -1.02 * b.side * sin(b.phase) * r
	var dir := (ray * radial + Vector3(-ray.z, 0, ray.x) * along).normalized()
	# The patrol crosses the slope, unlike workers walking up and down it.
	var up := w.slope(p, TinyShapes.size_of(b.kind) * 0.45)
	b.p = p
	b.yaw = atan2(-dir.x, -dir.z)
	b.turn = Basis.looking_at(dir.slide(up).normalized(), up)

## Back along the other side, carrying a leaf only on the trip to a leafcutter nest.
static func walk(w: World, b: Dictionary, dt: float) -> void:
	if b.has("rim"):
		_patrol(w, b, dt)
		return
	var road: PackedVector3Array = b.road
	var last := road.size() - 1
	b.phase = fposmod(b.phase + dt * b.v / (last * TRAIL), 2.0)
	var incoming: bool = b.phase >= 1.0
	var t: float = (2.0 - b.phase if incoming else float(b.phase)) * last
	var j := mini(int(t), last - 1)
	var at := road[j].lerp(road[j + 1], t - j)
	var dir := (road[j + 1] - road[j]).normalized() * (-1.0 if incoming else 1.0)
	var lane := 0.024 if b.large else 0.009
	at += dir.cross(Vector3.UP) * (lane + 0.003 * sin(4.8 * t + b.i)) * minf(1.0, minf(t, last - t))
	var p: Vector3 = b.home + at
	p.y = w.ground(p)
	b.p = p
	b.yaw = atan2(-dir.x, -dir.z)
	b.back = incoming
	# Match the steepest part of the entrance. Farther out the road follows the soil.
	if b.large:
		var up := w.slope(p, 0.014)
		b.turn = Basis.looking_at(dir.slide(up).normalized(), up)
		return
	if t < 7.0:
		var h := w.ground(p + dir * 0.004)
		dir.y = (h - p.y) / 0.004
	b.turn = Basis.looking_at(dir, Vector3.UP)

## One check every few steps. Keep empty cells in the cache too.
func refresh(g: Game, from: Vector3, dt: float, reach := 4.6) -> bool:
	_check -= dt
	if _check > 0.0 and from.distance_squared_to(_last) < 0.16: return false
	_check = 0.6
	_last = from
	var w := g.world
	var center := w.global_xz(from)
	var mid := Vector2i((center / Hill.CELL).floor())
	var span := ceili(reach / Hill.CELL)
	var changed := false
	for cell: Vector2i in _tried.keys():
		if maxi(absi(cell.x - mid.x), absi(cell.y - mid.y)) <= span: continue
		_tried.erase(cell)
		if w.ant_hills.has(cell):
			w.ant_hills[cell].node.queue_free()
			w.ant_hills.erase(cell)
			changed = true
	for x in range(-span, span + 1): for z in range(-span, span + 1):
		var c := mid + Vector2i(x, z)
		if _tried.has(c): continue
		if ((Vector2(c) + Vector2.ONE * 0.5) * Hill.CELL).distance_to(center) > reach + 1.7: continue
		_tried[c] = true
		var home: Dictionary = _settled.get(c, {})
		var fresh := _place(g, c, home.kind, home.attempt) if not home.is_empty() else _place(g, c)
		if not fresh.is_empty(): w.ant_hills[c] = fresh
	for n: Dictionary in w.ant_hills.values():
		var key := _key(n, -1)
		if g.bugs.gone.has(key) and g.player._clock - g.bugs.gone[key] >= RECOVER: g.bugs.gone.erase(key)
		if n.raided != g.bugs.gone.has(key): _shape(n, not n.raided)
		var active: bool = not n.raided and n.p.y > 0.01 and from.distance_to(n.p) < ACTIVE and g.forest.region_at(w.global_xz(n.p)).biomass("ants") >= 0.05
		if not active:
			if not n.workers.is_empty(): n.workers.clear(); changed = true
			continue
		if n.workers.is_empty():
			_workers(g, n)
			changed = true
		else:
			# Even if the player remains here, replace lost workers after recovery.
			for b: Dictionary in n.workers:
				var id := _key(n, b.i)
				if b.state == "gone" and g.player._clock - g.bugs.gone[id] >= RECOVER:
					g.bugs.gone.erase(id)
					b.state = ""
					b.phase = 0.0
	return changed
