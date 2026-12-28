class_name World
extends Node3D
## Streams the endless forest around the player. Chunks are computed on worker threads from the
## seed and thrown away behind you, then regrow exactly the same if you return.

const CHUNK := 24.0
const GRID := 30                 ## ground squares per chunk side (0.8 m)
const SHIFT := 4096.0            ## keep the player near the origin for precision

var land: Land
var library: PlantLibrary
var quality := 1
var origin := Vector2i.ZERO      ## in SHIFT units
var _chunks: Dictionary = {}     ## Vector2i -> {node, lod}
var _busy: Dictionary = {}
var _done: Array = []
var _lock := Mutex.new()
var _ground := ShaderMaterial.new()
var _water: MeshInstance3D
var _patch := FastNoiseLite.new()

func setup(l: Land, q: int) -> void:
	land = l
	quality = q
	_patch.seed = l.seed_value + 77
	_patch.frequency = 0.045
	library = PlantLibrary.new(l.seed_value)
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

func radius() -> int: return [5, 7, 8][quality]
func plant_factor() -> float: return [0.45, 0.8, 1.15][quality]

# world position <-> scene position
func gx(x: float) -> float: return x + origin.x * SHIFT
func gz(z: float) -> float: return z + origin.y * SHIFT
func ground(p: Vector3) -> float: return land.height(gx(p.x), gz(p.z))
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
		if _busy.size() >= 6 and not wait: break
		_busy[n[1]] = true
		if wait: _compute(n[1], n[2], n[0] <= 4)
		else: WorkerThreadPool.add_task(_compute.bind(n[1], n[2], n[0] <= 4))
	_finish(1000 if wait else 1)

func ready_around(p: Vector3) -> bool:
	return _chunks.has(Vector2i(floori(gx(p.x) / CHUNK), floori(gz(p.z) / CHUNK)))

func chunk_count() -> int: return _chunks.size()

# ------------------------------------------------------------------ worker thread

func _compute(k: Vector2i, near: bool, full: bool) -> void:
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
	if near:
		var f := PackedVector3Array()
		for i in n * n * 6: f.append(v[ix[i]])
		out["faces"] = f
	_plant_trees(out, rng, ox, oz)
	rng.seed = hash([land.seed_value, k.x, k.y, "floor"])
	if near: _plant_floor(out, rng, ox, oz)
	_lock.lock()
	_done.append(out)
	_lock.unlock()

## own: age, damage, phase, tint
func _put(buf: Dictionary, key: Variant, parts: Array, reach: float, shadow: bool, p: Vector3, b: Basis, own: Color) -> void:
	if not buf.has(key): buf[key] = {"parts": parts, "reach": reach, "shadow": shadow, "xf": [], "own": PackedColorArray()}
	buf[key].xf.append(Transform3D(b, p))
	buf[key].own.append(own)

func _plant_trees(out: Dictionary, rng: RandomNumberGenerator, ox: float, oz: float) -> void:
	var buf := {}
	var epi: Array = [library.kinds[0], library.kinds[2]]
	var some := func(all: Array, k: int) -> Array:  # each place has its own mix of trees
		var pick := []
		for i in k: pick.append(all[rng.randi() % all.size()])
		return pick
	var full: bool = out.full
	for layer: Array in [[library.trees, 6.0, 0.72], [library.saplings, 3.0, 0.42], [library.palms, 4.0, 0.22]]:
		var cell: float = layer[1]
		if not full and layer[0] == library.palms: continue
		var mix: Array = some.call(layer[0], (4 if layer[0] == library.trees else 3) if full else (2 if layer[0] == library.trees else 1))
		for i in int(CHUNK / cell): for j in int(CHUNK / cell):
			if rng.randf() > layer[2]: continue
			var x := (i + rng.randf()) * cell
			var z := (j + rng.randf()) * cell
			var h := land.height(ox + x, oz + z)
			var open := land.clearing(ox + x, oz + z)
			if h < 0.12 or rng.randf() < open * 1.2: continue
			var t: Dictionary = mix[rng.randi() % mix.size()]
			var s := rng.randf_range(0.72, 1.3)
			var b := Basis.from_euler(Vector3(rng.randfn(0, 0.03), rng.randf() * TAU, rng.randfn(0, 0.03))).scaled(Vector3(s * rng.randf_range(0.85, 1.15), s, s * rng.randf_range(0.85, 1.15)))
			var own := Color(rng.randf() * rng.randf(), rng.randf(), rng.randf(), rng.randf())
			_put(buf, t.trunk, [t.parts[0]], 0.0, true, Vector3(x, h, z), b, own)
			_put(buf, t.crown, [t.parts[1]], 0.0, true, Vector3(x, h, z), b, Color(own.r * 0.35, own.g, own.b, own.a))
			if t.radius * s > 0.045: out.solid.append([Vector3(x, h, z), t.radius * s * (1.15 if t.buttress > 0.2 else 1.0)])
			if out.near and t.height > 15.0:
				for e in rng.randi_range(0, 4):  # plants that live on trees
					var kind: Dictionary = epi[rng.randi() % 2]
					var a := rng.randf() * TAU
					var up := rng.randf_range(1.2, 9.0)
					var at := Vector3(x + cos(a) * t.radius * s * 0.85, h + up, z + sin(a) * t.radius * s * 0.85)
					var vi: int = rng.randi() % kind.variants.size()
					var eb := Basis(Vector3(-sin(a), 0, cos(a)), -0.7).rotated(Vector3.UP, 0.0).scaled(Vector3.ONE * rng.randf_range(0.6, 1.3))
					_put(buf, [kind, vi, "epi"], kind.variants[vi], 50.0, false, at, eb, Color(rng.randf() * 0.4, rng.randf() * 0.5, rng.randf(), rng.randf()))
	out.items.append_array(buf.values())

func _plant_floor(out: Dictionary, rng: RandomNumberGenerator, ox: float, oz: float) -> void:
	var buf := {}
	var idx := 0
	for kind: Dictionary in library.kinds:
		idx += 1
		var tries: float = kind.density * CHUNK * CHUNK * plant_factor() * 1.6
		if tries < 6.0: tries = kind.density * CHUNK * CHUNK
		var count := int(tries) + (1 if rng.randf() < fposmod(tries, 1.0) else 0)
		for i in count:
			var x := rng.randf() * CHUNK
			var z := rng.randf() * CHUNK
			var wx := ox + x
			var wz := oz + z
			# each kind has its own patches, so the mix changes as you walk
			var p := smoothstep(-0.25, 0.35, _patch.get_noise_3d(wx, wz, idx * 61.0))
			if rng.randf() > lerpf(1.0, p, kind.patchy): continue
			var h := land.height(wx, wz)
			if h < 0.06: continue
			var open := land.clearing(wx, wz)
			var wet := land.flooded(wx, wz)
			var like: float = kind.likes.z * open + (1.0 - open) * lerpf(kind.likes.x, kind.likes.y, wet)
			if rng.randf() > like: continue
			var s := lerpf(kind.scale.x, kind.scale.y, pow(rng.randf(), 1.6))
			var b := Basis.from_euler(Vector3(rng.randfn(0, kind.tilt), rng.randf() * TAU, rng.randfn(0, kind.tilt))).scaled(Vector3(s * rng.randf_range(0.85, 1.15), s * rng.randf_range(0.85, 1.15), s))
			var age: float = kind.age if kind.age > 0.0 else pow(rng.randf(), 3.0)
			var vi: int = rng.randi() % kind.variants.size()
			_put(buf, [idx, vi], kind.variants[vi], kind.reach, kind.reach > 28.0, Vector3(x, h - kind.sink * s, z), b, Color(age, rng.randf() * rng.randf(), rng.randf(), rng.randf()))
	out.items.append_array(buf.values())

# ------------------------------------------------------------------ main thread

func _finish(limit: int) -> void:
	for i in limit:
		_lock.lock()
		var out: Variant = _done.pop_front() if not _done.is_empty() else null
		_lock.unlock()
		if out == null: return
		_build(out)

func _build(out: Dictionary) -> void:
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
			mm.mesh = part[0]
			mm.instance_count = it.xf.size()
			for i in it.xf.size():
				mm.set_instance_transform(i, it.xf[i] * Transform3D(part[2], Vector3.ZERO))
				mm.set_instance_custom_data(i, it.own[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = part[1]
			if not it.shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if it.reach > 0.0:
				mi.visibility_range_end = it.reach * [0.7, 1.0, 1.25][quality] + CHUNK * 0.5
				mi.visibility_range_end_margin = 4.0
			node.add_child(mi)
	if out.near:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(out.faces)
		cs.shape = sh
		body.add_child(cs)
		for s: Array in out.solid:
			var c := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = s[1]
			cy.height = 8.0
			c.shape = cy
			c.position = s[0] + Vector3(0, 3.5, 0)
			body.add_child(c)
		node.add_child(body)
	if _chunks.has(out.k): _chunks[out.k].node.queue_free()
	_chunks[out.k] = {"node": node, "near": out.near, "full": out.full}
	add_child(node)
