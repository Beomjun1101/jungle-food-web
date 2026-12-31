class_name World
extends Node3D
## Streams the endless forest around the player. Chunks are computed on worker threads from the
## seed and thrown away behind you, then regrow exactly the same if you return.

const AntHill := preload("res://world/ant_hill.gd")
var ant_hills: Dictionary = {}     ## local entrances keyed by their permanent world cell

const CHUNK := 24.0
const GRID := 30                 ## ground squares per chunk side (0.8 m)
const STEP := CHUNK / GRID
const BLEND := 90.0             ## metres over which neighbouring regions mix
const SHIFT := 4096.0            ## keep the player near the origin for precision
const UPLOAD_SLICE := 1800       ## microseconds for a batch of finished mesh surfaces
const PLANT_BATCH := 50          ## attempts per step, keeping the original random sequences
const MELT_BATCH := 20           ## plants between pauses in the single-threaded build
const SLICE := 5000              ## a web page has no helpers: work this many microseconds, then draw a picture

var land: Land
var library: PlantLibrary
var web: FoodWeb
var forest: Forest               ## decides which species live where, and how many
var quality := 1
var alone := Plain.page()         ## no helper threads: one square of forest per picture
var origin := Vector2i.ZERO      ## in SHIFT units
var _chunks: Dictionary = {}     ## Vector2i -> {node, near, level, solid, hs, items, cells, tops}
var _jobs: Array = []            ## work begun but not finished, only when alone
var _single: Dictionary = {}     ## plants close to the eye, drawn one by one: key -> MultiMeshInstance3D
var _seen_from := Vector3.INF
var _uploads: Array = []         ## staged meshes, swapped only after their final surface
var _busy: Dictionary = {}
var _done: Array = []
var _lock := Mutex.new()
var _ground := ShaderMaterial.new()
var _water: MeshInstance3D
var river := River.new()
var nests := preload("res://world/bird_nests.gd").new()
var tide := 0.0                  ## how high the water stands. The picture keeps the water at 0, and the land sinks
var _patch := FastNoiseLite.new()

func setup(l: Land, w: FoodWeb, q: int, f: Forest) -> void:
	land = l
	web = w
	forest = f
	quality = q
	_patch.seed = l.seed_value + 77
	_patch.frequency = 0.045
	library = PlantLibrary.of(w, l.seed_value)
	_ground.shader = preload("res://world/ground.gdshader")
	_ground.set_shader_parameter("sediment", preload("res://assets/textures/sediment.png"))
	for p: Array in [["a", "forest_leaves_03_diff"], ["an", "forest_leaves_03_nor"], ["b", "brown_mud_leaves_01_diff"], ["bn", "brown_mud_leaves_01_nor"], ["c", "forest_leaves_02_diff"]]:
		_ground.set_shader_parameter(p[0], load("res://assets/textures/%s.jpg" % p[1]))
	_ground.set_shader_parameter("grain", library.grain)
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(560, 560)
	_water.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/water.gdshader")
	var rn := FastNoiseLite.new()
	rn.frequency = 0.02
	rn.fractal_octaves = 3
	var ri := rn.get_seamless_image(512, 512)
	ri.convert(Image.FORMAT_RGBA8)
	ri.bump_map_to_normal_map(7.0)
	ri.generate_mipmaps()
	wm.set_shader_parameter("ripples", ImageTexture.create_from_image(ri))
	wm.set_shader_parameter("grain", library.grain)
	_water.material_override = wm
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	add_child(river)
	river.setup(self, wm)

func radius() -> int: return ([4, 5, 7] if Plain.light() else [5, 7, 8])[quality]
func plant_factor() -> float: return [0.45, 0.8, 1.15][quality]

# world position <-> scene position
func gx(x: float) -> float: return x + origin.x * SHIFT
func gz(z: float) -> float: return z + origin.y * SHIFT

## Height of what you stand on here: the soil, or a log, root or termite mound lying on it.
func ground(p: Vector3) -> float:
	var h := maxf(soil(p), _top(p))
	if ant_hills.is_empty(): return h
	var hill: Variant = ant_hills.get(Vector2i(floori(gx(p.x) / AntHill.CELL), floori(gz(p.z) / AntHill.CELL)))
	return h if hill == null else AntHill.surface(hill, p, h)

## The water rises or falls to this height, in steps too small to see. Returns by how much.
func set_tide(level: float) -> float:
	var to := snappedf(level, 0.003)
	var up := to - tide
	if absf(up) < 0.001: return 0.0
	tide = to
	for c: Dictionary in _chunks.values():
		c.node.position.y = -tide
		if c.float != null: c.float.position.y = tide
	_seen_from = Vector3.INF
	return up

func _top(p: Vector3) -> float:
	var best := -INF
	var k := Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK))
	var c: Variant = _chunks.get(k)
	if c == null or c.tops.is_empty(): return best
	var q := Vector2(p.x - c.node.position.x, p.z - c.node.position.z)
	for t: Dictionary in c.tops:
		if (t.mid as Vector2).distance_squared_to(q) < t.reach: best = maxf(best, top_at(t, q.x, q.y))
	return best - tide

## Upper surface of a solid thing at this place in its square, or -INF beside it.
static func top_at(t: Dictionary, x: float, z: float) -> float:
	var l: Vector3 = t.back * Vector3(x, t.xf.origin.y, z)
	var m: Dictionary = t.map
	var fx: float = (l.x - m.box.position.x) / m.box.size.x * m.nx
	var fz: float = (l.z - m.box.position.z) / m.box.size.z * m.nz
	if fx < 0.0 or fz < 0.0 or fx >= m.nx or fz >= m.nz: return -INF
	var i := int(fx); var j := int(fz); var w: int = m.nx + 1
	var h := -INF; var low := INF
	for q: int in [j * w + i, j * w + i + 1, (j + 1) * w + i, (j + 1) * w + i + 1]:
		h = maxf(h, m.h[q])
	if h < -8.0: return -INF
	# smooth between the corners; a corner without wood counts as the foot of the thing
	var foot: float = m.box.position.y
	var a := lerpf(maxf(m.h[j * w + i], foot), maxf(m.h[j * w + i + 1], foot), fx - i)
	var b := lerpf(maxf(m.h[(j + 1) * w + i], foot), maxf(m.h[(j + 1) * w + i + 1], foot), fx - i)
	return (t.xf * Vector3(l.x, lerpf(a, b, fz - j), l.z)).y

## Height of the soil that is drawn: the flat triangles, not the smooth formula behind them.
## Animals, plants and eyes all use this, so nothing floats and nobody looks from below.
func soil(p: Vector3) -> float:
	var x := gx(p.x) / STEP
	var z := gz(p.z) / STEP
	var i := floori(x)
	var j := floori(z)
	var c: Variant = _chunks.get(Vector2i(floori(float(i) / GRID), floori(float(j) / GRID)))
	if c != null and c.near: return _on_triangle(c.hs, posmod(i, GRID) + 1, posmod(j, GRID) + 1, x - i, z - j) - tide
	var h := PackedFloat32Array([land.height(i * STEP, j * STEP), land.height((i + 1) * STEP, j * STEP), land.height(i * STEP, (j + 1) * STEP), land.height((i + 1) * STEP, (j + 1) * STEP)])
	return _between(h[0], h[1], h[2], h[3], x - i, z - j) - tide

static func _on_triangle(hs: PackedFloat32Array, i: int, j: int, fx: float, fz: float) -> float:
	var q := j * (GRID + 3) + i
	return _between(hs[q], hs[q + 1], hs[q + GRID + 3], hs[q + GRID + 4], fx, fz)

static func _between(a: float, b: float, c: float, d: float, fx: float, fz: float) -> float:
	if fx + fz <= 1.0: return a + fx * (b - a) + fz * (c - a)
	return d + (1.0 - fx) * (c - d) + (1.0 - fz) * (b - d)

## Which way the ground faces here. d: how wide the animal stands.
func slope(p: Vector3, d := 0.4) -> Vector3:
	return Vector3(ground(p - Vector3(d, 0, 0)) - ground(p + Vector3(d, 0, 0)), 2.0 * d, ground(p - Vector3(0, 0, d)) - ground(p + Vector3(0, 0, d))).normalized()
func global_xz(p: Vector3) -> Vector2: return Vector2(gx(p.x), gz(p.z))

## Moves everything when the player has gone very far. Returns how much the caller must move by.
func recentre(p: Vector3) -> Vector3:
	var s := Vector2i(roundi(p.x / SHIFT), roundi(p.z / SHIFT))
	if s == Vector2i.ZERO: return Vector3.ZERO
	origin += s
	var move := Vector3(-s.x * SHIFT, 0, -s.y * SHIFT)
	for c: Dictionary in _chunks.values(): c.node.position += move
	river.shift(move)
	_seen_from = Vector3.INF
	return move

var patient := false              ## only the squares around your feet are made at once; fill() makes the rest behind a loading bar
var _calm := []                   ## where nothing was left to do, so the search need not run again every picture

func focus(p: Vector3, wait := false) -> void:
	nests.advance(forest.hour)
	_water.position = Vector3(snappedf(p.x, 8.0), Land.WATER, snappedf(p.z, 8.0))
	var c := Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK))
	if not wait and _calm == [c, quality, _chunks.size()] and _busy.is_empty() and _done.is_empty() and _uploads.is_empty():
		_come_close(p)
		return
	_calm = []
	var R := radius()
	for k: Vector2i in _chunks.keys():
		var away := maxi(absi(k.x - c.x), absi(k.y - c.y))
		if away > R + 1:
			nests.remove(_chunks[k])
			_chunks[k].node.queue_free()
			_chunks.erase(k)
		elif away > 3 and _chunks[k].near: _clear_floor(_chunks[k])
	var need := []
	var mids: int = [2, 3, 4][quality]           # how many squares away trees keep single branches
	for x in range(-R, R + 1): for z in range(-R, R + 1):
		var k := c + Vector2i(x, z)
		var ring := maxi(absi(x), absi(z))
		if _busy.has(k): continue
		var have: Variant = _chunks.get(k)
		var level := (0 if quality > 0 else 1) if ring <= 1 else (1 if ring <= mids else 2)
		var grow := -1
		if have == null or have.level > level: grow = level
		elif have.level < level and ring != 2 and ring != mids + 1: grow = level   # a little patience, so nothing flickers at a border
		var floor_too: bool = ring <= 2 and (have == null or not have.near)
		var fine := ring <= fine_ring()
		if grow >= 0 or floor_too: need.append([ring * 4 + (0 if have == null else 1), k, grow, floor_too, fine])
		elif fine and have.near and not have.fine: need.append([ring * 4 + 2, k, -2, false, true])
	if need.is_empty() and _busy.is_empty(): _calm = [c, quality, _chunks.size()]
	need.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n: Array in need:
		if wait and patient and n[0] >= 8: break
		if _busy.size() >= (1 if alone else 6) and not wait: break
		var job := _job(n[1], n[2], n[3], _places(n[1]), true, n[4]) if n[2] > -2 else _finer(n[1])
		_busy[n[1]] = -1
		if wait: _work(job)
		elif alone: _jobs.append(job)
		else: _busy[n[1]] = WorkerThreadPool.add_task(_work.bind(job))
	if not _jobs.is_empty():
		var until := Time.get_ticks_usec() + (1 << 40 if wait else SLICE)
		while not _jobs.is_empty() and Time.get_ticks_usec() < until:
			(_jobs[0].todo.pop_front() as Callable).call()
			if _jobs[0].todo.is_empty(): _done.append(_jobs.pop_front())
	if _uploads.is_empty() or wait: _finish(1000 if wait else 1)
	var upload_until := Time.get_ticks_usec() + (1 << 40 if wait else UPLOAD_SLICE)
	while not _uploads.is_empty():
		if not (_uploads[0] as Callable).call(upload_until): break
		_uploads.pop_front()
		if Time.get_ticks_usec() >= upload_until: break
	_come_close(p)

## Works for one picture's time on the squares around p. Returns how much of the view is there, 0..1.
func fill(p: Vector3, ms := 45) -> float:
	var until := Time.get_ticks_msec() + ms
	focus(p)
	while _calm.is_empty() and Time.get_ticks_msec() < until:
		if not alone: OS.delay_msec(1)
		focus(p)
	return 1.0 if not _calm.is_empty() and settled() else minf(0.99, float(_chunks.size()) / pow(2 * radius() + 1, 2))

## Background jobs still read the land and the plants, so nothing may be freed before they end.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for task: int in _busy.values():
			if task >= 0: WorkerThreadPool.wait_for_task_completion(task)
		# In a browser, a half-planted square still owns callbacks bound
		# to the same square. Break that cycle when leaving the forest.
		for job: Dictionary in _jobs: job.todo.clear()

func ready_around(p: Vector3) -> bool:
	var c: Variant = _chunks.get(Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK)))
	return c != null and c.near

## Nothing left to make or to send to the graphics card.
func settled() -> bool: return _uploads.is_empty() and _busy.is_empty()

func chunk_count() -> int: return _chunks.size()

# ------------------------------------------------------------------ worker thread

## What the ecosystem holds around this square: region -> {mix, full}. Read on the main thread.
func _places(k: Vector2i) -> Dictionary:
	var out := {}
	var mid := (Vector2(k) + Vector2(0.5, 0.5)) * CHUNK
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]:
		var key := Forest.key_at(mid + Vector2(x, z) * (BLEND + CHUNK * 0.5))
		if out.has(key): continue
		var e := forest.region_at(Vector2(key) * Forest.REGION + Vector2.ONE)
		var full := {}
		for g: String in PlantLibrary.GROUND: full[g] = clampf(e.biomass(g) / 0.7, 0.0, 1.4)
		full["termites"] = e.biomass("termites")
		out[key] = {"mix": e.mix, "full": full}
	return out

## What stands where in one square, without drawing it.
func compute(k: Vector2i, near: bool, full: bool) -> Dictionary:
	var job := _job(k, 1 if full else 2, near, _places(k), false)
	while not job.todo.is_empty(): (job.todo.pop_front() as Callable).call()
	return job

## Work is cut into short steps. A helper thread does them all; a web page does a few in each picture.
## level: how fine the trees are (-1 = keep those that stand). near: soil and everything on it as well.
func _job(k: Vector2i, level: int, near: bool, here: Dictionary, draw := true, fine := true) -> Dictionary:
	var o := {"k": k, "level": level, "near": near, "fine": fine, "here": here, "ox": k.x * CHUNK, "oz": k.y * CHUNK, "items": [], "solid": [], "tops": [], "logs": [], "cells": {}, "taken": {}, "buf": {},
		"hs": PackedFloat32Array(), "bake_trees": Bake.new(), "bake_floor": Bake.new(), "bake_small": Bake.new(), "bake_shade": Bake.new(), "bake_float": Bake.new(), "todo": []}
	var todo: Array = o.todo
	if near or level >= 0:
		var n := GRID if near else 8
		o.hs.resize((n + 3) * (n + 3))
		for j in range(0, n + 3, 4): todo.append(_heights.bind(o, n, j))
	var trees := _dice(o, "plants")
	#                       group, spacing m, chance, young, species side by side
	for layer: Array in [["canopy", 6.0, 0.62, false, 5], ["treefruit", 8.0, 0.30, false, 3], ["canopy", 3.0, 0.36, true, 4], ["treefruit", 6.0, 0.22, true, 3]]:
		todo.append(_plant_layer.bind(o, layer, trees))
	if near:
		todo.append(_dress_trees.bind(o))
		for i in library.litter.size():
			var many: int = maxi(1, int(library.litter[i].density * CHUNK * CHUNK))
			for part in ceili(many / 150.0): _queue_litter(o, i, part, mini(150, many - part * 150))
		for group: String in PlantLibrary.GROUND:
			var tries := int(PlantLibrary.GROUND[group][0] * CHUNK * CHUNK * (plant_factor() if PlantLibrary.GROUND[group][0] > 0.3 else 1.0))
			# Keep the original seed per 200 attempts, even when yielding within a group.
			for part in ceili(tries / 200.0):
				var rng := _dice(o, "%s %d" % [group, part])
				var count := mini(200, tries - part * 200)
				for start in range(0, count, PLANT_BATCH): todo.append(_plant_floor.bind(o, group, rng, mini(PLANT_BATCH, count - start)))
		todo.append(func() -> void:
			o.items = o.buf.values()
			if draw: for it: Dictionary in o.items: for from in range(0, it.xf.size(), MELT_BATCH): todo.append(_melt.bind(o, it, from)))
	if draw and (near or level >= 0): todo.append(_ground_mesh.bind(o, GRID if near else 8))
	if draw and level >= 0: todo.append(func() -> void:
		for t: Dictionary in o.solid: todo.append(_melt_tree.bind(o, t))
		for b: Bake in [o.bake_trees, o.bake_shade, o.bake_floor, o.bake_small, o.bake_float]: todo.append(b.pack))
	return o

## The same plants of a square you now come near to, drawn better.
func _finer(k: Vector2i) -> Dictionary:
	var o := {"k": k, "level": -1, "near": false, "fine": true, "again": true, "items": _chunks[k].items, "solid": [], "bake_floor": Bake.new(), "bake_small": Bake.new(), "bake_float": Bake.new(), "todo": []}
	for it: Dictionary in o.items: for from in range(0, it.xf.size(), MELT_BATCH): o.todo.append(_melt.bind(o, it, from))
	for b: Bake in [o.bake_floor, o.bake_small, o.bake_float]: o.todo.append(b.pack)
	return o

func _work(o: Dictionary) -> void:
	while not o.todo.is_empty(): (o.todo.pop_front() as Callable).call()
	_lock.lock()
	_done.append(o)
	_lock.unlock()

## Heights with one extra ring, for seamless light across borders.
func _heights(o: Dictionary, n: int, from: int) -> void:
	var step := CHUNK / n
	var hs: PackedFloat32Array = o.hs
	for j in range(from, mini(from + 4, n + 3)): for i in n + 3: hs[j * (n + 3) + i] = land.height(o.ox + (i - 1) * step, o.oz + (j - 1) * step)
	o.hs = hs

func _ground_mesh(o: Dictionary, n: int) -> void:
	var step := CHUNK / n
	var hs: PackedFloat32Array = o.hs
	var v := PackedVector3Array(); var nm := PackedVector3Array(); var ix := PackedInt32Array()
	for j in n + 1: for i in n + 1:
		var q := (j + 1) * (n + 3) + i + 1
		v.append(Vector3(i * step, hs[q], j * step))
		nm.append(Vector3(hs[q - 1] - hs[q + 1], 2.0 * step, hs[q - n - 3] - hs[q + n + 3]).normalized())
	for j in n: for i in n:
		var q := j * (n + 1) + i
		ix.append_array([q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1])
	# skirts hide cracks between fine and coarse ground
	for e in 4:
		var start := v.size()
		for i in n + 1:
			var q: int = [i, n * (n + 1) + i, i * (n + 1), i * (n + 1) + n][e]
			v.append(v[q] - Vector3(0, 1.2, 0)); nm.append(nm[q])
			if i < n:
				var q2: int = [i + 1, n * (n + 1) + i + 1, (i + 1) * (n + 1), (i + 1) * (n + 1) + n][e]
				var s0 := start + i
				if e == 0 or e == 3: ix.append_array([q, s0, q2, q2, s0, s0 + 1])
				else: ix.append_array([q, q2, s0, q2, s0 + 1, s0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nm; arr[Mesh.ARRAY_INDEX] = ix
	o["ground"] = arr

## Soil height inside a square that is being planted; beyond its border the formula has to do.
func soil_in(o: Dictionary, x: float, z: float) -> float:
	if x < -STEP or z < -STEP or x >= CHUNK + STEP or z >= CHUNK + STEP: return land.height(o.ox + x, o.oz + z)
	var i := floori(x / STEP); var j := floori(z / STEP)
	return _on_triangle(o.hs, i + 1, j + 1, x / STEP - i, z / STEP - j)

func slope_in(o: Dictionary, x: float, z: float, d: float) -> Vector3:
	return Vector3(soil_in(o, x - d, z) - soil_in(o, x + d, z), 2.0 * d, soil_in(o, x, z - d) - soil_in(o, x, z + d)).normalized()

## own: age, damage, phase, tint, in steps of 1/255 as the graphics card will see them
static func _own(r: float, g: float, b: float, a: float) -> Color:
	return Color(roundf(r * 255.0) / 255.0, roundf(g * 255.0) / 255.0, roundf(b * 255.0) / 255.0, roundf(a * 255.0) / 255.0)

## on: what it holds on to: "" = the ground, "bark", "log"
func _put(o: Dictionary, key: String, species: String, l: Dictionary, vi: int, reach: float, at: Transform3D, own: Color, on := "") -> void:
	key += str(vi) + on
	if not o.buf.has(key): o.buf[key] = {"key": key, "species": species, "look": l, "vi": vi, "reach": reach, "on": on, "solid": l.solid, "size": l.tall, "xf": [], "own": PackedColorArray()}
	var it: Dictionary = o.buf[key]
	var cell := Vector2i(floori(at.origin.x / 4.0), floori(at.origin.z / 4.0))
	if not o.cells.has(cell): o.cells[cell] = []
	o.cells[cell].append([it, it.xf.size()])
	it.xf.append(at)
	it.own.append(own)

## Region borders are blurred, so species fade into each other as you walk.
func _place_at(rng: RandomNumberGenerator, here: Dictionary, x: float, z: float) -> Dictionary:
	var key := Forest.key_at(Vector2(x + rng.randf_range(-BLEND, BLEND), z + rng.randf_range(-BLEND, BLEND)))
	return here[key] if here.has(key) else here.values()[0]

func _choose(rng: RandomNumberGenerator, mix: Dictionary) -> String:
	var r := rng.randf()
	var id := ""
	for k: String in mix:
		id = k
		r -= mix[k]
		if r <= 0.0: break
	return id

func _dice(o: Dictionary, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([land.seed_value, o.k.x, o.k.y, what])
	return rng

## The same trees come out whatever the distance they are seen from. Every trunk keeps to its own
## square and leaves room for its neighbours, so no two ever grow through each other.
func _plant_layer(o: Dictionary, layer: Array, rng: RandomNumberGenerator) -> void:
	var cell: float = layer[1]
	var few := []
	for i in layer[4]: few.append(_choose(rng, _place_at(rng, o.here, o.ox + CHUNK * 0.5, o.oz + CHUNK * 0.5).mix[layer[0]]))
	for i in int(CHUNK / cell): for j in int(CHUNK / cell):
		var own_dice := rng.randi()
		if rng.randf() > layer[2]: continue
		var dice := RandomNumberGenerator.new()
		dice.seed = own_dice
		var id: String = few[dice.randi() % few.size()]
		var l: Dictionary = library.looks[id]
		var small: bool = layer[3] and not l.palm
		var tree: Dictionary = l.young[0] if small else l.trees[dice.randi() % l.trees.size()]
		var s := dice.randf_range(l.scale.x, l.scale.y) * (dice.randf_range(0.22, 0.5) if layer[3] and l.palm else 1.0)
		var b := Basis.from_euler(Vector3(dice.randfn(0, 0.03), dice.randf() * TAU, dice.randfn(0, 0.03))).scaled(Vector3(s * dice.randf_range(0.85, 1.15), s, s * dice.randf_range(0.85, 1.15)))
		var foot := _foot(tree) * s * 1.2 + (0.45 * s if l.stilt else 0.0)
		for go in 6:
			var x := clampf((i + dice.randf()) * cell + dice.randfn(0.0, go * 0.9), foot + 0.05, CHUNK - foot - 0.05)
			var z := clampf((j + dice.randf()) * cell + dice.randfn(0.0, go * 0.9), foot + 0.05, CHUNK - foot - 0.05)
			var free := true
			for t: Dictionary in o.solid:
				if Vector2(t.at.x - x, t.at.z - z).length() < t.foot + foot + 0.12: free = false; break
			if not free: continue
			var h := land.height(o.ox + x, o.oz + z)
			if h < 0.12 or dice.randf() < land.clearing(o.ox + x, o.oz + z) * 1.2: break
			_stand(o, id, l, tree, small, Vector3(x, h, z), b, s, foot, _own(dice.randf() * dice.randf(), dice.randf(), dice.randf(), dice.randf()))
			break

func _stand(o: Dictionary, id: String, l: Dictionary, tree: Dictionary, small: bool, at: Vector3, b: Basis, s: float, foot: float, own: Color) -> void:
	var t := {"at": at, "r": tree.radius * s, "foot": foot, "species": id, "tree": tree, "xf": Transform3D(b, at), "own": own, "s": s, "perches": [], "small": small, "shape": PackedFloat32Array(), "palm": l.palm}
	if o.near or o.level in [0, 1]:
		for q: Vector3 in tree.perches:
			var p := b * q
			var w := bend(maxf(p.y, 0.0), own)
			t.perches.append(at + p + Vector3(w.x, 0, w.y))
		if not tree.rings.is_empty() and not small:
			for i in 24: 
				var q: Vector3 = bark_at(t, TAU * i / 24.0, 0.25).origin - at
				t.shape.append(Vector2(q.x, q.z).length())
	o.solid.append(t)

## Widest reach of the roots at the soil.
func _foot(tree: Dictionary) -> float:
	if tree.rings.is_empty(): return tree.radius * 1.3
	if not tree.has("foot"):
		var best := 0.0
		for j in tree.rings.y.size():
			if tree.rings.y[j] > 0.8: break
			for i in tree.rings.n: best = maxf(best, tree.rings.r[j * tree.rings.n + i])
		tree["foot"] = best
	return tree.foot

## How far a trunk leans away at height h. The shaders use the same rule.
static func bend(h: float, own: Color) -> Vector2:
	var s := own.b * 91.0
	return Vector2(sin(h * 0.21 + s) - sin(s), cos(h * 0.17 + s * 1.3) - cos(s * 1.3)) * 0.35 * own.g

func _bark_point(t: Dictionary, j: int, i: int) -> Vector3:
	var g: Dictionary = t.tree.rings
	var a: float = TAU * i / g.n
	var r: float = g.r[j * g.n + i % g.n]
	var p: Vector3 = t.xf.basis * Vector3(cos(a) * r, g.y[j], sin(a) * r)
	var h := maxf(p.y, 0.0)
	var s: float = t.own.b * 91.0
	var w: float = atan2(p.z, p.x)
	var swell: float = 1.0 + (0.10 * sin(w * 3.0 + s + h * 0.35) * sin(h * 0.9 + s) + 0.05 * sin(w * 7.0 - s + h * 2.1)) * (1.0 - smoothstep(0.30, 0.45, h / (t.tree.height * t.s)))
	var lean := bend(h, t.own)
	return t.at + Vector3(p.x * swell + lean.x, p.y, p.z * swell + lean.y)

## The place on the drawn bark in this direction, h metres above the foot. z points away from the wood.
func bark_at(t: Dictionary, angle: float, h: float) -> Transform3D:
	var g: Dictionary = t.tree.rings
	var y: float = h / t.s
	var j := 0
	while j < g.y.size() - 2 and g.y[j + 1] < y: j += 1
	var d: Vector3 = t.xf.basis.inverse() * Vector3(cos(angle), 0, sin(angle))
	var f: float = fposmod(atan2(d.z, d.x) / TAU, 1.0) * g.n
	var i := int(f)
	var a := _bark_point(t, j, i); var b := _bark_point(t, j, i + 1); var c := _bark_point(t, j + 1, i); var e := _bark_point(t, j + 1, i + 1)
	var u: float = clampf((y - g.y[j]) / (g.y[j + 1] - g.y[j]), 0.0, 1.0)
	var p := a.lerp(b, f - i).lerp(c.lerp(e, f - i), u)
	var out := (c.lerp(e, f - i) - a.lerp(b, f - i)).cross(b - a).normalized()
	if out.dot(Vector3(cos(angle), 0, sin(angle))) < 0.0: out = -out
	var side := Vector3.UP.cross(out).normalized()
	return Transform3D(Basis(side, out.cross(side), out), p)

# Only these understory plants have a climbing or nest form. A sapling or a
# ground fern fastened sideways to a trunk looks like a loose spray of leaves.
const CLIMBERS := ["monstera_adansonii", "syngonium_podophyllum", "anthurium_clavigerum", "anthurium_ernestii"]

func _climber(rng: RandomNumberGenerator, mix: Dictionary) -> String:
	var total := 0.0
	for id: String in CLIMBERS: total += mix.get(id, 0.0)
	var choice := rng.randf() * total
	for id: String in CLIMBERS:
		choice -= mix.get(id, 0.0)
		if choice < 0.0: return id
	return ""

## Orchids, bromeliads and climbing leaves hold on to the bark of large trees.
func _dress_trees(o: Dictionary) -> void:
	var rng := _dice(o, "on trees")
	o.roots = {}
	o.stems = {}
	for t: Dictionary in o.solid:
		_mark_roots(o, t)
		if t.small or t.palm or t.tree.height < 14.0: continue
		for e in rng.randi_range(0, 5):
			var group := "flowers" if rng.randf() < 0.6 else "leaves"
			var mix: Dictionary = _place_at(rng, o.here, o.ox + t.at.x, o.oz + t.at.z).mix[group]
			var id := _climber(rng, mix) if group == "leaves" else _choose(rng, mix)
			if id.is_empty(): continue
			var l: Dictionary = library.looks[id]
			if group == "flowers" and not l.on_trees: continue
			var bark := bark_at(t, rng.randf() * TAU, rng.randf_range(0.8, 9.0))
			var up := (bark.basis.z * 0.75 + Vector3.UP * 0.65).normalized()
			var side := up.cross(bark.basis.x).normalized()
			var b := (Basis(side.cross(up).normalized(), up, side) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * rng.randf_range(0.6, 1.2))
			_put(o, id, id, l, rng.randi() % l.variants.size(), 50.0, Transform3D(b, bark.origin - bark.basis.z * 0.02), _own(rng.randf() * 0.4, rng.randf() * 0.5, rng.randf(), rng.randf()), "bark")

## Fallen wood, roots, mounds and dead leaves lie along the ground they fell on.
func _queue_litter(o: Dictionary, which: int, part: int, many: int) -> void:
	var rng := _dice(o, "litter %d %d" % [which, part])
	var l: Dictionary = library.litter[which]
	var place := _place_at(rng, o.here, o.ox, o.oz)
	if l.has("needs") and place.full[l.needs] < 0.05: return
	var tries: float = l.density * CHUNK * CHUNK
	var rest := fposmod(tries, 1.0) if tries >= 1.0 else tries
	var n := many + (1 if part == 0 and tries >= 1.0 and rng.randf() < rest else 0)
	if tries < 1.0: n = 1 if rng.randf() < rest else 0
	for start in range(0, n, PLANT_BATCH): o.todo.append(_scatter.bind(o, l, rng, mini(PLANT_BATCH, n - start)))

func _scatter(o: Dictionary, l: Dictionary, rng: RandomNumberGenerator, n: int) -> void:
	for i in n:
		var x := rng.randf() * CHUNK; var z := rng.randf() * CHUNK
		if not _likes(o, rng, l, x, z): continue
		var s := lerpf(l.scale.x, l.scale.y, pow(rng.randf(), 1.6))
		var vi: int = rng.randi() % l.variants.size()
		var own := _own(l.age if l.age > 0.0 else pow(rng.randf(), 3.0), rng.randf() * rng.randf(), rng.randf(), rng.randf())
		if not l.solid:
			if _in_wood(o, x, z, 0.0): continue
			_put(o, l.name, "", l, vi, l.reach, _flat_on(o, rng, x, z, s, 0.015, 0.065), own)
			continue
		var box: AABB = l.variants[vi][0][0].get_aabb()
		var wide := Vector2(box.size.x, box.size.z).length() * 0.5 * s
		for go in 8:
			var fx := clampf(x + rng.randfn(0, go), wide, CHUNK - wide); var fz := clampf(z + rng.randfn(0, go), wide, CHUNK - wide)
			if soil_in(o, fx, fz) < 0.10: continue
			var at := _lay(o, fx, fz, rng.randf() * TAU, box, s, l.sink)
			if at.origin.y == INF or not _room(o, at, box, s): continue
			_put(o, l.name, "", l, vi, l.reach, at, own)
			o.taken["wood %d" % o.taken.size()] = [at, box, s]
			if l.has("tops"):
				var mid := at * box.get_center()
				var top := {"xf": at, "back": at.affine_inverse(), "map": l.tops[vi], "mid": Vector2(mid.x, mid.z), "reach": (wide + 0.3) * (wide + 0.3), "name": l.name}
				o.tops.append(top)
				if l.name == "dead_tree_trunk_02": o.logs.append(top)
			break

## A long thing resting on the soil below its two ends and its two sides.
func _lay(o: Dictionary, x: float, z: float, yaw: float, box: AABB, s: float, sink: float) -> Transform3D:
	var ax := Vector3(cos(yaw), 0, -sin(yaw)); var az := Vector3(sin(yaw), 0, cos(yaw))
	var hx := maxf(box.size.x * 0.42 * s, 0.05); var hz := maxf(box.size.z * 0.42 * s, 0.05)
	var at := func(d: Vector3) -> float: return soil_in(o, x + d.x, z + d.z)
	var a: float = at.call(ax * hx); var b: float = at.call(-ax * hx); var c: float = at.call(az * hz); var d: float = at.call(-az * hz)
	var mid: float = at.call(Vector3.ZERO)
	var rest := (a + b) * 0.5 if hx > hz else (c + d) * 0.5
	if absf(rest - mid) > 0.10 + 0.3 * box.size.y * s: return Transform3D(Basis(), Vector3(0, INF, 0))   # too uneven to lie on
	var X := (ax * 2.0 * hx + Vector3(0, a - b, 0)).normalized()
	var Z := (az * 2.0 * hz + Vector3(0, c - d, 0)).normalized()
	var Y := Z.cross(X).normalized()
	Z = X.cross(Y).normalized()
	var basis := Basis(X, Y, Z).scaled_local(Vector3.ONE * s)
	var foot := box.get_center(); foot.y = box.position.y + box.size.y * sink
	return Transform3D(basis, Vector3(x, minf(maxf(rest, mid), mid + 0.12), z) - basis * foot)

## Is there room for a solid thing between the trees and the wood already here?
func _room(o: Dictionary, at: Transform3D, box: AABB, s: float) -> bool:
	var long := box.size.x > box.size.z
	var half := (at.basis.x if long else at.basis.z) * maxf(box.size.x, box.size.z) * 0.5
	var thick := minf(box.size.x, box.size.z) * 0.5 * s
	var mid := at * box.get_center()
	var a := Vector2(mid.x - half.x, mid.z - half.z); var b := Vector2(mid.x + half.x, mid.z + half.z)
	for t: Dictionary in o.solid:
		var q := Vector2(t.at.x, t.at.z)
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < t.foot + thick: return false
	for w: Variant in o.taken.values():
		var c: Vector3 = w[0] * w[1].get_center()
		var other := (w[0].basis.x if w[1].size.x > w[1].size.z else w[0].basis.z) as Vector3
		var h2: Vector3 = other * maxf(w[1].size.x, w[1].size.z) * 0.5
		var pair := Geometry2D.get_closest_points_between_segments(a, b, Vector2(c.x - h2.x, c.z - h2.z), Vector2(c.x + h2.x, c.z + h2.z))
		if pair[0].distance_to(pair[1]) < thick + minf(w[1].size.x, w[1].size.z) * 0.5 * w[2]: return false
	return true

func _in_wood(o: Dictionary, x: float, z: float, more: float) -> bool:
	for t: Dictionary in o.solid:
		if absf(t.at.x - x) < 3.0 and absf(t.at.z - z) < 3.0 and Vector2(t.at.x - x, t.at.z - z).length() < _wide(t, atan2(z - t.at.z, x - t.at.x)) + more: return true
	for t: Dictionary in o.tops:
		if t.mid.distance_squared_to(Vector2(x, z)) < t.reach and top_at(t, x, z) > soil_in(o, x, z) - 0.02: return true
	return false

## How far a trunk with its roots reaches in this direction.
static func _wide(t: Dictionary, angle: float) -> float:
	if t.shape.is_empty(): return t.r
	var f: float = fposmod(angle / TAU, 1.0) * t.shape.size()
	return lerpf(t.shape[int(f) % t.shape.size()], t.shape[(int(f) + 1) % t.shape.size()], f - int(f))

## Each species has its own patches and its own kind of place, so the mix changes as you walk.
func _likes(o: Dictionary, rng: RandomNumberGenerator, l: Dictionary, x: float, z: float) -> bool:
	var wx: float = o.ox + x; var wz: float = o.oz + z
	var p := smoothstep(-0.25, 0.35, _patch.get_noise_3d(wx, wz, l.noise))
	if rng.randf() > lerpf(1.0, p * p, l.patchy): return false
	var h := soil_in(o, x, z)
	if h < 0.06: return false
	var open := land.clearing(wx, wz)
	var like: float = l.likes.z * open + (1.0 - open) * lerpf(l.likes.x, l.likes.y, land.flooded(wx, wz))
	if l.bank: like = 1.4 * (1.0 - smoothstep(0.3, 1.3, h))
	return rng.randf() <= like

## Standing or lying on the slope, turned any way, wobbling by tilt. follow: 0 = straight up, 1 = square to the ground
func _flat_on(o: Dictionary, rng: RandomNumberGenerator, x: float, z: float, s: float, tilt: float, wide: float, follow := 1.0) -> Transform3D:
	var up := Vector3.UP.slerp(slope_in(o, x, z, wide), follow)
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis.from_euler(Vector3(rng.randfn(0, tilt), rng.randf() * TAU, rng.randfn(0, tilt)))
	return Transform3D(b.scaled_local(Vector3(s * rng.randf_range(0.85, 1.15), s * rng.randf_range(0.85, 1.15), s)), Vector3(x, soil_in(o, x, z), z))

# Walkers feel a trunk at ankle height. Short shoots need the wider outline
# where the buttresses meet the soil. Index only nearby roots, including the
# long ones that extend several metres beyond the centre of a kapok.
const STEM_CELL := 0.28
const ROOT_MARGIN := 0.37

func _mark_roots(o: Dictionary, t: Dictionary) -> void:
	var outline := PackedVector2Array()
	var centre := Vector2(t.at.x, t.at.z)
	if not t.shape.is_empty():
		for i in t.tree.rings.n:
			var p := _bark_point(t, 1, i)
			outline.append(Vector2(p.x, p.z))
	var reach: float = t.foot + ROOT_MARGIN
	var start := Vector2i(((centre - Vector2.ONE * reach) / 4.0).floor())
	var end := Vector2i(((centre + Vector2.ONE * reach) / 4.0).floor())
	var root := {"centre": centre, "reach2": reach * reach, "outline": outline, "foot": t.foot}
	for x in range(start.x, end.x + 1): for z in range(start.y, end.y + 1):
		var key := Vector2i(x, z)
		if not o.roots.has(key): o.roots[key] = []
		o.roots[key].append(root)

func _reserve_stem(o: Dictionary, p: Vector2, radius: float) -> bool:
	var spot := Vector2i((p / STEM_CELL).floor())
	if o.stems.has(spot): return false
	# Leaves may touch, but stems on opposite sides of a grid boundary
	# should not grow out of the same point.
	for x in range(-1, 2): for z in range(-1, 2):
		var other: Variant = o.stems.get(spot + Vector2i(x, z))
		if other != null and p.distance_to(Vector2(other.x, other.z)) < minf(STEM_CELL, other.y + radius): return false
	for tree: Dictionary in o.roots.get(Vector2i((p / 4.0).floor()), []):
		if p.distance_squared_to(tree.centre) > tree.reach2: continue
		var outline: PackedVector2Array = tree.outline
		if outline.is_empty():
			if p.distance_to(tree.centre) < tree.foot + radius: return false
			continue
		if Geometry2D.is_point_in_polygon(p, outline): return false
		for i in outline.size():
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, outline[i-1], outline[i])) < radius * radius: return false
	o.stems[spot] = Vector3(p.x, radius, p.y)
	return true

func _stem_site(o: Dictionary, pos: Vector2, radius: float, phase: float) -> Vector2:
	if _reserve_stem(o, pos, radius): return pos
	# Try a spiral in the same patch, always in the same order for this plant.
	for j in 12:
		var q := pos + Vector2.from_angle(phase * TAU + j * 2.4) * (0.30 + 0.125 * j)
		if q.x < 0.0 or q.x >= CHUNK or q.y < 0.0 or q.y >= CHUNK: continue
		if soil_in(o, q.x, q.y) < 0.06 or _in_wood(o, q.x, q.y, 0.05): continue
		if _reserve_stem(o, q, radius): return q
	return Vector2.INF

func _plant_floor(o: Dictionary, group: String, rng: RandomNumberGenerator, tries: int) -> void:
	var reach: float = PlantLibrary.GROUND[group][1]
	for i in tries:
		var x := rng.randf() * CHUNK
		var z := rng.randf() * CHUNK
		var place := _place_at(rng, o.here, o.ox + x, o.oz + z)
		if rng.randf() > place.full[group] / 1.4: continue  # a forest eaten bare looks bare
		var id := _choose(rng, place.mix[group])
		if id == "": continue
		var l: Dictionary = library.looks[id]
		if l.on_trees and rng.randf() > 0.1: continue
		if rng.randf() > l.get("thin", 1.0): continue
		var s := lerpf(l.scale.x, l.scale.y, pow(rng.randf(), 1.6))
		var vi: int = rng.randi() % l.variants.size()
		var own := _own(pow(rng.randf(), 3.0), rng.randf() * rng.randf(), rng.randf(), rng.randf())
		if group == "waterplants":
			var h := soil_in(o, x, z)
			var p := smoothstep(-0.25, 0.35, _patch.get_noise_3d(o.ox + x, o.oz + z, l.noise))
			if h > -0.12 or h < -1.7 or land.flow(o.ox + x, o.oz + z).length() > 0.34 or rng.randf() > lerpf(1.0, p * p, l.patchy): continue
			_put(o, id, id, l, vi, reach, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * s), Vector3(x, h if l.rooted else Land.WATER, z)), own)
			if not l.rooted: o.buf[id + str(vi)]["floats"] = true
			continue
		if l.grows != "" and _on_wood(o, rng, id, l, vi, s, own, reach): continue
		if l.grows == "wood" or not _likes(o, rng, l, x, z): continue
		var spot := Vector2i(floori(x / STEM_CELL), floori(z / STEM_CELL))
		if o.taken.has(spot) or _in_wood(o, x, z, 0.05): 
			x = clampf(x + rng.randfn(0, 0.6), 0.0, CHUNK - 0.01); z = clampf(z + rng.randfn(0, 0.6), 0.0, CHUNK - 0.01)
			spot = Vector2i(floori(x / STEM_CELL), floori(z / STEM_CELL))
			if o.taken.has(spot) or _in_wood(o, x, z, 0.05) or soil_in(o, x, z) < 0.06: continue
		if group in ["leaves", "flowers"]:
			# Keep the seed site reserved so moving one shoot never changes the
			# following random draws, species, colours or plant variants.
			o.taken[spot] = true
			var radius := clampf(maxf(l.box.size.x, l.box.size.z) * s * 0.21, 0.055, ROOT_MARGIN)
			var pos := _stem_site(o, Vector2(x, z), radius, own.b)
			if not pos.is_finite():
				# Still consume this seedling's orientation and scale draws.
				_flat_on(o, rng, x, z, s, l.tilt, 0.2, 0.35)
				continue
			x = pos.x
			z = pos.y
		# Creeping grasses root along their full length. A mostly upright
		# placement leaves half the runner suspended on the downhill side.
		var runner := id in ["paspalum_repens", "paspalum_conjugatum", "axonopus_compressus"]
		var follow := 1.0 if runner or group in ["fungi", "fruit"] else 0.35
		var at := _flat_on(o, rng, x, z, s, 0.003 if runner else l.tilt, 0.2, follow)
		at.origin.y -= l.sink * s
		_put(o, id, id, l, vi, reach, at, own)

## Fungi that eat wood grow out of a log, or low on a trunk.
func _on_wood(o: Dictionary, rng: RandomNumberGenerator, id: String, l: Dictionary, vi: int, s: float, own: Color, reach: float) -> bool:
	if not o.logs.is_empty() and rng.randf() < 0.6:
		var t: Dictionary = o.logs[rng.randi() % o.logs.size()]
		var m: Dictionary = t.map
		for go in 6:
			var long := rng.randf_range(0.12, 0.88); var over := rng.randf_range(0.18, 0.82)
			var q := Vector3(lerpf(m.box.position.x, m.box.end.x, long), 0, lerpf(m.box.position.z, m.box.end.z, over))
			var w: Vector3 = t.xf * q
			var y := top_at(t, w.x, w.z)
			if y < soil_in(o, w.x, w.z) + 0.06: continue
			if minf(minf(top_at(t, w.x - 0.06, w.z), top_at(t, w.x + 0.06, w.z)), minf(top_at(t, w.x, w.z - 0.06), top_at(t, w.x, w.z + 0.06))) < y - 0.10: continue   # not over the edge
			var n := Vector3(maxf(top_at(t, w.x - 0.06, w.z), y - 0.12) - maxf(top_at(t, w.x + 0.06, w.z), y - 0.12), 0.12, maxf(top_at(t, w.x, w.z - 0.06), y - 0.12) - maxf(top_at(t, w.x, w.z + 0.06), y - 0.12)).normalized()
			var b: Basis
			if l.grows == "wood":
				# The whole cluster follows the side of the log. A vertical
				# frame on sloping timber left its upper shelves suspended.
				var side := Vector3.UP.cross(n)
				if side.length() < 0.25: continue
				side = side.normalized()
				b = Basis(side, n.cross(side), n)
			else: b = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU)
			_put(o, id, id, l, vi, reach, Transform3D(b.scaled_local(Vector3.ONE * s), Vector3(w.x, y, w.z) - n * 0.012), own, "log")
			return true
	if l.grows != "wood": return false
	for go in 5:
		if o.solid.is_empty(): return false
		var t: Dictionary = o.solid[rng.randi() % o.solid.size()]
		if t.small or t.palm or t.r < 0.12: continue
		var bark := bark_at(t, rng.randf() * TAU, 0.10 + 1.6 * pow(rng.randf(), 1.6))
		if bark.origin.y < soil_in(o, bark.origin.x, bark.origin.z) + 0.05: continue
		_put(o, id, id, l, vi, reach, Transform3D(bark.basis.scaled_local(Vector3.ONE * s), bark.origin - bark.basis.z * 0.003), own, "bark")
		return true
	return false

func _melt(o: Dictionary, it: Dictionary, from: int) -> void:
	var l: Dictionary = it.look
	if it.reach < 20.0 and not o.fine: return       # nobody sees a mushroom from there
	var bake: Bake = o.bake_float if it.has("floats") else o.bake_small if it.reach < 20.0 else o.bake_floor
	var shapes: Array = (l.mid if o.fine else l.sparse)[it.vi]
	for i in range(from, mini(from + MELT_BATCH, it.xf.size())):
		var x: Transform3D = it.xf[i]
		for p: Array in shapes: bake.add(p[1], p[0], x, it.own[i], x.origin, _height_of(l, p[1]) * x.basis.y.length(), l.tone)

func _height_of(l: Dictionary, kind: String) -> float:
	return 0.45 if kind.begins_with("leaf") else maxf(l.tall, 0.1) if not l.flat else 9.0

func _melt_tree(o: Dictionary, t: Dictionary) -> void:
	var l: Dictionary = library.looks[t.species]
	var g: Dictionary = t.tree.levels[o.level]
	o.bake_trees.add(l.bark, g.trunk, t.xf, t.own, t.at, t.tree.height * t.s, l.bark_tint)
	o.bake_trees.add(l.crown, g.crown, t.xf, t.own, t.at, t.tree.height * t.s, l.tone)
	if o.level > 0: return
	# near trees throw the shadow of their lighter shape: nobody can tell, and it is drawn twice in every picture
	g = t.tree.levels[1]
	o.bake_shade.add(l.bark, g.trunk, t.xf, t.own, t.at, t.tree.height * t.s, l.bark_tint)
	o.bake_shade.add(l.crown, g.crown, t.xf, t.own, t.at, t.tree.height * t.s, l.tone)

# ------------------------------------------------------------------ main thread

func _finish(limit: int) -> void:
	for i in limit:
		_lock.lock()
		var out: Variant = _done.pop_front() if not _done.is_empty() else null
		_lock.unlock()
		if out == null: return
		_build(out)

func _build(o: Dictionary) -> void:
	var task: int = _busy.get(o.k, -1)
	if task >= 0: WorkerThreadPool.wait_for_task_completion(task)
	_busy.erase(o.k)
	if not _chunks.has(o.k):
		var node := Node3D.new()
		node.position = Vector3(o.k.x * CHUNK - origin.x * SHIFT, -tide, o.k.y * CHUNK - origin.y * SHIFT)
		add_child(node)
		_chunks[o.k] = {"node": node, "near": false, "fine": false, "level": 9, "solid": [], "hs": PackedFloat32Array(), "items": [], "cells": {}, "tops": [], "ground": null, "trees": null, "shade": null, "floor": null, "small": null, "float": null}
	var c: Dictionary = _chunks[o.k]
	if o.has("again"):
		if c.near and is_same(c.items, o.items):
			c.fine = true
			_later(c, "floor", o.bake_floor)
			_later(c, "small", o.bake_small)
			_later(c, "float", o.bake_float)
		return
	if o.has("ground") and (o.near or not c.near):
		var gm := ArrayMesh.new()
		gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o.ground)
		_swap(c, "ground", gm)
		c.ground.material_override = _ground
		c.ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if o.level >= 0:
		c.level = o.level
		_later(c, "trees", o.bake_trees)
		if c.shade != null: c.shade.mesh = null
		if o.level == 0: _later(c, "shade", o.bake_shade)
	if o.near or c.solid.is_empty() or o.level in [0, 1]: c.solid = o.solid
	if o.near:
		if not c.near: nests.grow(self, c, _dice(o, "nests"))
		c.near = true
		c.fine = o.fine
		c.hs = o.hs; c.items = o.items; c.cells = o.cells; c.tops = o.tops
		_swap(c, "floor", null)
		_swap(c, "small", null)
		_swap(c, "float", null)
		_later(c, "floor", o.bake_floor)
		_later(c, "small", o.bake_small)
		_later(c, "float", o.bake_float)
		c.float.visibility_range_end = [40.0, 60.0, 84.0][quality]
		c.float.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.floor.visibility_range_end = [40.0, 60.0, 84.0][quality]
		c.small.visibility_range_end = [20.0, 30.0, 40.0][quality]
		c.floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality == 2 and o.fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.small.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# A distant square cannot change which plants the close-up pass uses.
		var q: Vector3 = _seen_from - c.node.position
		var r := close_range()
		if q.x >= -r and q.x < CHUNK + r and q.z >= -r and q.z < CHUNK + r:
			_seen_from = Vector3.INF

func _later(c: Dictionary, what: String, b: Bake) -> void:
	var m := ArrayMesh.new()
	_uploads.append(func(until: int) -> bool:
		if not is_instance_valid(c.node) or (what not in ["trees", "shade"] and not c.near): return true
		if not b.upload(m, library.surfaces, until): return false
		_swap(c, what, m)
		return true)

func _swap(c: Dictionary, what: String, m: Mesh) -> void:
	if c[what] == null:
		c[what] = MeshInstance3D.new()
		c.node.add_child(c[what])
		if what == "float": c.float.position.y = tide
	c[what].mesh = m
	if what == "shade":
		c.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		c.trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif what == "trees": c.trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _clear_floor(c: Dictionary) -> void:
	nests.remove(c)
	c.near = false; c.items = []; c.cells = {}; c.tops = []
	for what: String in ["floor", "small", "float"]: c[what].mesh = null

## Squares whose floor is drawn with all leaves; the ring outside them gets fewer, larger ones.
func fine_ring() -> int: return 0 if quality == 0 else 1

## How far from the eye plants are drawn one by one, with all their detail.
func close_range() -> float: return ([5.0, 7.0, 10.0] if Plain.light() else [7.0, 10.0, 15.0])[quality]

## Replaces the melted plants around the eye with full ones. Both use the same circle, so none is missing or double.
func _come_close(p: Vector3) -> void:
	var R := close_range()
	if p.distance_to(_seen_from) < R * 0.12: return
	_seen_from = p
	var sets := {}
	for x in range(floori(gx(p.x - R) / CHUNK), floori(gx(p.x + R) / CHUNK) + 1): for z in range(floori(gz(p.z - R) / CHUNK), floori(gz(p.z + R) / CHUNK) + 1):
		var c: Variant = _chunks.get(Vector2i(x, z))
		if c == null or not c.near: continue
		var o: Vector3 = c.node.position
		var q := p - o
		for i in range(maxi(floori((q.x - R) / 4.0), -1), mini(floori((q.x + R) / 4.0), 6) + 1): for j in range(maxi(floori((q.z - R) / 4.0), -1), mini(floori((q.z + R) / 4.0), 6) + 1):
			for e: Array in c.cells.get(Vector2i(i, j), []):
				var it: Dictionary = e[0]
				var f: Transform3D = it.xf[e[1]]
				if it.has("floats"): f.origin.y = tide
				if f.origin.distance_squared_to(q) >= R * R: continue
				if not sets.has(it.key): sets[it.key] = [it, PackedFloat32Array()]
				var own: Color = it.own[e[1]]
				var t: Color = it.look.tone
				var b := f.basis
				sets[it.key][1].append_array([b.x.x, b.y.x, b.z.x, f.origin.x + o.x, b.x.y, b.y.y, b.z.y, f.origin.y + o.y, b.x.z, b.y.z, b.z.z, f.origin.z + o.z, t.r, t.g, t.b, 1.0, own.r, own.g, own.b, own.a])
	for key: String in _single:
		if not sets.has(key): for m: MultiMeshInstance3D in _single[key]: m.visible = false
	for key: String in sets:
		var it: Dictionary = sets[key][0]
		var data: PackedFloat32Array = sets[key][1]
		if not _single.has(key):
			_single[key] = []
			for part: Array in it.look.variants[it.vi]:
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = MultiMesh.new()
				mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				mi.multimesh.use_colors = true
				mi.multimesh.use_custom_data = true
				mi.multimesh.mesh = part[0]
				mi.material_override = part[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if it.reach > 25.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.set_meta("species", it.species)
				add_child(mi)
				_single[key].append(mi)
		var n := data.size() / 20
		for m: MultiMeshInstance3D in _single[key]:
			m.visible = true
			var room := m.multimesh.instance_count
			if room < n:
				room = n + n / 2
				m.multimesh.instance_count = room
			var all := data.duplicate()
			# plants that paint themselves take no colour from their neighbours
			if m.material_override.shader == library.PAINTED: for i in n: all[i * 20 + 12] = 1.0; all[i * 20 + 13] = 1.0; all[i * 20 + 14] = 1.0
			all.resize(room * 20)
			m.multimesh.buffer = all
			m.multimesh.visible_instance_count = n
	RenderingServer.global_shader_parameter_set("near_life", Vector4(p.x, p.y, p.z, R))

# ------------------------------------------------------------------ asked by the animals

## Called once when framing a menu. Include the canopy of each small plant,
## even when only a leaf reaches into the camera's path across a square edge.
func understory_near(p: Vector3, r: float) -> Array[AABB]:
	var out: Array[AABB] = []
	var a := Vector2i(floori(gx(p.x - r) / CHUNK), floori(gz(p.z - r) / CHUNK))
	var b := Vector2i(floori(gx(p.x + r) / CHUNK), floori(gz(p.z + r) / CHUNK))
	for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1):
		var c: Variant = _chunks.get(Vector2i(x, z))
		if c == null or not c.near: continue
		var off: Vector3 = c.node.position
		var q := p - off
		for i in range(floori((q.x - r) / 4.0), floori((q.x + r) / 4.0) + 1):
			for j in range(floori((q.z - r) / 4.0), floori((q.z + r) / 4.0) + 1):
				for e: Array in c.cells.get(Vector2i(i, j), []):
					var it: Dictionary = e[0]
					if it.solid or it.has("floats") or it.size < 0.18: continue
					var f: Transform3D = it.xf[e[1]]
					if f.origin.distance_squared_to(q) > r * r: continue
					f.origin += off
					var box: AABB = f * it.look.box
					if box.end.y > p.y - 1.1 and box.position.y < p.y + 1.1:
						out.append(box)
	return out

## Trees within r metres: {at (scene position), r, perches, species}
func trees_near(p: Vector3, r: float) -> Array:
	var out := []
	var c0 := Vector2i(floori(gx(p.x - r) / CHUNK), floori(gz(p.z - r) / CHUNK))
	var c1 := Vector2i(floori(gx(p.x + r) / CHUNK), floori(gz(p.z + r) / CHUNK))
	for x in range(c0.x, c1.x + 1): for z in range(c0.y, c1.y + 1):
		var c: Variant = _chunks.get(Vector2i(x, z))
		if c == null: continue
		var o: Vector3 = c.node.position
		for t: Dictionary in c.solid:
			if Vector2(o.x + t.at.x - p.x, o.z + t.at.z - p.z).length() < r: out.append({"at": o + t.at, "r": t.r, "off": o, "perches": t.perches, "species": t.species, "shape": t.shape, "tree": t})
	return out

## Slides a round body along trunks instead of through them.
func push_out(p: Vector3, radius: float) -> Vector3:
	for t: Dictionary in trees_near(p, radius + 3.5):
		var d := Vector2(p.x - t.at.x, p.z - t.at.z)
		var need: float = radius + (_wide(t, atan2(d.y, d.x)) if p.y < t.at.y + 1.0 else t.r)
		if t.r > 0.03 and d.length() < need and p.y < t.at.y + 12.0:
			d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
			p.x = t.at.x + d.x * need
			p.z = t.at.z + d.y * need
	return p

## One step over the ground: round trunks, over wood no higher than climb, along or away from what is higher.
func walk(from: Vector3, to: Vector3, radius: float, climb: float) -> Vector3:
	var next := push_out(to, radius)
	var h := ground(from)
	if _top(next) <= h + climb: return next
	# the way that turns least and is free: it slides round the thing instead of stopping and starting
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	for k: float in [0.5, -0.5, 1.0, -1.0, 1.45, -1.45]:
		var q := push_out(from + way.rotated(Vector3.UP, k) * maxf(0.35, cos(k)) + Vector3(0, to.y - from.y, 0), radius)
		if _top(q) <= h + climb: return q
	return Vector3(from.x, next.y, from.z)

## How high you stand above the soil when you go over wood here: the highest thing under and just before you.
func over(p: Vector3, way: Vector3, reach: float) -> float:
	var most := 0.0
	for part: float in [-0.4, 0.0, 0.5, 1.0]:
		var q := p + way * reach * part
		var top := _top(q)
		if top > -INF: most = maxf(most, top - soil(p))
	return most

## Height of the feet after one step. Soil is followed exactly; wood is taken like a stair, without a jerk.
## at: height now. rate: how fast it moves up or down, from the last step. Returns [height, rate].
func tread(from: Vector3, at: float, to: Vector3, rate: float, way: Vector3, reach: float, depth: float, dt: float) -> Array:
	var lift := clampf(at - maxf(soil(from), -depth), -0.05, 6.0)
	var want := over(to, way, reach)
	var w := 13.0 if want > lift else 9.0
	# a spring that never swings past its goal, the same at any speed of the computer
	var x := lift - want
	var e := exp(-w * dt)
	var c := rate + w * x
	return [maxf(soil(to), -depth) + want + (x + c * dt) * e, (rate - w * c * dt) * e]

## Can a paw or a jaw go straight from a to b? Like clear_view, and fallen wood and roots stop it too.
func clear_way(a: Vector3, b: Vector3) -> bool:
	if not clear_view(a, b): return false
	var n := clampi(int(a.distance_to(b) / 0.15), 2, 40)
	for i in range(1, n):
		var q := a.lerp(b, float(i) / n)
		if _top(q) > q.y + 0.04 or soil(q) > q.y + 0.06: return false
	return true

## Can a sees b? Trunks and hills hide things.
func clear_view(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var flat := Vector2(d.x, d.z)
	var n := clampi(int(flat.length() / 3.0), 1, 14)
	for i in range(1, n):
		var q := a + d * (float(i) / n)
		if ground(q) > q.y + 0.05: return false
	var dir := flat.normalized()
	for t: Dictionary in trees_near((a + b) * 0.5, flat.length() * 0.5 + 1.0):
		if t.r < 0.12: continue
		var to := Vector2(t.at.x - a.x, t.at.z - a.z)
		var along := to.dot(dir)
		if along > 0.3 and along < flat.length() - 0.3 and absf(to.cross(dir)) < t.r * 0.85: return false
	return true
