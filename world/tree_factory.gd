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

## The height of the first fork (fraction of tree height), breadth, how much
## of that breadth remains at the top, and the lift of the leading branches.
## The second vector controls the spread, droop and width of a leafy spray.
const CANOPY := {
	"ceiba_pentandra": [Vector4(0.63, 1.32, 0.83, 0.57), Vector3(1.49, 0.08, 1.21)],
	"bertholletia_excelsa": [Vector4(0.69, 1.15, 0.67, 0.91), Vector3(1.64, 0.22, 1.20)],
	"hevea_brasiliensis": [Vector4(0.47, 0.87, 0.58, 1.28), Vector3(1.27, 0.31, 1.02)],
	"cecropia_sciadophylla": [Vector4(0.64, 1.08, 0.86, 1.12), Vector3(1.08, 0.12, 1.13)],
	"swietenia_macrophylla": [Vector4(0.56, 1.16, 0.68, 0.77), Vector3(1.63, 0.24, 1.18)],
	"ficus_nymphaeifolia": [Vector4(0.38, 1.38, 0.69, 0.52), Vector3(1.65, 0.34, 1.28)],
	"calycophyllum_spruceanum": [Vector4(0.59, 0.84, 0.49, 1.04), Vector3(1.17, 0.14, 0.95)],
	"handroanthus_impetiginosus": [Vector4(0.53, 1.07, 0.72, 0.96), Vector3(1.59, 0.06, 1.22)],
	"ochroma_pyramidale": [Vector4(0.48, 1.04, 0.56, 0.88), Vector3(1.19, 0.26, 1.21)],
	"couroupita_guianensis": [Vector4(0.51, 0.93, 0.66, 1.03), Vector3(1.45, 0.34, 1.06)],
	"croton_lechleri": [Vector4(0.46, 0.94, 0.51, 0.79), Vector3(1.21, 0.17, 1.27)],
	"copaifera_langsdorffii": [Vector4(0.54, 1.19, 0.74, 0.68), Vector3(1.69, 0.17, 1.16)],
	"dipteryx_odorata": [Vector4(0.61, 1.23, 0.72, 0.93), Vector3(1.52, 0.13, 1.08)],
	"dinizia_excelsa": [Vector4(0.73, 1.31, 0.81, 0.48), Vector3(1.88, 0.08, 1.31)],
	"carapa_guianensis": [Vector4(0.53, 1.05, 0.54, 0.99), Vector3(1.38, 0.36, 1.07)],
	"virola_surinamensis": [Vector4(0.47, 0.96, 0.62, 0.26), Vector3(1.45, 0.21, 1.12)],
	"inga_edulis": [Vector4(0.33, 1.24, 0.69, 0.64), Vector3(1.39, 0.30, 1.20)],
	"protium_heptaphyllum": [Vector4(0.44, 0.95, 0.65, 0.92), Vector3(1.39, 0.18, 1.12)],
	"eschweilera_coriacea": [Vector4(0.52, 1.12, 0.57, 0.87), Vector3(1.62, 0.23, 1.22)],
	"minquartia_guianensis": [Vector4(0.58, 0.90, 0.52, 1.17), Vector3(1.43, 0.19, 1.04)],
	"hura_crepitans": [Vector4(0.46, 1.24, 0.72, 0.74), Vector3(1.66, 0.21, 1.29)],
	"triplaris_americana": [Vector4(0.39, 0.61, 0.56, 1.45), Vector3(1.11, 0.16, 0.89)],
	"hymenaea_courbaril": [Vector4(0.57, 1.27, 0.68, 0.82), Vector3(1.54, 0.20, 1.16)],
	"symphonia_globulifera": [Vector4(0.47, 1.03, 0.59, 0.38), Vector3(1.49, 0.18, 1.14)],
}

## A juvenile Pachira. Each petiole ends in one hand of five to seven
## long leaflets. Young coppery leaves unfold above the older green ones.
func money_tree(variant: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color("704a2d")
	var angle := 0.71 + variant * 1.7
	var trunk := func(y: float) -> Vector3: return Vector3.UP * y * 0.92 + _around(angle + y * 2.3, 0) * y * 0.045
	for i in 5:
		_stem(st, trunk.call(i * 0.24 - 0.04), trunk.call((i + 1) * 0.24 - 0.04), 0.019 - 0.003 * i, wood)
	for i in 5:
		var out := _around(angle + i * 2.4, 0)
		_stem(st, out * 0.044 - Vector3.UP * 0.04, trunk.call(0.14), 0.018, wood)
	for i in 19:
		var t := i / 18.0
		var a := angle + i * 2.4
		var at: Vector3 = trunk.call(0.52 + t * 0.64)
		var base := at + _around(a, 0.44 + 0.52 * t) * (0.20 - t * 0.076)
		var apex := base + _around(a, 0.12 + 0.71 * t) * 0.062
		var green := Color("346520").lerp(Color("9a8a29"), pow(t, 6))
		_stem(st, at, base, 0.004, green * 0.67)
		_stem(st, base, apex, 0.0028, green)
		var fingers := 7 if i % 3 == 0 else 5
		for j in fingers:
			if detail < 1.0 and (i % 2 != 0 or (fingers == 7 and j in [1, 5])): continue
			var s := (float(j) / (fingers - 1)) * 2.0 - 1.0
			var len := (0.20 + sin(variant + i * 1.9) * 0.024) * (1.0 - 0.36 * absf(s))
			var d := _around(a + s * 1.84, 0.20 + 0.5 * pow(t, 3) - s * s * 0.22)
			leaf(st, apex, d, len, 0.072 if detail >= 1.0 else 0.10, 0.42, green * (0.88 + 0.16 * cos(i + j)), 0.30, 0.94)
	return _commit(st, false)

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
	var species: String = k.get("species", "")
	var form: Vector4 = CANOPY[species][0] if CANOPY.has(species) else Vector4.ZERO
	var grown := form != Vector4.ZERO and H > 10.0
	if grown: clear = form.x + (clear - 0.57) * 0.36
	for i in n:
		var u := (i + rng.randf_range(0.2, 0.8)) / n
		var y := H * lerpf(clear, 0.95, u)
		if grown and species in ["virola_surinamensis", "ceiba_pentandra"]:
			# Neighbouring branches leave in tiers rather than a single spiral.
			y = H * lerpf(clear, 0.95, lerpf(u, roundf(u * 3.0) / 3.0, 0.76))
		turn += 2.4 + rng.randf_range(-0.35, 0.35)
		var out := _around(turn, 0)
		var lift := lerpf(0.30, 1.15, u) * (0.45 if k.get("flat", false) else 1.0) + rng.randf_range(-0.12, 0.12)
		var L := spread * (lerpf(0.75, 1.05, u) if k.get("flat", false) else lerpf(1.05, 0.62, u)) * rng.randf_range(0.8, 1.15)
		# Count shoots before shaping limbs. Changing the outline must not
		# advance the forest's random stream by a different number of draws.
		var m := clampi(int(2.0 + L * 0.8), 2, 6)
		if grown:
			var fan := lerpf(0.94, form.z, u * u) + 0.13 * sin(u * PI)
			L = form.y * fan * lerpf(spread, L, 0.34)
			lift = form.w * lerpf(0.44, 1.05, u) + 0.15 * (lift - 0.6)
		var from := Vector3(0, y, 0)
		var r0 := _girth(r, y / H) * 0.52
		var pts := []; var rad := []
		var side := Vector3(-out.z, 0, out.x) * rng.randf_range(-0.22, 0.22)
		var crook := rng.randf() * TAU
		for j in 7:
			var t := j / 6.0
			var wind := (_around(crook + j * 1.9, 0.6) - Vector3(0, 0.3, 0)) * L * 0.022 * sin(t * PI)       # no limb grows straight
			pts.append(wind + from + (out + Vector3(0, lift, 0) * (1.0 - 0.35 * t)).normalized() * L * t + side * L * sin(t * PI) + Vector3(0, -0.05 * L * t * t, 0))
			if grown:
				var elbow := 0.09 if species in ["ceiba_pentandra", "dinizia_excelsa", "hymenaea_courbaril"] else -0.07
				pts[j].y += L * sin(t * PI) * elbow
				pts[j].y = minf(pts[j].y, H + (y - H) * 0.19)
			rad.append(maxf(r0 * (pow(1.0 - 0.9 * t, 0.8) + (0.55 if j == 0 else 0.0)), 0.006))       # and it swells where it leaves the trunk
		limbs.append([pts, rad])
		perches.append(pts[3] + Vector3(0, rad[3], 0))
		var coarse := [pts[0], pts[3], pts[6]]
		for q in m:
			var t := lerpf(0.32, 0.92, (q + rng.randf()) / m)
			var at := _along(pts, t)
			var dir := (_along(pts, minf(t + 0.1, 1.0)) - at).normalized()
			var way := dir.rotated(Vector3.UP, (1.0 if q % 2 == 0 else -1.0) * rng.randf_range(0.5, 1.05)) + Vector3(0, rng.randf_range(-0.05, 0.5), 0)
			var l := L * lerpf(0.55, 0.28, t) * rng.randf_range(0.8, 1.2)
			var sub := [at, at + way.normalized() * l * 0.55 + Vector3(0, 0.05 * l, 0), at + way.normalized() * l]
			var w := maxf(rad[1] * (1.0 - t) * 0.6, 0.008)
			# A simplified bough changes its path. Land both the secondary
			# branch and its foliage on that path at the coarser levels.
			var joint := _along(coarse, t) if grown else at
			limbs.append([sub, [w, w * 0.6, 0.004], joint])
			twigs.append([sub, way.normalized(), joint, true])
		twigs.append([[pts[4], pts[5], pts[6]], (pts[6] - pts[4]).normalized(), _along(coarse, 2.0 / 3.0), false])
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
		if grown and species == "handroanthus_impetiginosus": bloom = true
		var card := [_along(b[0], t), d, face, size * rng.randf_range(0.7, 1.2), (k.cols as Array)[rng.randi() % k.cols.size()], bloom, rng.randf_range(0.82, 1.14)]
		if grown and b.size() > 2:
			var anchor: Vector3 = b[2].lerp(b[0][2], t)
			card.append(anchor)
			card.append(b[2] if b[3] else anchor)
		cards.append(card)
	var rings := _rings(k, ph, fins, fin_len, 40 if butt > 0.2 else (18 if r > 0.12 else 9), 26 if butt > 0.2 else 14)
	var out := {"levels": [], "rings": rings, "radius": r, "height": H, "perches": perches}
	for level in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var g: Dictionary = rings if level == 0 else _rings(k, ph, fins, fin_len, [0, 18 if butt > 0.2 else 8, 6][level], [0, 9, 5][level])
		var count := _skin(st, g, r)
		var marked := grown and species in ["ficus_nymphaeifolia", "symphonia_globulifera", "couroupita_guianensis", "hura_crepitans"]
		for l: Array in limbs:
			if level == 2 and l[0].size() == 3: continue
			var pts: Array = l[0]; var rad: Array = l[1]
			if level > 0 and pts.size() == 7: pts = [pts[0], pts[3], pts[6]]; rad = [rad[0], rad[3], rad[6]]
			elif level > 0: pts = [l[2], pts[2]]; rad = [rad[0], rad[2]]
			var sides: int = [8 if l[0].size() == 7 else 5, 4, 3][level]
			if marked and (level == 0 or (level == 1 and l[0].size() == 3)): sides -= 1
			count = _tube(st, count, pts, rad, sides)
		var ornaments := count
		if marked and level < 2: _trunk_details(st, count, g, species, ph, level)
		st.generate_normals()
		var trunk := st.commit_to_arrays()
		if grown: _bark_colour(trunk, k, ornaments)
		out.levels.append({"trunk": trunk, "crown": _bear(k, _leaves(k, cards, mid, level), rings, twigs, level)})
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

## A point on one of the trunk's longitudinal ridges. Use the actual ring
## radii at this level, so roots, thorns and fruit stems reach the bark.
func _ridge(g: Dictionary, i: int, h: float) -> Vector3:
	var j := 0
	while j < g.y.size() - 2 and g.y[j + 1] < h: j += 1
	var t := inverse_lerp(g.y[j], g.y[j + 1], h)
	var f: int = j * g.n + posmod(i, g.n)
	return _around(TAU * i / g.n, 0) * lerpf(g.r[f], g.r[f + g.n], t) + Vector3.UP * h

## Closed conical thorns and globose fruits share the trunk's bend and
## stay attached even in wind. Each end closes on a single vertex.
func _bark_bud(st: SurfaceTool, base: int, at: Vector3, axis: Vector3, width: float, rings: int, sides: int) -> int:
	var side := axis.cross(Vector3(0.15, 0.94, 0.22)).normalized()
	var other := axis.normalized().cross(side)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(at)
	for j in range(1, rings + 1):
		var a := PI * j / (rings + 1.0)
		var point := at + axis * (0.08 if rings == 1 else 0.5 - 0.5 * cos(a))
		for i in sides:
			var f := TAU * i / sides
			st.set_uv(Vector2(float(i) / sides, a / PI) * width)
			st.add_vertex(point + (side * cos(f) + other * sin(f)) * width * sin(a))
	var tip := base + 1 + rings * sides
	st.set_uv(Vector2(0.0, width))
	st.add_vertex(at + axis)
	for i in sides:
		var a := base + 1 + i
		var b := base + 1 + (i + 1) % sides
		for k: int in [base, a, b]: st.add_index(k)
		for j in rings - 1:
			for k: int in [a, a + sides, b, b, a + sides, b + sides]: st.add_index(k)
			a += sides
			b += sides
		for k: int in [a, tip, b]: st.add_index(k)
	return tip + 1

func _trunk_details(st: SurfaceTool, count: int, g: Dictionary, id: String, ph: float, level: int) -> void:
	var near := level == 0
	match id:
		"ficus_nymphaeifolia":
			# Fused aerial roots wrap in opposite directions around the host.
			for i in (9 if near else 4):
				var h := 5.5 + 4.0 * pow(sin(i * 3.7 + ph), 2)
				var p := []
				var radii := []
				var steps := 9 if near else 4
				for j in steps + 1:
					var t := float(j) / steps
					var a := ph + i * 2.4 + (1.0 if i % 2 else -1.0) * (t * 1.75 + 0.24 * sin(i + t * TAU))
					var d := (0.42 if j == 0 else 0.74) + 0.55 * pow(t, 6.0)
					p.append(_around(a, 0) * d + Vector3.UP * lerpf(h, -0.6, t))
					radii.append(0.067 + 0.085 * t + 0.04 * pow(sin(i + 1.0), 2))
				count = _tube(st, count, p, radii, 5 if near else 3)
		"symphonia_globulifera":
			# Low arched stilt roots enter the soil beside upright breathing roots.
			for i in (7 if near else 4):
				var out := _around(ph + i * 2.4, 0)
				var high := 1.1 + 0.55 * sin(i + ph)
				var foot := out * (0.7 + 0.1 * cos(i))
				count = _tube(st, count, [Vector3.UP * high, foot * 0.78 + Vector3.UP * high * 0.53, foot + Vector3.DOWN * 0.5], [0.105, 0.061, 0.042], 5 if near else 3)
				if near:
					for j in 2:
						var at := foot.rotated(Vector3.UP, 0.25 + j * 0.17)
						count = _bark_bud(st, count, at - Vector3.UP * 0.22, Vector3.UP * (0.42 + 0.1 * sin(i + j)), 0.033, 2, 4)
		"hura_crepitans":
			if not near: return
			for i in 83:
				var j := roundi((i * 2.4 + ph) * g.n / TAU) % int(g.n)
				var at := _ridge(g, j, 0.28 + i * 0.051 + sin(i * 5.6) * 0.17)
				var out := _around(TAU * j / g.n, 0.13)
				count = _bark_bud(st, count, at - out * 0.012, out * (0.068 + sin(i) * 0.016), 0.023, 1, 4)
		"couroupita_guianensis":
			for i in (6 if near else 3):
				var j := roundi((i * 2.4 + ph) * g.n / TAU) % int(g.n)
				var out := _around(TAU * j / g.n, 0)
				var at := _ridge(g, j, 1.75 + i * 0.48)
				var bend := at + out * 0.31 - Vector3.UP * 0.19
				var end := bend + out * 0.11 + Vector3.DOWN * (0.7 + 0.2 * cos(i))
				var elbow := bend.lerp(end, 0.44) + _around(i + ph, 0) * 0.09
				count = _tube(st, count, [at - out * 0.13, bend, elbow, end], [0.033, 0.024, 0.018, 0.010], 4 if near else 3)
				for q in (2 if near else 1):
					var p := end if q == 0 else elbow
					var r := 0.112 + 0.009 * cos(ph + i * 3.1 + q)
					count = _bark_bud(st, count, p + Vector3.UP * 0.025, Vector3.DOWN * r * 2.0, r, 3 if near else 2, 7 if near else 4)

func _bark_colour(a: Array, k: Dictionary, ornaments: int) -> void:
	if not k.species in ["hura_crepitans", "calycophyllum_spruceanum", "couroupita_guianensis", "minquartia_guianensis"]: return
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c := PackedColorArray()
	c.resize(pts.size())
	c.fill(k.bark_tint)
	for i in pts.size():
		var p := pts[i]
		match k.species:
			"hura_crepitans":
				if i >= ornaments: c[i] = Color(0.13, 0.10, 0.085)
			"couroupita_guianensis":
				if i >= ornaments: c[i] = Color(0.69, 0.35, 0.16)
			"calycophyllum_spruceanum":
				var m := _noise.get_noise_3d(p.x * 7.0, p.y * 0.8, p.z * 7.0)
				c[i] = Color(0.40, 0.30, 0.21).lerp(Color(0.38, 0.47, 0.31), smoothstep(-0.27, 0.28, m))
			"minquartia_guianensis":
				if p.y < k.H * 0.5 and Vector2(p.x, p.z).length() < k.r * 0.72: c[i] = Color(0.16, 0.13, 0.11)
	a[Mesh.ARRAY_COLOR] = c

## The trunk as rings: {n: corners in a ring, y: heights, r: radii}. It goes deep into the soil, for slopes.
func _rings(k: Dictionary, ph: float, fins: int, fin_len: Array, N: int, R: int) -> Dictionary:
	var r: float = k.r; var H: float = k.H; var butt: float = k.get("butt", 0.0)
	var ys := PackedFloat32Array(); var rs := PackedFloat32Array()
	var id: String = k.get("species", "")
	var wall := id in ["ceiba_pentandra", "dinizia_excelsa", "swietenia_macrophylla", "dipteryx_odorata"]
	var smooth := id in ["calycophyllum_spruceanum", "cecropia_sciadophylla"]
	for j in R + 2:
		var y := -0.7 - butt * 0.6 if j == 0 else pow(float(j - 1) / R, 1.7) * (H + 0.3) - 0.3
		ys.append(y)
		for i in N:
			var a := TAU * i / N
			var w := (a + ph) / TAU * fins
			var fin := pow(absf(cos((w - roundf(w)) * PI)), 9.0) * float(fin_len[posmod(int(roundf(w)), fins)])
			var rr := _girth(r, y / H) + fin * butt * exp(-maxf(y, 0.0) / (0.5 + butt * 0.6))
			rr += _noise.get_noise_3d(cos(a) + ph, y * 0.6, sin(a)) * _girth(r, y / H) * 0.22
			# Keep the footprint used for tree placement. Shape the trunk above it.
			if wall and y > 0.8:
				rr += fin * butt * smoothstep(0.8, 2.0, y) * exp(-y / (1.4 + butt)) * 0.51
			if smooth and y > 0.8: rr = lerpf(rr, _girth(r, y / H), 0.8)
			if id == "minquartia_guianensis" and y > 0.8:
				var flute := 0.5 + 0.5 * sin(a * 7.0 + ph + 0.5 * sin(y * 1.8))
				rr *= 1.0 - 0.52 * flute * flute * (1.0 - smoothstep(0.25, 0.57, y / H))
			rs.append(rr)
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
	var species: String = k.get("species", "")
	var formed := CANOPY.has(species) or k.has("spray")
	var spray: Vector3 = CANOPY[species][1] if CANOPY.has(species) else k.get("spray", Vector3(1, 0.16, 1))
	if CANOPY.has(species) and k.H <= 10.0: spray = Vector3(1, 0.16, 1).lerp(spray, 0.35)
	var skip: int = [1, 3, 8][level]
	var grow: float = [1.0, 1.5, 2.5][level]
	for i in range(0, cards.size(), skip):
		var q: Array = cards[i]
		var base: Vector3 = q[level + 6] if level > 0 and q.size() > 7 else q[0]
		var len: float = q[3] * grow * spray.x
		var d: Vector3 = q[1]
		var side := d.cross(q[2]).normalized()
		var up := side.cross(d).normalized()
		if up.y < 0.0: up = -up
		if formed:
			# Roll alternate sprays towards the light so the crown also reads from below.
			side = side.rotated(d, sin(i * 2.4) * 0.72)
			up = side.cross(d).normalized()
			if up.y < 0.0: up = -up
		var row: int = 3 if q[5] else k.leaf
		var col: int = 2 + i % 2 if q[5] else q[4]
		var tint: Color = (k.bloom_tint if q[5] else k.tint) * float(q[6]) * 0.5
		tint.a = 1.0
		var b := v.size()
		var puff: Vector3 = ((q[0] - mid).normalized() * 0.55 + up * 0.75).normalized()
		var across: Array = [-0.5, 0.0, 0.5] if level == 0 else [-0.5, 0.5]
		for t: float in [0.0, 1.0]: for s: float in across:
			var fold := 0.13 * (0.5 - absf(s) * 2.0 if level == 0 else 0.0)
			if formed: fold = -absf(s) * (0.22 if level == 0 else 0.0)
			v.append(base + d * len * t + side * len * s * spray.z + up * len * fold - Vector3(0, spray.y * len * t * t, 0))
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

## The floating leaves meet the water at y = 0. The two submerged rosettes
## instead start at the river bed and keep their roots there when the tide turns.
func water_plant(style: String, size: float, green: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match style:
		"pad":
			for p in rng.randi_range(2, 4):
				var c := _around(p * 2.3, 0) * size * (0.0 if p == 0 else 1.05) * rng.randf_range(0.9, 1.3)
				var r := size * 0.5 * rng.randf_range(0.6, 1.0)
				_lily_pad(st, c, r, green)
			var heart := _around(1.0, 0) * size * 0.58 + Vector3.UP * 0.042
			_stem(st, heart + Vector3.DOWN * 0.18, heart, 0.012, green)
			for i in (18 if detail >= 1.0 else 8):
				leaf(st, heart, _around(i * 2.4, 0.20 + i * 0.075), 0.145 - i * 0.003, 0.054, 0.0, Color(0.80, 0.70, 0.68).lerp(Color(0.68, 0.40, 0.11), pow(i / 18.0, 3)), 0.45)
		"fern", "sponge", "azolla":
			var centre := Vector3.ZERO
			var bearing := 0.0
			# A node on a floating fern carries two folded leaves. Spongeplants
			# have a little rosette instead. Azolla branches bear overlapping scales.
			for i in 70:
				var a := rng.randf() * TAU
				var radius := sqrt(rng.randf()) * (0.14 if style == "azolla" else 0.37)
				var way := rng.randf() * TAU
				var length := size * rng.randf_range(0.72, 1.16)
				var tint := green * rng.randf_range(0.78, 1.22)
				var node := i % (5 if style == "sponge" else 7)
				if node == 0:
					centre = _around(a, 0) * radius + Vector3.UP * (0.001 + 0.000015 * i)
					bearing = way
					_stem(st, centre, centre + Vector3.DOWN * size * 1.6, size * 0.025, Color(0.12, 0.075, 0.025))
				if node == 0 and style != "sponge":
					_stem(st, centre, centre + _around(bearing, 0.04) * size * (2.1 if style == "fern" else 1.83), size * 0.025, tint)
				if style == "sponge":
					var d := _around(bearing + node * TAU / 5, 0.09)
					_stem(st, centre, centre + d * size * 0.27, size * 0.044, tint)
					leaf(st, centre + d * size * 0.25, d, length * 0.84, size * 0.72, 0.09, tint, 0.13, 0.88)
				elif style == "fern":
					leaf(st, centre + _around(bearing, 0) * size * 0.34 * node, _around(bearing + (1.25 if node % 2 else -1.25), 0.22), length * 0.85, size * 0.53, 0.16, tint, 0.64)
				else:
					var stem := _around(bearing, 0.05)
					var scale_leaf := Color(0.09, 0.22, 0.034).lerp(tint, 0.18 + 0.75 * sin(a) ** 2)
					leaf(st, centre + stem * (size * 0.30 * node), _around(bearing + (0.85 if node % 2 else -0.85), 0.3), length * 0.8, size * 0.58, 0.15, scale_leaf, 0.30, 0.85)
		"hyacinth", "lettuce":
			for q in 4:
				var c := _around(q * 2.4, 0) * (0.49 * q * size)
				var hyacinth := style == "hyacinth"
				for i in 9:
					var length := size * rng.randf_range(0.70, 1.1)
					var tint := green * rng.randf_range(0.85, 1.15)
					var d := _around(i * 2.4, (0.62 if hyacinth else 0.24) + i * 0.14).normalized()
					if hyacinth:
						var neck := c + d * length * 0.54
						var wide := c.lerp(neck, 0.40)
						_stem(st, wide, c, size * 0.078, tint * 0.69)
						_stem(st, wide, neck, size * 0.078, tint)
						leaf(st, neck, d, length * 0.55, size * 0.47, 0.05, tint, 0.27, 0.82)
					else:
						leaf(st, c, d, length * 0.8, size * 0.54, 0.21, tint, 0.55, 0.76)
					if i < 4 and detail >= 1.0:
						_stem(st, c, c + _around(i * 2.4, -3.3) * size * 0.17, size * 0.019, Color(0.07, 0.04, 0.02))
				if hyacinth and q % 2 == 0:
					_stem(st, c, c + Vector3.UP * size * 1.24, 0.005, green)
					for i in 12:
						leaf(st, c + Vector3.UP * size * (0.8 + i * 0.038), _around(i * 2.4, 0.42), size * 0.17, size * 0.15, 0.0, Color(0.28, 0.06, 0.80), 0.35)
		"fan":
			for j in 2:
				var axis := _around(j * PI, 4.0) * size * 0.34
				_stem(st, Vector3.DOWN * 0.018, axis, 0.0034, green)
				for i in 7:
					var hub := axis * (0.17 + 0.135 * i)
					var spread := rng.randf_range(0.22, 0.35) * size
					var tone := green * rng.randf_range(0.8, 1.2)
					for sign_: float in [-1.0, 1.0]:
						var dir := _around(i * 1.57, 0) * sign_
						var side := dir.cross(Vector3.UP)
						for k in (7 if detail >= 1.0 else 3):
							var f := (k / (6.0 if detail >= 1.0 else 2.0) - 0.5) * 1.7
							var tip := hub + (dir * cos(f) + side * sin(f) + Vector3.UP * 0.35) * spread
							var rim := side * (0.002 if detail >= 1.0 else 0.006)
							for point: Vector3 in [hub - rim, hub + rim, tip + rim, hub - rim, tip + rim, tip - rim]:
								_dot(st, point, Vector3.UP, tone)
		_: # sword plant
			for i in 14:
				var d := _around(i * 2.4, 0.68 + 0.14 * i).normalized()
				var length := size * rng.randf_range(1.0, 1.7)
				var tint := green * rng.randf_range(0.8, 1.2)
				_stem(st, Vector3.DOWN * 0.018, d * length * 0.27, 0.004, tint)
				leaf(st, d * length * 0.26, d, length * 0.74, size * 0.19, 0.23, tint, 0.24, 0.94)
	return _commit(st, false)

func _lily_pad(st: SurfaceTool, centre: Vector3, r: float, green: Color) -> void:
	var n := 32 if detail >= 1.0 else 14
	var edge := Color(0.25, 0.054, 0.048)
	var hub := centre + Vector3.UP * 0.009
	for i in n:
		var a := _around(TAU * i / n, 0)
		var b := _around(TAU * (i + 1) / n, 0)
		var u := hub + a * r
		var v := hub + b * r
		var lip := Vector3.UP * (0.07 if i != 0 else 0.012)
		var end := Vector3.UP * (0.07 if i != n - 1 else 0.012)
		var outer := u + a * 0.018 + lip
		var next := v + b * 0.018 + end
		for p: Vector3 in [hub, u, v]: _dot(st, p, Vector3.UP, green * (0.92 if i % 2 else 1.0))
		for p: Vector3 in [u, outer, next, u, next, v]: _dot(st, p, a, edge.lerp(green, 0.36))
		if detail >= 1.0 and i % 2 == 0:
			var ridge := u - a * r * 0.12 - Vector3.UP * 0.024
			for p: Vector3 in [hub, ridge, u, hub, u - Vector3.UP * 0.016 + b * 0.01, ridge]:
				_dot(st, p, Vector3.DOWN, edge)

## Fungi of one species, growing together. Ground fungi stand on stems that enter the soil; shelf fungi
## are half discs whose back edge lies inside the wood: z = 0 is the bark, z > 0 is open air.
func mushroom(style: String, s: float, c: Color) -> ArrayMesh:
	var pale := Color(0.62, 0.55, 0.42)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var next := rng.randi()
	if style in ["shelf", "oyster"]:
		# An overlapping fan with a compact attachment on curved bark.
		var oyster := style == "oyster"
		var count := rng.randi_range(5, 8)
		for m in count:
			var r := s * rng.randf_range(0.018, 0.033)
			var a := 2.4 * m
			var foot := Vector3(sin(a) * 0.013, (m - count * 0.5) * 0.008 + cos(a) * 0.003, -0.002) * s
			var tone := Color(0.81, 0.042, 0.14).lerp(Color(0.89, 0.22, 0.21), rng.randf() * 0.75) if oyster else c
			_bracket(st, foot, r, tone, pale, rng.randf_range(0.15, 0.42), a, oyster)
		rng.seed = next
		return _commit(st, false)
	for m in rng.randi_range(3, 6):  # fungi come in groups
		var at := _around(m * 2.4 + rng.randf(), 0) * 0.020 * s * m
		var q := s * rng.randf_range(0.6, 1.2)
		var lean := _around(rng.randf() * TAU, 0) * rng.randf_range(0.0, 0.16)
		match style:
			"coral":
				# Connect each fork to the tip ring of its parent.
				for i in 5:
					var foot := at + Vector3.DOWN * 0.01
					var joint := at + _around(i * 2.4, 2.3) * 0.013 * q
					var tint := pale.lerp(c, 0.30)
					_coral(st, foot, joint, 0.0055 * q, 0.0028 * q, tint, tint)
					for j in (3 if detail >= 1.0 else 2):
						var end := joint + _around(j * 2.1 + i, rng.randf_range(1.6, 3.3)) * q * 0.010
						_coral(st, joint, end, 0.0028 * q, 0.0006 * q, tint, Color(0.025, 0.076, 0.81))
			"hair":
				var cap := at + (lean + Vector3.UP) * 0.064 * q
				var black := Color(0.026, 0.015, 0.010)
				_stem(st, at - Vector3.UP * 0.01, cap, 0.00055, black)
				if detail >= 1.0:
					_stem(st, cap, cap + _around(m, -0.85) * 0.022 * q, 0.00024, black)
				_turned(st, cap, [Vector2(0.0, -0.001), Vector2(0.011, -0.003), Vector2(0.008, 0.0025), Vector2(0.0, 0.004)], q, Color(0.38, 0.14, 0.04), pale)
			"cup":
				_turned(st, at, [Vector2(0.004, -0.02), Vector2(0.003, 0.013), Vector2(0.019, 0.026), Vector2(0.025, 0.047), Vector2(0.0235, 0.048), Vector2(0.017, 0.029), Vector2(0.0, 0.019)], q, Color(0.76, 0.135, 0.025), c.lerp(pale, 0.4), lean)
			"bell":
				_turned(st, at, [Vector2(0.0022,-0.014), Vector2(0.0014,0.033), Vector2(0.0013,0.064), Vector2(0.016,0.054), Vector2(0.012,0.067), Vector2(0.007,0.073), Vector2(0.0,0.075)], q, pale.lerp(c, 0.43), pale, lean)
			"garden":
				# Low, uneven cushions dotted with the pale swollen tips of the colony.
				for j in 7:
					var bulb := at + _around(j * 2.4, 0.0) * 0.0038 * j * q
					_turned(st, bulb, [Vector2(0.015, -0.012), Vector2(0.014, 0.009), Vector2(0.0, 0.022)], q * rng.randf_range(0.7, 1.25), pale.lerp(Color.WHITE, 0.06 * j), pale)
			"veil":
				_turned(st, at, [Vector2(0.014, -0.03), Vector2(0.011, 0.123), Vector2(0.022, 0.12), Vector2(0.017, 0.145), Vector2(0.009, 0.158), Vector2(0.003, 0.155), Vector2(0.0, 0.153)], q, Color(0.25, 0.20, 0.10), Color(0.42, 0.40, 0.34), lean)
				_lace(st, at + lean * 0.125 * q + Vector3(0, 0.125 * q, 0), 0.052 * q, 0.111 * q, Color(0.72, 0.69, 0.60))
			"zombie":
				if m > 0: break
				_ant_under_leaf(st, c)
			_: # yellow parasol, with a flared ring on the stipe
				_turned(st, at, [Vector2(0.006,-0.018), Vector2(0.003,0.031), Vector2(0.009,0.033), Vector2(0.003,0.036), Vector2(0.0025,0.064), Vector2(0.030,0.052), Vector2(0.027,0.058), Vector2(0.010,0.069), Vector2(0.005,0.073), Vector2(0.0,0.074)], q, Color(0.84,0.53,0.025), Color(0.69,0.50,0.07), lean)
	rng.seed = next
	return _commit(st, false)

func _coral(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, base: Color, tip: Color) -> void:
	var n := 5 if detail >= 1.0 else 3
	for i in n:
		var d := _around(TAU * i / n, 0)
		var e := _around(TAU * (i + 1) / n, 0)
		for v: Array in [[a,d,ra,base],[b,d,rb,tip],[a,e,ra,base],[a,e,ra,base],[b,d,rb,tip],[b,e,rb,tip]]:
			_dot(st, v[0] + v[1] * v[2], v[1], v[3])

## One shelf: grows out of the bark, thick at the wood, thin and wavy at the rim, striped above, pale below.
func _bracket(st: SurfaceTool, at: Vector3, r: float, c: Color, pale: Color, droop: float, wave: float, oyster: bool) -> void:
	var A := 14 if detail >= 1.0 else 5
	var rows := [[-0.35, 0.20], [0.0, 0.17], [0.3, 0.14], [0.55, 0.10], [0.8, 0.055], [1.0, 0.0]] if detail >= 1.0 else [[-0.35, 0.20], [0.5, 0.11], [1.0, 0.0]]
	var p := func(i: int, f: float, up: float) -> Vector3:
		var a := lerpf(-1.62, 1.62, float(i) / A)
		var R := r * (1.0 + 0.10 * sin(a * 5.0 + wave) + 0.05 * sin(a * 11.0 - wave))
		var wide := maxf(f, 0.0)
		if oyster:
			var y := up * r + r * (0.36 * wide * wide + 0.07 * wide * sin(a * 7.0 + wave))
			return at + Vector3(sin(a) * R * (0.18 + 0.82 * wide), y, R * (f * (0.57 + 0.66 * cos(a)) - 0.12))
		return at + Vector3(sin(a) * R * (wide if f > 0.0 else 0.0) + sin(a) * r * 0.55 * (1.0 - wide), up * r - droop * r * wide * wide * 0.5 + 0.05 * r * wide * sin(a * 6.0 + wave), cos(a) * R * wide + (f * r if f < 0.0 else 0.0) - r * 0.12 * (1.0 - wide))
	for i in A:
		for j in rows.size() - 1:
			var f0: float = rows[j][0]; var f1: float = rows[j + 1][0]
			var band := c * (0.55 + 0.6 * (j % 2)) if j < rows.size() - 2 else c.lerp(pale, 0.7)
			if oyster: band = c.lerp(pale, 0.32 * f1)
			elif j == 2: band = Color(0.12, 0.084, 0.064)
			var q := [p.call(i, f0, rows[j][1]), p.call(i + 1, f0, rows[j][1]), p.call(i, f1, rows[j + 1][1]), p.call(i + 1, f1, rows[j + 1][1])]
			var nr: Vector3 = (Vector3.UP + Vector3(0, 0, 0.4 * droop + 0.2)).normalized()
			for z: int in [0, 1, 2, 1, 3, 2]: _dot(st, q[z], nr, band)
			var u := [p.call(i, f0, -rows[j][1] * 0.5), p.call(i + 1, f0, -rows[j][1] * 0.5), p.call(i, f1, -rows[j + 1][1] * 0.5), p.call(i + 1, f1, -rows[j + 1][1] * 0.5)]
			for z: int in [0, 2, 1, 1, 2, 3]: _dot(st, u[z], Vector3(0, -0.9, 0.35).normalized(), (c.lerp(pale, 0.53) * (0.63 + 0.37 * (i % 2)) if oyster else pale * 0.82))

## The net skirt of a stinkhorn, open like lace.
func _lace(st: SurfaceTool, top: Vector3, wide: float, tall: float, c: Color) -> void:
	var n := 16 if detail >= 1.0 else 6
	var at := func(i: int, j: int) -> Vector3:
		var f := j / 5.0
		return top + _around(TAU * (i + 0.5 * (j % 2)) / n, 0) * wide * (0.18 + 0.82 * pow(f, 0.76)) + Vector3(0, -tall * f, 0)
	for i in n: for j in 5:
		_stem(st, at.call(i, j), at.call(i, j + 1), 0.00115, c)
		_stem(st, at.call(i, j), at.call(i - 1 if j % 2 == 0 else i + 1, j + 1), 0.00115, c)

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
	var neck := bite + Vector3(-0.003, -0.004, 0)
	var end := bite + Vector3(-0.010, -0.024, 0.003)
	_stem(st, neck, end, 0.00055, c * 0.44)
	for side: float in [-1.0, 1.0]:
		_stem(st, neck, bite + Vector3(-0.010, -0.002, side * 0.004), 0.00016, red)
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
	var L := 0.11; var curl := rng.randf_range(0.001, 0.010); var twist := rng.randf_range(-0.006, 0.006)
	var wide := rng.randf_range(0.020, 0.031)
	var base := Color.from_hsv(rng.randf_range(0.055, 0.105), rng.randf_range(0.42, 0.66), rng.randf_range(0.42, 0.66)).srgb_to_linear()
	var K := 6 if detail >= 1.0 else 2
	var q := func(t: float, o: float) -> Vector3: return Vector3(o * wide * pow(sin(clampf(t, 0.02, 0.985) * PI), 0.7) , -0.0007 + sin(t * PI) * (curl + absf(o) * 0.004 + o * twist * (t - 0.5)), (t - 0.5) * L)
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
