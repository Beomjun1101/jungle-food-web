class_name Bugs
extends Node3D
## The small animals a frog lives on, one by one. Every place holds the kinds that the forest really
## has there, as many as there is food in that region. What you eat is gone, and grows back slowly.

const CELL := 0.7                 ## m; one place holds one group of animals
const REACH := 2                  ## places shown to each side of you
const BACK := 420.0               ## seconds until an eaten animal is followed by another
const MOST := 70                  ## of one group, drawn at once
## meal: part of a day's food. long: metres. v: metres per second. many: how many live together. slip: how often it escapes a tongue
const KINDS := {
	"ants": {"meal": 0.030, "long": 0.0052, "v": 0.022, "many": Vector2i(4, 8), "slip": 0.03},
	"mites": {"meal": 0.022, "long": 0.0024, "v": 0.004, "many": Vector2i(5, 9), "slip": 0.0},
	"termites": {"meal": 0.034, "long": 0.0056, "v": 0.012, "many": Vector2i(4, 7), "slip": 0.02},
	"beetles": {"meal": 0.075, "long": 0.0060, "v": 0.010, "many": Vector2i(1, 2), "slip": 0.10},
	"flies": {"meal": 0.050, "long": 0.0046, "v": 0.0, "many": Vector2i(2, 3), "slip": 0.28}}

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
	for group: String in KINDS:
		var m := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _shape(group)
		mm.instance_count = MOST
		mm.visible_instance_count = 0
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
		add_child(m)
		_draw[group] = mm

func forget() -> void:
	all.clear(); _places.clear(); gone.clear(); tasted.clear()

func shift(move: Vector3) -> void:
	for b: Dictionary in all: b.p += move; b.home += move

## Which animals live in one place. The same place always gives the same answer.
func _live_at(c: Vector2i) -> Array:
	var out := []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, "bugs"])
	var w := game.world
	if dice.randf() > 0.62: return out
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
	var kinds: Dictionary = e.mix[chosen[1]]
	var r := dice.randf()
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
func swept(at: Vector3) -> bool:
	for list: Array in _places.values():
		if not list.is_empty() and Vector2(at.x - list[0].home.x, at.z - list[0].home.z).length() < 0.13: return true
	return false

func step(dt: float) -> void:
	var p := game.player
	var on: bool = game.alive and p.role == "frog"
	visible = on
	if not on:
		if not all.is_empty(): all.clear(); _places.clear()
		return
	_t += dt
	_n += 1
	var w := game.world
	var mid := Vector2i((Vector2(w.gx(p.pos.x), w.gz(p.pos.z)) / CELL).floor())
	var change := false
	for c: Vector2i in _places.keys():
		if maxi(absi(c.x - mid.x), absi(c.y - mid.y)) > REACH + 1: _places.erase(c); change = true
	for x in range(-REACH, REACH + 1): for z in range(-REACH, REACH + 1):
		var c := mid + Vector2i(x, z)
		if not _places.has(c): _places[c] = _live_at(c); change = true
	if change:
		all.clear()
		for list: Array in _places.values(): all.append_array(list)
	var count := {}
	for g: String in _draw: count[g] = 0
	for i in all.size():
		var b: Dictionary = all[i]
		if b.state == "gone": continue
		if b.state != "stuck": _live(b, dt, p, (i + _n) % 5 == 0)
		var k: Dictionary = KINDS[b.group]
		if count[b.group] >= MOST: continue
		var s: float = k.long * b.big
		var trip := Vector3(0, s * 0.02 * sin(_t * 30.0 + i), 0) if b.v > 0.0 else Vector3.ZERO
		_draw[b.group].set_instance_transform(count[b.group], Transform3D(Basis(Vector3.UP, b.yaw).scaled(Vector3.ONE * s), b.p + trip))
		_draw[b.group].set_instance_color(count[b.group], Color(b.tone, b.tone, b.tone))
		count[b.group] += 1
	for g: String in _draw: _draw[g].visible_instance_count = count[g]

func _live(b: Dictionary, dt: float, p: Player, look: bool) -> void:
	var d: float = b.p.distance_to(p.pos)
	b.wait -= dt
	if b.group == "flies":
		if b.air > 0.0:       # in the air, on the way to another spot
			b.air = maxf(0.0, b.air - dt * 1.4)
			b.p = (b.from as Vector3).lerp(b.home, 1.0 - b.air) + Vector3(sin(_t * 31.0) * 0.004, sin(b.air * PI) * 0.09, cos(_t * 27.0) * 0.004)
		elif b.wait < 0.0 or d < p.body.length * 1.1 and p.vel.length() > p.r.walk * 0.8: fly_off(b)
		return
	var v: float = b.v
	if b.group == "beetles" and d < p.body.length * 2.0 and p.vel.length() > p.r.walk * 0.8:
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
func target(eye: Vector3, look: Vector3, reach: float) -> Dictionary:
	var best := {}
	var least := INF
	for b: Dictionary in all:
		if b.state != "": continue
		var to: Vector3 = b.p - eye
		var d := to.length()
		if d > reach or d < 0.002: continue
		var off := look.angle_to(to)
		if off > 0.62: continue
		var cost := off * 1.6 + d / reach * 0.5
		if cost < least and game.world.clear_way(eye, b.p + Vector3(0, 0.004, 0)):
			least = cost
			best = b
	return best

## The nearest one you see in front of you, near enough to walk to.
func seen(from: Vector3, look: Vector3, r: float) -> Dictionary:
	var best := {}
	for b: Dictionary in all:
		var d: float = b.p.distance_to(from)
		if b.state == "" and d < r and look.angle_to(b.p - from) < 0.8: r = d; best = b
	return best

func take(b: Dictionary) -> void:
	b.state = "gone"
	gone[Vector3i(b.cell.x, b.cell.y, b.i)] = game.player._clock

## Six legs, or eight, and a body in its own proportions; one metre long, standing on y = 0.
func _shape(group: String) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: Array = {
		# where along the body (z, front is -), how high, its radii, its colour
		"ants": [[-0.36, 0.24, Vector3(0.13, 0.11, 0.14), Color(0.16, 0.06, 0.03)], [-0.12, 0.23, Vector3(0.07, 0.07, 0.14), Color(0.20, 0.08, 0.04)], [0.03, 0.22, Vector3(0.035, 0.05, 0.04), Color(0.18, 0.07, 0.03)], [0.27, 0.24, Vector3(0.15, 0.14, 0.22), Color(0.10, 0.04, 0.025)]],
		"termites": [[-0.38, 0.17, Vector3(0.14, 0.11, 0.13), Color(0.55, 0.28, 0.08)], [-0.17, 0.16, Vector3(0.10, 0.08, 0.11), Color(0.62, 0.48, 0.28)], [0.18, 0.17, Vector3(0.16, 0.14, 0.32), Color(0.74, 0.62, 0.42)]],
		"mites": [[0.05, 0.30, Vector3(0.36, 0.27, 0.42), Color(0.55, 0.06, 0.03)], [-0.38, 0.22, Vector3(0.14, 0.11, 0.13), Color(0.42, 0.05, 0.03)]],
		"beetles": [[-0.42, 0.20, Vector3(0.12, 0.09, 0.09), Color(0.03, 0.03, 0.03)], [-0.24, 0.22, Vector3(0.21, 0.13, 0.13), Color(0.03, 0.08, 0.05)], [0.14, 0.23, Vector3(0.26, 0.20, 0.37), Color(0.03, 0.12, 0.07)]],
		"flies": [[-0.33, 0.30, Vector3(0.17, 0.15, 0.11), Color(0.30, 0.03, 0.02)], [-0.10, 0.32, Vector3(0.15, 0.16, 0.18), Color(0.10, 0.10, 0.09)], [0.22, 0.28, Vector3(0.14, 0.13, 0.24), Color(0.20, 0.14, 0.05)]]}[group]
	for q: Array in parts:
		var s := SphereMesh.new()
		s.radius = 1.0; s.height = 2.0; s.radial_segments = 10; s.rings = 5
		_add(st, s, Transform3D(Basis.from_scale(q[2]), Vector3(0, q[1], q[0])), q[3])
	var dark: Color = (parts[0][3] as Color) * 0.7
	var legs := [-0.24, -0.10, 0.06] if group != "mites" else [-0.28, -0.10, 0.10, 0.28]
	for side: float in [-1.0, 1.0]:
		for z: float in legs:
			var hip := Vector3(side * 0.06, 0.22, z * 0.5 - 0.08)
			var knee := Vector3(side * 0.26, 0.34, z * 1.3 - 0.08)
			var foot := Vector3(side * 0.42, 0.0, z * 2.1 - 0.08)
			_stick(st, hip, knee, 0.022, dark)
			_stick(st, knee, foot, 0.014, dark)
		if group in ["ants", "termites", "beetles"]:       # feelers, bent like an elbow
			_stick(st, Vector3(side * 0.05, 0.28, -0.44), Vector3(side * 0.16, 0.36, -0.54), 0.014, dark)
			_stick(st, Vector3(side * 0.16, 0.36, -0.54), Vector3(side * 0.13, 0.26, -0.72), 0.012, dark)
		if group == "flies":
			var root := Vector3(side * 0.07, 0.44, -0.10)
			for v: Vector3 in [root, Vector3(side * 0.34, 0.42, 0.46), Vector3(side * 0.10, 0.44, 0.52)]:
				st.set_color(Color(0.55, 0.55, 0.5)); st.set_normal(Vector3.UP); st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.25 if group in ["ants", "beetles"] else 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()

func _add(st: SurfaceTool, m: PrimitiveMesh, x: Transform3D, c: Color) -> void:
	var a := m.get_mesh_arrays()
	var turn := x.basis.inverse().transposed()
	for i: int in a[Mesh.ARRAY_INDEX]:
		st.set_color(c)
		st.set_normal((turn * a[Mesh.ARRAY_NORMAL][i]).normalized())
		st.add_vertex(x * a[Mesh.ARRAY_VERTEX][i])

func _stick(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var x := (b - a).cross(Vector3(0.2, 1, 0.1)).normalized()
	var y := (b - a).normalized().cross(x)
	for i in 3:
		var p := x * cos(TAU * i / 3) + y * sin(TAU * i / 3)
		var q := x * cos(TAU * (i + 1) / 3) + y * sin(TAU * (i + 1) / 3)
		for v: Array in [[a, p], [b, p], [a, q], [a, q], [b, p], [b, q]]:
			st.set_color(c); st.set_normal(v[1]); st.add_vertex(v[0] + v[1] * r)
