class_name World
extends Node3D
## Streams the endless forest around the player. Chunks are computed on worker threads from the
## seed and thrown away behind you, then regrow exactly the same if you return.

const CHUNK := 24.0
const GRID := 30                 ## ground squares per chunk side (0.8 m)
const STEP := CHUNK / GRID
const BLEND := 90.0             ## metres over which neighbouring regions mix
const SHIFT := 4096.0            ## keep the player near the origin for precision

var land: Land
var library: PlantLibrary
var web: FoodWeb
var forest: Forest               ## decides which species live where, and how many
var quality := 1
var alone := Plain.page()         ## no helper threads: one square of forest per picture
var origin := Vector2i.ZERO      ## in SHIFT units
var _chunks: Dictionary = {}     ## Vector2i -> {node, lod}
var _busy: Dictionary = {}
var _done: Array = []
var _lock := Mutex.new()
var _ground := ShaderMaterial.new()
var _water: MeshInstance3D
var _patch := FastNoiseLite.new()

func setup(l: Land, w: FoodWeb, q: int, f: Forest) -> void:
	land = l
	web = w
	forest = f
	quality = q
	_patch.seed = l.seed_value + 77
	_patch.frequency = 0.045
	library = PlantLibrary.new(w, l.seed_value)
	_ground.shader = preload("res://world/ground.gdshader")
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

func radius() -> int: return ([4, 5, 7] if Plain.light() else [5, 7, 8])[quality]
func plant_factor() -> float: return [0.45, 0.8, 1.15][quality]

# world position <-> scene position
func gx(x: float) -> float: return x + origin.x * SHIFT
func gz(z: float) -> float: return z + origin.y * SHIFT

## Height of the ground that is drawn: the flat triangles, not the smooth formula behind them.
## Animals, plants and eyes all use this, so nothing floats and nobody looks from below.
func ground(p: Vector3) -> float:
	var x := gx(p.x) / STEP
	var z := gz(p.z) / STEP
	var i := floori(x)
	var j := floori(z)
	var c: Variant = _chunks.get(Vector2i(floori(float(i) / GRID), floori(float(j) / GRID)))
	if c != null and c.near: return _on_triangle(c.hs, posmod(i, GRID) + 1, posmod(j, GRID) + 1, x - i, z - j)
	var h := PackedFloat32Array([land.height(i * STEP, j * STEP), land.height((i + 1) * STEP, j * STEP), land.height(i * STEP, (j + 1) * STEP), land.height((i + 1) * STEP, (j + 1) * STEP)])
	return _between(h[0], h[1], h[2], h[3], x - i, z - j)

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
	return move

func focus(p: Vector3, wait := false) -> void:
	_water.position = Vector3(snappedf(p.x, 8.0), Land.WATER, snappedf(p.z, 8.0))
	var c := Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK))
	var R := radius()
	for k: Vector2i in _chunks.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > R + 1:
			_chunks[k].node.queue_free()
			_chunks.erase(k)
	var need := []
	for x in range(-R, R + 1): for z in range(-R, R + 1):
		var k := c + Vector2i(x, z)
		var ring := maxi(absi(x), absi(z))
		var near := ring <= 2
		if _busy.has(k): continue
		if not _chunks.has(k) or (near and not _chunks[k].near) or (ring <= 4 and not _chunks[k].full): need.append([ring, k, near])
	need.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n: Array in need:
		if _busy.size() >= (1 if alone else 6) and not wait: break
		_busy[n[1]] = -1
		var here := _places(n[1])
		if wait or alone: _job(n[1], n[2], n[0] <= 4, here)
		else: _busy[n[1]] = WorkerThreadPool.add_task(_job.bind(n[1], n[2], n[0] <= 4, here))
	_finish(1000 if wait else 1)

## Background jobs still read the land and the plants, so nothing may be freed before they end.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for task: int in _busy.values():
			if task >= 0: WorkerThreadPool.wait_for_task_completion(task)

func ready_around(p: Vector3) -> bool:
	return _chunks.has(Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK)))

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

func compute(k: Vector2i, near: bool, full: bool) -> Dictionary:
	return _compute(k, near, full, _places(k))

func _job(k: Vector2i, near: bool, full: bool, here: Dictionary) -> void:
	var out := _compute(k, near, full, here)
	_lock.lock()
	_done.append(out)
	_lock.unlock()

func _compute(k: Vector2i, near: bool, full: bool, here: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([land.seed_value, k.x, k.y, "plants"])
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	var out := {"k": k, "near": near, "full": full, "items": [], "solid": []}
	var n := GRID if near else 8
	var step := CHUNK / n
	# ground, with one extra ring for seamless normals
	var hs := PackedFloat32Array()
	hs.resize((n + 3) * (n + 3))
	for j in n + 3: for i in n + 3: hs[j * (n + 3) + i] = land.height(ox + (i - 1) * step, oz + (j - 1) * step)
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
	out["ground"] = arr
	out["hs"] = hs if near else PackedFloat32Array()
	_plant_trees(out, rng, ox, oz, here)
	rng.seed = hash([land.seed_value, k.x, k.y, "floor"])
	if near: _plant_floor(out, rng, ox, oz, here)
	return out

## own: age, damage, phase, tint
func _put(buf: Dictionary, key: Variant, species: String, parts: Array, reach: float, shadow: bool, p: Vector3, b: Basis, own: Color) -> void:
	if not buf.has(key): buf[key] = {"species": species, "parts": parts, "reach": reach, "shadow": shadow, "xf": [], "own": PackedColorArray()}
	buf[key].xf.append(Transform3D(b, p))
	buf[key].own.append(own)

## Region borders are blurred, so species fade into each other as you walk.
func _place_at(rng: RandomNumberGenerator, here: Dictionary, x: float, z: float) -> Dictionary:
	var key := Forest.key_at(Vector2(x + rng.randf_range(-BLEND, BLEND), z + rng.randf_range(-BLEND, BLEND)))
	return here.get(key, here.values()[0])

func _choose(rng: RandomNumberGenerator, mix: Dictionary) -> String:
	var r := rng.randf()
	var id := ""
	for k: String in mix:
		id = k
		r -= mix[k]
		if r <= 0.0: break
	return id

func _plant_trees(out: Dictionary, rng: RandomNumberGenerator, ox: float, oz: float, here: Dictionary) -> void:
	var buf := {}
	var full: bool = out.full
	#                       group, spacing m, chance, young, species side by side
	for layer: Array in [["canopy", 6.0, 0.62, false, 5], ["treefruit", 8.0, 0.30, false, 3], ["canopy", 3.0, 0.36, true, 4], ["treefruit", 6.0, 0.22, true, 3]]:
		var cell: float = layer[1]
		if not full and layer[3]: continue
		var few := []
		for i in (layer[4] if full else 2): few.append(_choose(rng, _place_at(rng, here, ox + CHUNK * 0.5, oz + CHUNK * 0.5).mix[layer[0]]))
		for i in int(CHUNK / cell): for j in int(CHUNK / cell):
			if rng.randf() > layer[2]: continue
			var x := (i + rng.randf()) * cell
			var z := (j + rng.randf()) * cell
			var h := land.height(ox + x, oz + z)
			var open := land.clearing(ox + x, oz + z)
			if h < 0.12 or rng.randf() < open * 1.2: continue
			var id: String = few[rng.randi() % few.size()]
			var l: Dictionary = library.looks[id]
			var young: bool = layer[3]
			var s := rng.randf_range(l.scale.x, l.scale.y)
			var parts: Array = l.variants[0]
			var radius: float = l.radius
			if young:
				if l.palm: s *= rng.randf_range(0.18, 0.5)
				else: parts = l.young; radius = l.young_radius
			var b := Basis.from_euler(Vector3(rng.randfn(0, 0.03), rng.randf() * TAU, rng.randfn(0, 0.03))).scaled(Vector3(s * rng.randf_range(0.85, 1.15), s, s * rng.randf_range(0.85, 1.15)))
			var own := Color(rng.randf() * rng.randf(), rng.randf(), rng.randf(), rng.randf())
			var at := Vector3(x, h, z)
			_put(buf, [id, young and not l.palm, 0], id, [parts[0]], 0.0, true, at, b, own)
			_put(buf, [id, young and not l.palm, 1], id, [parts[1]], 0.0, true, at, b, Color(own.r * 0.35, own.g, own.b, own.a))
			var stands := []
			if full:
				for q: Vector3 in (l.young_perches if young and not l.palm else l.perches):
					var hh := maxf(q.y, 0.0)   # the trunk shader bends each tree; perches bend with it
					var ph := own.b * 91.0
					stands.append(at + b * (q + Vector3(sin(hh * 0.21 + ph) - sin(ph), 0, cos(hh * 0.17 + ph * 1.3) - cos(ph * 1.3)) * 0.35 * own.g))
			out.solid.append({"at": at, "r": radius * s * (1.15 if l.buttress > 0.2 else 1.0), "perches": stands, "species": id})
			if out.near and not young and not l.palm and l.height > 14.0:
				for e in rng.randi_range(0, 5):  # orchids, bromeliads and climbing leaves live on trees
					var group := "flowers" if rng.randf() < 0.6 else "leaves"
					var pid := _choose(rng, _place_at(rng, here, ox + x, oz + z).mix[group])
					var pl: Dictionary = library.looks[pid]
					if group == "flowers" and not pl.on_trees: continue
					if group == "leaves" and pl.scale.y > 2.6: continue
					var a := rng.randf() * TAU
					var on := at + Vector3(cos(a) * radius * s * 0.85, rng.randf_range(1.0, 9.0), sin(a) * radius * s * 0.85)
					var vi: int = rng.randi() % pl.variants.size()
					var eb := Basis(Vector3(-sin(a), 0, cos(a)), -0.7).scaled(Vector3.ONE * rng.randf_range(0.6, 1.2))
					_put(buf, [pid, vi, "on tree"], pid, pl.variants[vi], 50.0, false, on, eb, Color(rng.randf() * 0.4, rng.randf() * 0.5, rng.randf(), rng.randf()))
	out.items.append_array(buf.values())

func _plant_floor(out: Dictionary, rng: RandomNumberGenerator, ox: float, oz: float, here: Dictionary) -> void:
	var buf := {}
	for group: String in PlantLibrary.GROUND:
		var g: Array = PlantLibrary.GROUND[group]
		for i in int(g[0] * CHUNK * CHUNK * (plant_factor() if g[0] > 0.3 else 1.0)):
			var x := rng.randf() * CHUNK
			var z := rng.randf() * CHUNK
			var place := _place_at(rng, here, ox + x, oz + z)
			if rng.randf() > place.full[group] / 1.4: continue  # a forest eaten bare looks bare
			var id := _choose(rng, place.mix[group])
			if id == "": continue
			var l: Dictionary = library.looks[id]
			if l.on_trees and rng.randf() > 0.1: continue
			if rng.randf() > l.get("thin", 1.0): continue
			_grow(buf, rng, id, l, g[1], ox, oz, x, z, group == "waterplants", out.hs)
	for l: Dictionary in library.litter:
		var place := _place_at(rng, here, ox, oz)
		if l.has("needs") and place.full[l.needs] < 0.05: continue
		var tries: float = l.density * CHUNK * CHUNK
		for i in int(tries) + (1 if rng.randf() < fposmod(tries, 1.0) else 0):
			_grow(buf, rng, "", l, l.reach, ox, oz, rng.randf() * CHUNK, rng.randf() * CHUNK, false, out.hs)
	out.items.append_array(buf.values())

func _grow(buf: Dictionary, rng: RandomNumberGenerator, id: String, l: Dictionary, reach: float, ox: float, oz: float, x: float, z: float, afloat: bool, hs: PackedFloat32Array) -> void:
	var wx := ox + x
	var wz := oz + z
	# each species has its own patches, so the mix changes as you walk
	var p := smoothstep(-0.25, 0.35, _patch.get_noise_3d(wx, wz, l.noise))
	if rng.randf() > lerpf(1.0, p * p, l.patchy): return
	var h := _on_triangle(hs, int(x / STEP) + 1, int(z / STEP) + 1, fmod(x, STEP) / STEP, fmod(z, STEP) / STEP)
	if afloat:
		if h > -0.12 or h < -1.7: return
		h = Land.WATER
	else:
		if h < 0.06: return
		var open := land.clearing(wx, wz)
		var like: float = l.likes.z * open + (1.0 - open) * lerpf(l.likes.x, l.likes.y, land.flooded(wx, wz))
		if l.bank: like = 1.4 * (1.0 - smoothstep(0.3, 1.3, h))
		if rng.randf() > like: return
	var s := lerpf(l.scale.x, l.scale.y, pow(rng.randf(), 1.6))
	var b := Basis.from_euler(Vector3(rng.randfn(0, l.tilt), rng.randf() * TAU, rng.randfn(0, l.tilt))).scaled(Vector3(s * rng.randf_range(0.85, 1.15), s * rng.randf_range(0.85, 1.15), s))
	var age: float = l.age if l.age > 0.0 else pow(rng.randf(), 3.0)
	var vi: int = rng.randi() % l.variants.size()
	_put(buf, [id if id != "" else l.noise, vi, l.density if l.has("density") else 0.0], id, l.variants[vi], reach, reach > 28.0, Vector3(x, h - l.sink * s, z), b, Color(age, rng.randf() * rng.randf(), rng.randf(), rng.randf()))

# ------------------------------------------------------------------ main thread

func _finish(limit: int) -> void:
	for i in limit:
		_lock.lock()
		var out: Variant = _done.pop_front() if not _done.is_empty() else null
		_lock.unlock()
		if out == null: return
		_build(out)

func _build(out: Dictionary) -> void:
	var task: int = _busy.get(out.k, -1)
	if task >= 0: WorkerThreadPool.wait_for_task_completion(task)
	_busy.erase(out.k)
	var node := Node3D.new()
	node.position = Vector3(out.k.x * CHUNK - origin.x * SHIFT, 0, out.k.y * CHUNK - origin.y * SHIFT)
	var gm := ArrayMesh.new()
	gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.ground)
	var g := MeshInstance3D.new()
	g.mesh = gm
	g.material_override = _ground
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(g)
	for it: Dictionary in out.items:
		for part: Array in it.parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.use_colors = Plain.light()   # there, a missing colour would paint every plant black
			mm.mesh = part[0]
			mm.instance_count = it.xf.size()
			for i in it.xf.size():
				mm.set_instance_transform(i, it.xf[i] * Transform3D(part[2], Vector3.ZERO))
				mm.set_instance_custom_data(i, it.own[i])
				if mm.use_colors: mm.set_instance_color(i, Color.WHITE)
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = part[1]
			if not it.shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if it.reach > 0.0:
				mi.visibility_range_end = it.reach * [0.7, 1.0, 1.25][quality] + CHUNK * 0.5
				mi.visibility_range_end_margin = 4.0
			node.add_child(mi)
	if _chunks.has(out.k): _chunks[out.k].node.queue_free()
	_chunks[out.k] = {"node": node, "near": out.near, "full": out.full, "solid": out.solid, "hs": out.hs}
	add_child(node)

# ------------------------------------------------------------------ asked by the animals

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
			if Vector2(o.x + t.at.x - p.x, o.z + t.at.z - p.z).length() < r: out.append({"at": o + t.at, "r": t.r, "off": o, "perches": t.perches, "species": t.species})
	return out

## Slides a round body along trunks instead of through them.
func push_out(p: Vector3, radius: float) -> Vector3:
	for t: Dictionary in trees_near(p, radius + 3.0):
		var d := Vector2(p.x - t.at.x, p.z - t.at.z)
		var need: float = radius + t.r
		if t.r > 0.03 and d.length() < need and p.y < t.at.y + 12.0:
			d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
			p.x = t.at.x + d.x * need
			p.z = t.at.z + d.y * need
	return p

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
