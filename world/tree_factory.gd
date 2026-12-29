class_name TreeFactory
extends RefCounted
## Grows tree, palm, vine and small-life meshes from the world seed, so every world has its own
## trees. The shaders then bend and colour each standing tree differently.

var rng := RandomNumberGenerator.new()
var detail := 1.0        ## below 1: the same plant drawn with fewer pieces, for far away
var _noise := FastNoiseLite.new()

func _init(s: int) -> void:
	rng.seed = hash([s, "trees"])
	_noise.seed = s
	_noise.frequency = 0.9

func _commit(st: SurfaceTool, smooth := true) -> ArrayMesh:
	if smooth: st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _tube(st: SurfaceTool, base: int, pts: Array, radii: Array, sides: int, vscale := 0.5) -> int:
	var along := 0.0
	var side := Vector3.RIGHT
	for j in pts.size():
		var fwd: Vector3 = (pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
		side = (side - fwd * side.dot(fwd)).normalized()
		if side.length() < 0.5: side = fwd.cross(Vector3.FORWARD).normalized()
		var up := fwd.cross(side)
		if j > 0: along += pts[j].distance_to(pts[j - 1])
		for i in sides + 1:
			var a := TAU * i / sides
			st.set_uv(Vector2(float(i) / sides * maxf(1.0, roundf(radii[j] * 5.0)), along * vscale))
			st.add_vertex(pts[j] + (side * cos(a) + up * sin(a)) * radii[j])
	for j in pts.size() - 1:
		for i in sides:
			var q := base + j * (sides + 1) + i
			for k: int in [q, q + sides + 1, q + 1, q + 1, q + sides + 1, q + sides + 2]: st.add_index(k)
	return base + pts.size() * (sides + 1)

## A tree grown the way trees grow: trunk, limbs, branches, and leafy twigs of true size on the branches.
## k: r, H, butt, spread, clear (bare part of the trunk), leaf (row of the twig picture), cols, flat, bloom, tint, bloom_tint, twig (m)
## Returns three versions of the same tree, finest first: levels[i] = {trunk, crown} as mesh arrays.
func tree(k: Dictionary) -> Dictionary:
	var r: float = k.r; var H: float = k.H; var spread: float = k.spread; var butt: float = k.get("butt", 0.0)
	var ph := rng.randf() * TAU
	var fins := rng.randi_range(4, 7)
	var fin_len := []
	for i in fins: fin_len.append(rng.randf_range(0.45, 1.3))
	var limbs := []; var twigs := []; var perches := []
	var n := clampi(int(3.0 + spread * 0.9 + H * 0.06), 4, 11)
	var turn := rng.randf() * TAU
	var clear: float = k.get("clear", 0.55)
	for i in n:
		var u := (i + rng.randf_range(0.2, 0.8)) / n
		var y := H * lerpf(clear, 0.95, u)
		turn += 2.4 + rng.randf_range(-0.35, 0.35)
		var out := _around(turn, 0)
		var lift := lerpf(0.30, 1.15, u) * (0.45 if k.get("flat", false) else 1.0) + rng.randf_range(-0.12, 0.12)
		var L := spread * (lerpf(0.75, 1.05, u) if k.get("flat", false) else lerpf(1.05, 0.62, u)) * rng.randf_range(0.8, 1.15)
		var from := Vector3(0, y, 0)
		var r0 := _girth(r, y / H) * 0.52
		var pts := []; var rad := []
		var side := Vector3(-out.z, 0, out.x) * rng.randf_range(-0.22, 0.22)
		var crook := rng.randf() * TAU
		for j in 7:
			var t := j / 6.0
			var wind := (_around(crook + j * 1.9, 0.6) - Vector3(0, 0.3, 0)) * L * 0.022 * sin(t * PI)       # no limb grows straight
			pts.append(wind + from + (out + Vector3(0, lift, 0) * (1.0 - 0.35 * t)).normalized() * L * t + side * L * sin(t * PI) + Vector3(0, -0.05 * L * t * t, 0))
			rad.append(maxf(r0 * (pow(1.0 - 0.9 * t, 0.8) + (0.55 if j == 0 else 0.0)), 0.006))       # and it swells where it leaves the trunk
		limbs.append([pts, rad])
		perches.append(pts[3] + Vector3(0, rad[3], 0))
		var m := clampi(int(2.0 + L * 0.8), 2, 6)
		for q in m:
			var t := lerpf(0.32, 0.92, (q + rng.randf()) / m)
			var at := _along(pts, t)
			var dir := (_along(pts, minf(t + 0.1, 1.0)) - at).normalized()
			var way := dir.rotated(Vector3.UP, (1.0 if q % 2 == 0 else -1.0) * rng.randf_range(0.5, 1.05)) + Vector3(0, rng.randf_range(-0.05, 0.5), 0)
			var l := L * lerpf(0.55, 0.28, t) * rng.randf_range(0.8, 1.2)
			var sub := [at, at + way.normalized() * l * 0.55 + Vector3(0, 0.05 * l, 0), at + way.normalized() * l]
			var w := maxf(rad[1] * (1.0 - t) * 0.6, 0.008)
			limbs.append([sub, [w, w * 0.6, 0.004]])
			twigs.append([sub, way.normalized()])
		twigs.append([[pts[4], pts[5], pts[6]], (pts[6] - pts[4]).normalized()])
	twigs.append([[Vector3(0, H * 0.93, 0), Vector3(0, H * 0.97, 0), Vector3(0, H, 0)], Vector3.UP])
	# leafy twigs along the branches
	var size: float = k.get("twig", 1.35)
	var want := clampf(13.0 * pow(spread, 1.75), 34.0, 430.0) * 1.4 * pow(1.35 / size, 0.9)       # small twigs, more of them
	var each := maxi(2, ceili(want / twigs.size()))
	var mid := Vector3(0, H * lerpf(clear, 1.0, 0.45), 0)
	var cards := []
	for b: Array in twigs: for i in each:
		var t := 1.0 if i == 0 else rng.randf_range(0.25, 1.0)
		var d := ((b[1] as Vector3) * (1.3 if i == 0 else 0.7) + _around(rng.randf() * TAU, 0) * 0.75 + Vector3(0, rng.randf_range(-0.35, 0.40), 0)).normalized()
		var face := (Vector3.UP + _around(rng.randf() * TAU, 0) * rng.randf_range(0.1, 0.65)).normalized()
		var bloom: bool = rng.randf() < float(k.get("bloom", 0.0))
		cards.append([_along(b[0], t), d, face, size * rng.randf_range(0.7, 1.2), (k.cols as Array)[rng.randi() % k.cols.size()], bloom, rng.randf_range(0.82, 1.14)])
	var rings := _rings(k, ph, fins, fin_len, 40 if butt > 0.2 else (18 if r > 0.12 else 9), 26 if butt > 0.2 else 14)
	var out := {"levels": [], "rings": rings, "radius": r, "height": H, "perches": perches}
	for level in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var g: Dictionary = rings if level == 0 else _rings(k, ph, fins, fin_len, [0, 18 if butt > 0.2 else 8, 6][level], [0, 9, 5][level])
		var count := _skin(st, g, r)
		for l: Array in limbs:
			if level == 2 and l[0].size() == 3: continue
			var pts: Array = l[0]; var rad: Array = l[1]
			if level > 0 and pts.size() == 7: pts = [pts[0], pts[3], pts[6]]; rad = [rad[0], rad[3], rad[6]]
			elif level > 0: pts = [pts[0], pts[2]]; rad = [rad[0], rad[2]]
			count = _tube(st, count, pts, rad, [8 if l[0].size() == 7 else 5, 4, 3][level])
		st.generate_normals()
		out.levels.append({"trunk": st.commit_to_arrays(), "crown": _bear(k, _leaves(k, cards, mid, level), rings, twigs, level)})
	return out

## Ripe fruit on the twigs, or on the trunk itself as cacao has it. It uses a plain grey spot of the leaf picture.
func _bear(k: Dictionary, crown: Array, rings: Dictionary, twigs: Array, level: int) -> Array:
	if not k.has("fruit") or level == 2: return crown
	var fruit: Array = k.fruit
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var was := rng.state
	for i in int(fruit[2]) / (level * 2 + 1):
		var at: Vector3
		var size: float = float(fruit[1]) * (1.0 + 0.5 * level)
		if fruit[3] == "trunk":
			var j := 1
			var y := 0.5 + 0.23 * i
			while j < rings.y.size() - 2 and rings.y[j + 1] < y: j += 1
			var turn := (i * 7) % int(rings.n)
			var a := TAU * turn / float(rings.n)
			at = Vector3(cos(a), 0, sin(a)) * (float(rings.r[j * int(rings.n) + turn]) + size * 0.8) + Vector3(0, y, 0)
		else:
			var b: Array = twigs[(i * 5) % twigs.size()]
			at = _along(b[0], rng.randf_range(0.45, 1.0)) + _around(rng.randf() * TAU, 0) * 0.12 - Vector3(0, size * 1.2 + rng.randf() * 0.12, 0)
		_berry(st, at, size, (fruit[0] as Color) * rng.randf_range(0.85, 1.15), Vector2(1808.0 / 2048.0, 1888.0 / 2048.0), 1.7 if fruit[3] == "trunk" else 1.1)
	rng.state = was
	st.index()
	var add := st.commit_to_arrays()
	var from: int = crown[Mesh.ARRAY_VERTEX].size()
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var both: Variant = crown[what]
		both.append_array(add[what])
		crown[what] = both
	var ix: PackedInt32Array = crown[Mesh.ARRAY_INDEX]
	for i: int in add[Mesh.ARRAY_INDEX]: ix.append(i + from)
	crown[Mesh.ARRAY_INDEX] = ix
	return crown

func _girth(r: float, t: float) -> float: return maxf(r * (1.0 - 0.80 * pow(clampf(t, 0.0, 1.0), 1.25)), 0.012)

func _along(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)

## The trunk as rings: {n: corners in a ring, y: heights, r: radii}. It goes deep into the soil, for slopes.
func _rings(k: Dictionary, ph: float, fins: int, fin_len: Array, N: int, R: int) -> Dictionary:
	var r: float = k.r; var H: float = k.H; var butt: float = k.get("butt", 0.0)
	var ys := PackedFloat32Array(); var rs := PackedFloat32Array()
	for j in R + 2:
		var y := -0.7 - butt * 0.6 if j == 0 else pow(float(j - 1) / R, 1.7) * (H + 0.3) - 0.3
		ys.append(y)
		for i in N:
			var a := TAU * i / N
			var w := (a + ph) / TAU * fins
			var fin := pow(absf(cos((w - roundf(w)) * PI)), 9.0) * float(fin_len[posmod(int(roundf(w)), fins)])
			var rr := _girth(r, y / H) + fin * butt * exp(-maxf(y, 0.0) / (0.5 + butt * 0.6))
			rs.append(rr + _noise.get_noise_3d(cos(a) + ph, y * 0.6, sin(a)) * _girth(r, y / H) * 0.22)
	return {"n": N, "y": ys, "r": rs}

func _skin(st: SurfaceTool, g: Dictionary, r: float) -> int:
	var N: int = g.n; var R: int = g.y.size() - 1
	# the bark goes round by the real way over the fins, so it is nowhere stretched
	var turns := 1.0
	var way := []
	for j in R + 1:
		var sum := PackedFloat32Array([0.0])
		for i in N:
			var p := Vector2.RIGHT.rotated(TAU * i / N) * float(g.r[j * N + i]); var q := Vector2.RIGHT.rotated(TAU * (i + 1) / N) * float(g.r[j * N + (i + 1) % N])
			sum.append(sum[-1] + p.distance_to(q))
		way.append(sum)
		if g.y[j] < 1.4: turns = maxf(1.0, roundf(sum[-1] / 1.7))
	for j in R + 1: for i in N + 1:
		var a := TAU * i / N
		var rr: float = g.r[j * N + i % N]
		st.set_uv(Vector2(way[j][i] / way[j][-1] * turns, g.y[j] * 0.5))
		st.add_vertex(Vector3(cos(a) * rr, g.y[j], sin(a) * rr))
	for j in R: for i in N:
		var q := j * (N + 1) + i
		for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]: st.add_index(k)
	return (R + 1) * (N + 1)

## Twigs become small bent sheets with the twig's picture, base on the branch. Far trees get fewer, larger ones.
func _leaves(k: Dictionary, cards: Array, mid: Vector3, level: int) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	var skip: int = [1, 3, 8][level]
	var grow: float = [1.0, 1.5, 2.5][level]
	for i in range(0, cards.size(), skip):
		var q: Array = cards[i]
		var len: float = q[3] * grow
		var d: Vector3 = q[1]
		var side := d.cross(q[2]).normalized()
		var up := side.cross(d).normalized()
		if up.y < 0.0: up = -up
		var row: int = 3 if q[5] else k.leaf
		var col: int = 2 + i % 2 if q[5] else q[4]
		var tint: Color = (k.bloom_tint if q[5] else k.tint) * float(q[6]) * 0.5
		tint.a = 1.0
		var b := v.size()
		var puff: Vector3 = ((q[0] - mid).normalized() * 0.55 + up * 0.75).normalized()
		var across: Array = [-0.5, 0.0, 0.5] if level == 0 else [-0.5, 0.5]
		for t: float in [0.0, 1.0]: for s: float in across:
			v.append(q[0] + d * len * t + side * len * s + up * len * (0.13 * (0.5 - absf(s) * 2.0 if level == 0 else 0.0)) - Vector3(0, 0.16 * len * t * t, 0))
			n.append((puff + side * s * 0.7 + d * (t - 0.5) * 0.4).normalized())
			c.append(tint)
			uv.append(Vector2((col + 0.5 + s * 0.99) * 0.25, (row + 0.995 - t * 0.99) * 0.25))
		var w := across.size()
		for s in w - 1:
			for z: int in [b + s, b + s + w, b + s + 1, b + s + 1, b + s + w, b + s + w + 1]: ix.append(z)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	return a

## Palms such as acai: thin ringed trunk and long feather leaves.
func palm(H: float, r: float, fan := false, stilt := false, green := Color(0.1, 0.2, 0.04), fruit := []) -> Dictionary:
	var out := {"levels": [], "rings": {}, "radius": r, "height": H}
	var fronds := rng.randi_range(9, 13)
	var from := rng.state
	for level in 3:
		rng.state = from
		detail = [1.0, 0.45, 0.3][level]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []; var rad := []
		var R: int = [22, 9, 5][level]
		for j in R:
			var y := H * j / (R - 1.0)
			pts.append(Vector3(sin(y * 0.3) * 0.12, y - 0.4, cos(y * 0.23) * 0.12))
			rad.append(r * (1.25 - 0.4 * j / (R - 1.0)) * (1.0 + 0.07 * (j % 2 if level == 0 else 0)))
		var count := _tube(st, 0, pts, rad, [10, 7, 5][level])
		for i in (11 if stilt else 0):  # a walking palm stands on a cone of roots
			var d := _around(i * TAU / 11 + rng.randf_range(-0.2, 0.2), 0)
			var y := rng.randf_range(0.7, 1.7)
			if level < 2: count = _tube(st, count, [Vector3(0, y, 0), d * 0.25 + Vector3(0, y * 0.6, 0), d * 0.5 + Vector3(0, -0.45, 0)], [0.04, 0.03, 0.022], 6 if level == 0 else 3)
		st.generate_normals()
		var lf := SurfaceTool.new()
		lf.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in fronds:
			var a := TAU * f / fronds + rng.randf_range(-0.25, 0.25)
			var L := rng.randf_range(1.8, 3.0) * clampf(H / 7.0, 0.45, 1.3)
			var lift := rng.randf_range(-0.2, 1.4) if fan else rng.randf_range(0.2, 1.15)
			var next := rng.randi()
			if fan: _fan(lf, pts[-1], a, L, lift, green)
			else: frond(lf, pts[-1], a, L, lift, green)
			rng.seed = next
		for f in (0 if fruit.is_empty() else 3):       # ripe bunches hang under the crown
			var a := f * 2.1 + 0.5
			var hang: Vector3 = pts[-1] + Vector3(cos(a), 0, sin(a)) * (r * 1.1 + 0.05)
			for i in [84, 26, 7][level]:
				var t := rng.randf()
				var out_ := _around(rng.randf() * TAU, 0) * (0.03 + 0.12 * sin(pow(t, 0.7) * PI))       # strings of berries, full in the middle
				_berry(lf, hang + out_ + Vector3(cos(a), 0, sin(a)) * 0.14 * sin(t * 2.0) - Vector3(0, 0.05 + t * 0.62, 0), float(fruit[1]) * [1.0, 1.6, 3.0][level], (fruit[0] as Color) * rng.randf_range(0.8, 1.2), Vector2(0.25, 0.25))
		lf.index()
		out.levels.append({"trunk": st.commit_to_arrays(), "crown": lf.commit_to_arrays()})
		out["perches"] = [pts[-1] + Vector3(0, 0.1, 0)]
	detail = 1.0
	return out

## One fruit. Those larger than a berry are round, or long with ribs like a cacao pod.
func _berry(st: SurfaceTool, at: Vector3, r: float, c: Color, uv: Vector2, long := 1.15) -> void:
	c.a = 1.0
	var R := 5 if r > 0.019 and detail >= 1.0 else 2
	var N := 9 if R > 2 else 6
	var p := func(i: int, j: int) -> Vector3:
		var h := PI * i / R; var a := TAU * j / N
		var w := sin(h) * (0.62 + 0.08 * (j % 2) if long > 1.5 else 1.0)
		return Vector3(cos(a) * w, cos(h) * long, sin(a) * w)
	for i in R: for j in N:
		var q := [p.call(i, j), p.call(i, j + 1), p.call(i + 1, j), p.call(i + 1, j + 1)]
		for k: int in ([0, 3, 1, 0, 2, 3] if i > 0 and i < R - 1 else [0, 2, 3] if i == 0 else [0, 2, 1]):
			st.set_color(c * (0.9 if j % 2 == 0 else 1.0)); st.set_uv(uv); st.set_normal((q[k] + Vector3(0, 0.15, 0)).normalized()); st.add_vertex(at + q[k] * r)

## A tree fern: rough dark stem and a wheel of fronds.
func tree_fern(H: float, green: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 3: _stem(st, Vector3(0, H * j / 3.0 - (0.3 if j == 0 else 0.0), 0), Vector3(0, H * (j + 1) / 3.0, 0), 0.085 - 0.012 * j, Color(0.045, 0.028, 0.016))
	var n := rng.randi_range(9, 13)
	for f in n:
		var a := TAU * f / n + rng.randf_range(-0.25, 0.25)
		var L := rng.randf_range(1.1, 1.7)
		var lift := rng.randf_range(0.2, 1.0)
		var next := rng.randi()
		frond(st, Vector3(0, H, 0), a, L, lift, green)
		rng.seed = next
	return _commit(st, false)

func frond(lf: SurfaceTool, base: Vector3, a: float, L: float, lift: float, green: Color) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	var spine := func(t: float) -> Vector3: return base + out * L * (t - 0.12 * t * t) + Vector3.UP * L * (lift * t - (0.55 + lift * 0.55) * t * t)
	var m0 := maxi(8, int(26 * detail))
	for i in m0:
		var shade := rng.randf_range(0.8, 1.2)
		var t := 0.12 + 0.88 * i / (m0 - 1.0)
		var p: Vector3 = spine.call(t)
		var fwd: Vector3 = (spine.call(t + 0.02) - p).normalized()
		var up := side.cross(fwd).normalized()
		var len := L * 0.30 * sin(clampf(t * 1.08, 0.0, 1.0) * PI * 0.86 + 0.32) * rng.randf_range(0.88, 1.08)
		for s: float in [-1.0, 1.0]:
			var dir := (side * s * 0.85 + fwd * 0.5 - up * 0.22 + Vector3.DOWN * rng.randf_range(0.0, 0.25)).normalized()
			var wide := fwd * L * 0.016 * 26.0 / m0
			var tip := p + dir * len + Vector3.DOWN * len * 0.22
			var m := p + dir * len * 0.5 + up * len * 0.05
			var n := (up + Vector3.UP * 0.4).normalized()
			var v := [p - wide * 0.5, p + wide * 0.5, m + wide, m - wide, tip]
			var uv := [Vector2(0.24, 0.20), Vector2(0.26, 0.20), Vector2(0.27, 0.26), Vector2(0.23, 0.26), Vector2(0.25, 0.30)]
			for k: int in [0, 1, 2, 0, 2, 3, 3, 2, 4]:
				lf.set_normal(n)
				lf.set_color(green * shade)
				lf.set_uv(uv[k])
				lf.add_vertex(v[k])

func liana(L: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for s in rng.randi_range(1, 3):
		var pts := []; var rad := []
		var ph := rng.randf() * 9.0
		var drift := Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5))
		var r := rng.randf_range(0.012, 0.045)
		for j in 26:
			var t := j / 25.0
			pts.append(Vector3(sin(t * 9.0 + ph) * 0.22 * t, L * (1.0 - t), cos(t * 7.0 + ph) * 0.22 * t) + drift * t * t + Vector3(s * 0.13, 0, 0))
			rad.append(r * (1.0 + 0.3 * sin(t * 40.0)))
		count = _tube(st, count, pts, rad, 6, 1.2)
	return _commit(st)

## h = height, w = blade width beside a usual grass, c = colour
func grass(h_max: float, w: float, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := clampi(int(34.0 / sqrt(w)), 12, 40)
	var stems := 1 if h_max < 0.8 else rng.randi_range(2, 4)  # tall grasses carry leaves on stems
	for i in blades:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.0055 * w * rng.randf_range(0.7, 1.4) * (1.0 + h_max * 0.5)
		var base := out * rng.randf_range(0.0, 0.05 + h_max * 0.09)
		var h := h_max * rng.randf_range(0.45, 1.0)
		if stems > 1:
			var stem := i % stems
			base = Vector3(sin(stem * 2.4), 0, cos(stem * 2.4)) * 0.05 * h_max + Vector3(0, h_max * rng.randf_range(0.0, 0.75), 0)
			h = h_max * rng.randf_range(0.18, 0.4)
		var lean := rng.randf_range(0.3, 1.3) * h
		var col := c.lerp(Color(0.42, 0.36, 0.12), rng.randf() * 0.25) * rng.randf_range(0.75, 1.2)
		if detail < 1.0 and i % 2 == 1: continue   # half the blades, twice as wide
		var K := 4 if detail >= 1.0 else 2
		if detail < 1.0: side *= 1.8
		for k in K:
			var t0 := float(k) / K; var t1 := float(k + 1) / K
			var p0 := base + out * lean * t0 * t0 + Vector3(0, h * (t0 - 0.3 * t0 * t0), 0)
			var p1 := base + out * lean * t1 * t1 + Vector3(0, h * (t1 - 0.3 * t1 * t1), 0)
			var w0 := side * sin(minf(1.0, t0 + 0.35) * PI * 0.98) ; var w1 := side * sin(minf(1.0, t1 + 0.35) * PI * 0.98)
			if k == K - 1: w1 = Vector3.ZERO
			for v: Vector3 in [p0 - w0, p0 + w0, p1 + w1, p0 - w0, p1 + w1, p1 - w1]: _dot(st, v, (Vector3.UP + out * 0.5).normalized(), col)
	if stems > 1:
		for s in stems: _stem(st, Vector3(sin(s * 2.4), 0, cos(s * 2.4)) * 0.05 * h_max, Vector3(sin(s * 2.4) * 0.1, 1, cos(s * 2.4) * 0.1) * h_max, 0.004 + 0.004 * h_max, c * 0.8)
	return _commit(st, false)

func _dot(st: SurfaceTool, v: Vector3, n: Vector3, c: Color, uv := Vector2.INF) -> void:
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv if uv != Vector2.INF else Vector2(v.x + v.y * 0.3, v.z + v.y))   # 19 to 21 across = the blade of a leaf, with veins
	st.add_vertex(v)

func _stem(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var f := (b - a).normalized()
	var x := f.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	var y := f.cross(x)
	var n := 5 if detail >= 1.0 else 3
	for i in n:
		var d0 := x * cos(TAU * i / n) + y * sin(TAU * i / n)
		var d1 := x * cos(TAU * (i + 1) / n) + y * sin(TAU * (i + 1) / n)
		for q: Array in [[a, d0, r], [b, d0, r * 0.7], [b, d1, r * 0.7], [a, d0, r], [b, d1, r * 0.7], [a, d1, r]]: _dot(st, q[0] + q[1] * q[2], q[1], c)

## One broad leaf or petal: curves down along its length and folds along its middle.
func leaf(st: SurfaceTool, base: Vector3, dir: Vector3, L: float, W: float, droop: float, c: Color, fold := 0.25, tip := 0.9) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.05: side = Vector3.RIGHT
	side = side.normalized()
	var N := 9 if detail >= 1.0 else 2
	for k in N:
		var row := []
		for t: float in [float(k) / N, float(k + 1) / N]:
			var p := base + dir * L * t + Vector3.DOWN * droop * L * t * t
			var w := W * 0.5 * pow(sin(clampf(0.06 + t * tip, 0.0, 1.0) * PI), 0.75)
			var up := side.cross((dir + Vector3.DOWN * droop * 2.0 * t).normalized()).normalized()
			row.append([p - side * w + up * w * fold, p, p + side * w + up * w * fold, up])
		var up: Vector3 = row[0][3]
		var dark := c * (0.8 + 0.12 * (k % 2)); dark.a = 1.0
		for q: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0], [0, 1], [0, 2], [1, 2], [0, 1], [1, 2], [1, 1]]:
			_dot(st, row[q[0]][q[1]], up, dark if q[1] != 1 else c * 1.15, Vector2(19.0 + q[1], float(k + q[0]) / N))

func _around(a: float, lift: float) -> Vector3:
	return Vector3(cos(a), lift, sin(a))

## Plants with leaves and flowers of their own. style decides the body plan.
func herb(style: String, h: float, green: Color, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yellow := Color(0.85, 0.55, 0.06)
	match style:
		"heliconia_down", "heliconia_up", "banana":
			for i in rng.randi_range(6, 9):
				var a := i * 2.4 + rng.randf_range(-0.3, 0.3)
				var foot := _around(a, 0) * 0.08
				var top := foot + _around(a, 0) * h * 0.12 + Vector3(0, h * rng.randf_range(0.35, 0.62), 0)
				_stem(st, foot, top, 0.014, green * 0.9)
				leaf(st, top, _around(a, rng.randf_range(0.8, 2.2)), h * rng.randf_range(0.42, 0.6), h * 0.15, 0.55, green)
			if style != "banana":
				for s in 2:
					var down := style == "heliconia_down"
					var a0 := s * 2.7 + 0.6
					var start := _around(a0, 0) * 0.12 + Vector3(0, h * 0.62, 0)
					_stem(st, _around(a0, 0) * 0.05, start, 0.011, green)
					for i in 9:
						var p := start + (_around(a0, 0) * 0.12 + Vector3(0, -i * 0.055, 0) if down else Vector3(0, i * 0.055, 0))
						var sgn := 1.0 if i % 2 == 0 else -1.0
						leaf(st, p, _around(a0 + 1.57, 0.4) * Vector3(sgn, 1, sgn), 0.13 - i * 0.007, 0.05, 0.05, col, 0.9)
						leaf(st, p, _around(a0 + 1.57, 0.55) * Vector3(sgn, 1, sgn), 0.07, 0.022, 0.0, yellow, 0.9)
		"spire":
			for s in rng.randi_range(3, 5):
				var a0 := s * 2.4
				var top := _around(a0, 0) * h * rng.randf_range(0.1, 0.35) + Vector3(0, h * rng.randf_range(0.7, 1.0), 0)
				_stem(st, _around(a0, 0) * 0.04, top, 0.008, green * 0.8)
				for i in 12: leaf(st, (top * (0.25 + i * 0.062)), _around(a0 + i * 1.05, 0.35), h * 0.16, h * 0.055, 0.35, green)
				for i in range(0, 22, 1 if detail >= 1.0 else 3):
					var f := i / 22.0
					leaf(st, top + Vector3(0, f * 0.13, 0), _around(i * 2.4, 1.0 + f * 2.0), 0.05 * (1.15 - f), 0.03, 0.0, col, 0.7)
		"rosette", "nest":
			var n := 22 if style == "rosette" else 13
			for i in n:
				var ring := float(i) / n
				leaf(st, Vector3(0, 0.02, 0), _around(i * 2.4, lerpf(0.5, 2.2, ring)), h * lerpf(1.0, 0.75, ring), h * (0.10 if style == "rosette" else 0.26), 0.5, green * lerpf(0.85, 1.15, ring), 0.6, 0.86)
			if style == "rosette":
				_stem(st, Vector3.ZERO, Vector3(0, h * 0.8, 0), 0.008, col * 0.7)
				for i in range(0, 26, 1 if detail >= 1.0 else 3):
					var f := i / 26.0
					leaf(st, Vector3(0, h * (0.7 + f * 0.55), 0), _around(i * 2.4, 1.6), h * 0.16 * (1.1 - f), h * 0.05, 0.0, col, 0.7)
		"orchid":
			for i in 6: leaf(st, Vector3.ZERO, _around(i * 2.4, 1.1), h * 0.55, h * 0.11, 0.6, green, 0.5)
			for s in 2:
				var tip := _around(s * 2.8 + 0.5, 0) * h * 0.55 + Vector3(0, h * 0.75, 0)
				_stem(st, Vector3.ZERO, tip, 0.004, green)
				for q in 3:
					var p := tip * (0.72 + q * 0.16)
					for i in 5: leaf(st, p, Vector3(cos(i * TAU / 5), sin(i * TAU / 5), 0.35).rotated(Vector3.UP, s * 2.8), h * 0.14, h * 0.085, 0.0, col, 0.1)
					leaf(st, p, Vector3(0, -0.4, 1).rotated(Vector3.UP, s * 2.8), h * 0.11, h * 0.09, 0.2, col.lerp(yellow, 0.6), 0.7)
		_:  # a leafy bush carrying flowers of the given kind
			for s in rng.randi_range(6, 9):
				var a0 := s * 2.4 + rng.randf()
				var top := _around(a0, 0) * h * rng.randf_range(0.15, 0.55) + Vector3(0, h * rng.randf_range(0.5, 1.0), 0)
				_stem(st, _around(a0, 0) * 0.03, top, 0.005 + 0.003 * h, Color(0.12, 0.08, 0.04))
				for i in 11: leaf(st, top * (0.3 + 0.07 * i), _around(a0 + i * 1.9, 0.3), h * rng.randf_range(0.10, 0.17), h * 0.07, 0.4, green * rng.randf_range(0.8, 1.2))
				match style:
					"star":
						for i in 10: leaf(st, top, _around(i * TAU / 10, 0.5), 0.07, 0.022, 0.1, col, 0.1)
						for i in 8: leaf(st, top, _around(i * TAU / 8, 1.8), 0.025, 0.006, 0.0, Color(0.7, 0.6, 0.75), 0.1)
					"trumpet":
						for i in 6: leaf(st, top - Vector3(0, 0.03, 0), _around(i * TAU / 6, -2.8), 0.24, 0.10, -0.25, col, 0.6, 0.62)
					"brush":
						for i in range(0, 40, 1 if detail >= 1.0 else 4): leaf(st, top + Vector3(i % 9 * 0.012, 0, 0), _around(i * 2.4, 0.4 + 2.1 * fposmod(i * 0.618, 1.0)), 0.055, 0.004, 0.0, col, 0.0)
					"lips":
						for q: float in [-1.0, 1.0]: leaf(st, top, _around(a0, 0.25 * q), 0.07, 0.075, 0.15 * q, col, 0.3)
					"pipe":
						for i in 6: leaf(st, top - Vector3(0, 0.05, 0), _around(i * TAU / 6, -0.3), 0.10, 0.10, 0.3, col, 0.1, 0.7)
						leaf(st, top, _around(a0, -0.4), 0.06, 0.05, 0.0, yellow * 0.7, 0.9)
					"candles":
						for i in 3: _stem(st, top, top + _around(a0 + i, 1.2) * 0.07, 0.004, col)
	return _commit(st, false)

## Plants of still water.
func water_plant(style: String, size: float, green: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match style:
		"pad":
			for p in rng.randi_range(2, 4):
				var c := _around(p * 2.3, 0) * size * (0.0 if p == 0 else 1.05) * rng.randf_range(0.9, 1.3)
				var r := size * 0.5 * rng.randf_range(0.6, 1.0)
				var N := 30
				for i in N:
					var a := _around(TAU * i / N, 0); var b := _around(TAU * (i + 1) / N, 0)
					for v: Vector3 in [c, c + b * r, c + a * r]: _dot(st, v + Vector3(0, 0.012, 0), Vector3.UP, green * (0.8 if i % 2 == 0 else 1.1))
					for v: Array in [[a, 0.0], [b, 0.0], [b, 0.07], [a, 0.0], [b, 0.07], [a, 0.07]]: _dot(st, c + v[0] * r * (1.0 + v[1] * 0.3) + Vector3(0, 0.012 + v[1], 0), a, Color(0.24, 0.07, 0.05))
			for i in 24: leaf(st, _around(1.0, 0) * size * 0.62, _around(i * 2.4, 0.4 + i * 0.09), 0.12, 0.05, 0.0, Color(0.5, 0.42, 0.44), 0.4)
		"mat":
			for i in 70:
				var a := rng.randf() * TAU
				var p := _around(a, 0) * sqrt(rng.randf()) * 0.45
				leaf(st, p + Vector3(0, 0.004, 0), _around(rng.randf() * TAU, 0.12), size * rng.randf_range(0.7, 1.4), size * 0.8, 0.0, green * rng.randf_range(0.7, 1.25), 0.15, 0.85)
		"hyacinth", "lettuce":
			for q in 4:
				var c := _around(q * 2.4, 0) * 0.17 * q * size * 2.5
				for i in 9: leaf(st, c, _around(i * 2.4, 1.2 if style == "hyacinth" else 0.45 + i * 0.12), size * rng.randf_range(0.7, 1.1), size * (0.5 if style == "hyacinth" else 0.6), 0.25, green * rng.randf_range(0.85, 1.15), 0.4, 0.75 if style == "lettuce" else 0.92)
				if style == "hyacinth" and q % 2 == 0:
					for i in 16: leaf(st, c + Vector3(0, size * (0.8 + i * 0.03), 0), _around(i * 2.4, 0.4), size * 0.13, size * 0.12, 0.0, Color(0.42, 0.30, 0.72), 0.2)
		_:  # sword leaves standing out of the shallows
			for i in 14: leaf(st, Vector3(0, -0.25, 0), _around(i * 2.4, 1.8), size * rng.randf_range(1.0, 1.7), size * 0.22, 0.35, green * rng.randf_range(0.8, 1.2), 0.3)
	return _commit(st, false)

## Fungi of one species, growing together. Ground fungi stand on stems that enter the soil; shelf fungi
## are half discs whose back edge lies inside the wood: z = 0 is the bark, z > 0 is open air.
func mushroom(style: String, s: float, c: Color) -> ArrayMesh:
	var pale := Color(0.62, 0.55, 0.42)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var next := rng.randi()
	if style == "shelf":
		for m in rng.randi_range(5, 9):
			var r := s * rng.randf_range(0.014, 0.034)
			_bracket(st, Vector3(rng.randf_range(-0.055, 0.055) * s, (m - 3) * 0.022 * s + rng.randf_range(-0.006, 0.006), 0), r, c, pale, rng.randf_range(0.10, 0.45), rng.randf() * 9.0)
		rng.seed = next
		return _commit(st, false)
	for m in rng.randi_range(3, 6):  # fungi come in groups
		var at := _around(m * 2.4 + rng.randf(), 0) * 0.020 * s * m
		var q := s * rng.randf_range(0.6, 1.2)
		var lean := _around(rng.randf() * TAU, 0) * rng.randf_range(0.0, 0.16)
		match style:
			"coral":
				_stem(st, at - Vector3(0, 0.02, 0), at + Vector3(0, 0.02 * q, 0), 0.007 * q, c.lerp(pale, 0.6))
				for i in 16: _stem(st, at - Vector3(0, 0.004, 0), at + _around(i * 2.4, rng.randf_range(1.2, 3.0)).normalized() * 0.06 * q, 0.003, c.lerp(Color(0.5, 0.42, 0.6), rng.randf()))
			"hair":
				_stem(st, at - Vector3(0, 0.01, 0), at + Vector3(0, 0.072 * q, 0), 0.0009, Color(0.06, 0.045, 0.035))
				_turned(st, at + Vector3(0, 0.062 * q, 0), [Vector2(0.001, 0.0), Vector2(0.010, 0.005), Vector2(0.0075, 0.011), Vector2(0.0, 0.013)], q, c, pale)
			"cup": _turned(st, at, [Vector2(0.004, -0.02), Vector2(0.004, 0.02), Vector2(0.02, 0.035), Vector2(0.025, 0.055), Vector2(0.022, 0.054), Vector2(0.017, 0.038), Vector2(0.0, 0.03)], q, c, c, lean)
			"veil":
				_turned(st, at, [Vector2(0.014, -0.03), Vector2(0.012, 0.13), Vector2(0.022, 0.12), Vector2(0.018, 0.145), Vector2(0.0, 0.16)], q, Color(0.25, 0.20, 0.10), Color(0.42, 0.40, 0.34), lean)
				_lace(st, at + lean * 0.125 * q + Vector3(0, 0.125 * q, 0), 0.062 * q, 0.095 * q, Color(0.72, 0.69, 0.60))
			"zombie":
				if m > 0: break
				_ant_under_leaf(st, c)
			_:
				_turned(st, at, [Vector2(0.0055, -0.025), Vector2(0.0042, 0.02), Vector2(0.0038, 0.050), Vector2(0.024, 0.0475), Vector2(0.0295, 0.049), Vector2(0.0285, 0.055), Vector2(0.021, 0.064), Vector2(0.010, 0.0705), Vector2(0.0, 0.072)], q, c, pale, lean)
	rng.seed = next
	return _commit(st, false)

## One shelf: grows out of the bark, thick at the wood, thin and wavy at the rim, striped above, pale below.
func _bracket(st: SurfaceTool, at: Vector3, r: float, c: Color, pale: Color, droop: float, wave: float) -> void:
	var A := 14 if detail >= 1.0 else 5
	var rows := [[-0.35, 0.20], [0.0, 0.17], [0.3, 0.14], [0.55, 0.10], [0.8, 0.055], [1.0, 0.0]] if detail >= 1.0 else [[-0.35, 0.20], [0.5, 0.11], [1.0, 0.0]]
	var p := func(i: int, f: float, up: float) -> Vector3:
		var a := lerpf(-1.62, 1.62, float(i) / A)
		var R := r * (1.0 + 0.10 * sin(a * 5.0 + wave) + 0.05 * sin(a * 11.0 - wave))
		var wide := maxf(f, 0.0)
		return at + Vector3(sin(a) * R * (wide if f > 0.0 else 0.0) + sin(a) * r * 0.55 * (1.0 - wide), up * r - droop * r * wide * wide * 0.5 + 0.05 * r * wide * sin(a * 6.0 + wave), cos(a) * R * wide + (f * r if f < 0.0 else 0.0) - r * 0.12 * (1.0 - wide))
	for i in A:
		for j in rows.size() - 1:
			var f0: float = rows[j][0]; var f1: float = rows[j + 1][0]
			var band := c * (0.55 + 0.6 * (j % 2)) if j < rows.size() - 2 else c.lerp(pale, 0.7)
			var q := [p.call(i, f0, rows[j][1]), p.call(i + 1, f0, rows[j][1]), p.call(i, f1, rows[j + 1][1]), p.call(i + 1, f1, rows[j + 1][1])]
			var nr: Vector3 = (Vector3.UP + Vector3(0, 0, 0.4 * droop + 0.2)).normalized()
			for z: int in [0, 1, 2, 1, 3, 2]: _dot(st, q[z], nr, band)
			var u := [p.call(i, f0, -rows[j][1] * 0.5), p.call(i + 1, f0, -rows[j][1] * 0.5), p.call(i, f1, -rows[j + 1][1] * 0.5), p.call(i + 1, f1, -rows[j + 1][1] * 0.5)]
			for z: int in [0, 2, 1, 1, 2, 3]: _dot(st, u[z], Vector3(0, -0.9, 0.35).normalized(), pale * (0.75 + 0.2 * (i % 2)))

## The net skirt of a stinkhorn, open like lace.
func _lace(st: SurfaceTool, top: Vector3, wide: float, tall: float, c: Color) -> void:
	var n := 22 if detail >= 1.0 else 8
	var at := func(i: int, j: int) -> Vector3:
		var f := j / 5.0
		return top + _around(TAU * (i + 0.5 * (j % 2)) / n, 0) * wide * (0.12 + 0.88 * sqrt(f)) + Vector3(0, -tall * f, 0)
	for i in n: for j in 5:
		_stem(st, at.call(i, j), at.call(i, j + 1), 0.0009, c)
		_stem(st, at.call(i, j), at.call(i - 1 if j % 2 == 0 else i + 1, j + 1), 0.0009, c)

## Zombie-ant fungus: a seedling, a dead ant biting the underside of its leaf, and the stalk that grew from it.
func _ant_under_leaf(st: SurfaceTool, c: Color) -> void:
	var green := Color(0.07, 0.16, 0.035)
	var top := Vector3(0.02, 0.17, 0.0)
	_stem(st, Vector3(0, -0.03, 0), top, 0.0025, green * 0.8)
	for i in 5: leaf(st, top * (1.0 - 0.16 * i), _around(i * 2.4, 0.25), 0.13, 0.055, 0.35, green, 0.2)
	var bite := top + _around(0.0, 0.25).normalized() * 0.06 + Vector3(0, -0.009, 0)
	_stem(st, top, bite + Vector3(0, 0.002, 0), 0.0012, green)
	var red := Color(0.10, 0.035, 0.015)
	for q: Array in [[-0.0045, 0.0022], [0.0, 0.0016], [0.0048, 0.0030]]:
		_turned(st, bite + Vector3(q[0], -0.004, 0), [Vector2(0.0, -1.0), Vector2(0.8, -0.6), Vector2(1.0, 0.0), Vector2(0.8, 0.6), Vector2(0.0, 1.0)], q[1], red, red)
	for i in 6: _stem(st, bite + Vector3((i % 3 - 1) * 0.0022, -0.004, 0), bite + Vector3((i % 3 - 1) * 0.004, 0.001, 0.006 * (1 if i < 3 else -1)), 0.0004, red)
	_stem(st, bite + Vector3(-0.004, -0.004, 0), bite + Vector3(-0.010, -0.024, 0.003), 0.0006, c * 0.6)
	_turned(st, bite + Vector3(-0.009, -0.021, 0.0025), [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)], 0.0016, c, c)

func _turned(st: SurfaceTool, at: Vector3, prof: Array, s: float, top: Color, foot: Color, lean := Vector3.ZERO) -> void:
	var N := 14 if detail >= 1.0 else 6
	for j in prof.size() - 1:
		var a: Vector2 = prof[j]; var b: Vector2 = prof[j + 1]
		var c := foot if j < 2 and prof.size() > 4 else top
		var nr := Vector2(b.y - a.y, a.x - b.x).normalized()
		for i in N:
			var d0 := _around(TAU * i / N, 0); var d1 := _around(TAU * (i + 1) / N, 0)
			for q: Array in [[d0, a], [d0, b], [d1, b], [d0, a], [d1, b], [d1, a]]: _dot(st, at + (q[0] * q[1].x + Vector3(0, q[1].y, 0) + lean * maxf(q[1].y, 0.0)) * s, (q[0] * nr.x + Vector3(0, nr.y, 0)).normalized(), c)

func _fan(lf: SurfaceTool, base: Vector3, a: float, L: float, lift: float, c: Color) -> void:
	var hub := base + _around(a, lift).normalized() * L * 0.55
	_stem(lf, base, hub, 0.02, c * 0.8)
	for i in 22:
		var t := (i / 21.0 - 0.5) * 4.6
		var d := (_around(a, lift * 0.5).normalized() * cos(t) + _around(a + PI / 2, 0) * sin(t) + Vector3(0, 0.1, 0)).normalized()
		leaf(lf, hub, d, L * 0.5, 0.07 * L, 0.35, c, 0.2)

## A single dead leaf, curled by drying, with a pale rib and darker blotches.
func dead_leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 0.11; var curl := rng.randf_range(-0.012, 0.022); var twist := rng.randf_range(-0.010, 0.010)
	var wide := rng.randf_range(0.020, 0.031)
	var base := Color.from_hsv(rng.randf_range(0.055, 0.105), rng.randf_range(0.42, 0.66), rng.randf_range(0.42, 0.66)).srgb_to_linear()
	var K := 6 if detail >= 1.0 else 2
	var q := func(t: float, o: float) -> Vector3: return Vector3(o * wide * pow(sin(clampf(t, 0.02, 0.985) * PI), 0.7) , 0.004 + curl * sin(t * PI) + absf(o) * 0.007 + o * twist * (t - 0.5), (t - 0.5) * L)
	for k in K:
		for s: float in [-1.0, 1.0]:
			var t0 := float(k) / K; var t1 := float(k + 1) / K
			var v := [q.call(t0, 0.0), q.call(t0, s), q.call(t1, s), q.call(t0, 0.0), q.call(t1, s), q.call(t1, 0.0)]
			for i in 6:
				var c := base * (1.25 if i in [0, 3, 5] else 0.72 + 0.18 * ((k + i) % 3)); c.a = 1.0
				_dot(st, v[i], Vector3(-s * 0.25, 1.0, 0.0).normalized(), c)
	return _commit(st, false)

## Turned shape: mushrooms, fruit and termite mounds.
func lathe(profile: Array, sides: int, wobble := 0.0, c := Color.WHITE) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size():
		for i in sides + 1:
			var a := TAU * i / sides
			var r: float = profile[j].x * (1.0 + wobble * _noise.get_noise_3d(cos(a) * 1.5, profile[j].y * 3.0, sin(a) * 1.5))
			st.set_uv(Vector2(float(i) / sides * 2.0, float(j) / profile.size()))
			st.set_color(c)
			st.add_vertex(Vector3(cos(a) * r, profile[j].y, sin(a) * r))
	for j in profile.size() - 1:
		for i in sides:
			var q := j * (sides + 1) + i
			for k: int in [q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]: st.add_index(k)
	return _commit(st)
