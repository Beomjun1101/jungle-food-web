extends RefCounted
## Small plants grown in pairs of meshes. Sample the same shoot lengths and bearings
## for both views. Detail changes tessellation only, never the next plant's random seed.

var f: TreeFactory
var st := SurfaceTool.new()
var close: bool
var leaf_colour: Color
var phase: float

func _init(factory: TreeFactory, colour: Color, turn := 0.0) -> void:
	f = factory
	leaf_colour = colour
	phase = turn

func _begin() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	close = f.detail >= 1.0

func _dir(angle: float, rise := 0.0) -> Vector3:
	return Vector3(cos(angle), rise, sin(angle))

func _stem(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	if close and is_zero_approx(a.y) and b.y > r:
		_stalk(a, b, r, c)
	else:
		f._stem(st, a, b, r, c, true)

func _shoot(a: Vector3, b: Vector3, r: float, c: Color, sections := 4) -> void:
	if close and is_zero_approx(a.y) and b.y > r:
		_stalk(a, b, r, c)
	else:
		f._shoot(st, a, b, r, c, sections)

# A petiole seen from the soil needs a buried sheath, not an open cut end.
# The colour and radius follow the same sections around the whole stalk.
# U 17..18 marks longitudinal fibres on the near mesh only.
func _stalk(a: Vector3, b: Vector3, r: float, colour: Color) -> void:
	var axis := (b - a).normalized()
	var x := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	var y := axis.cross(x)
	var depth := maxf(r * 2.4, a.length() * 0.42)
	var skin := colour.lerp(Color(0.121, 0.061, 0.019), 0.68)
	var rings := [a + Vector3.DOWN * depth, a.lerp(b, 0.055), a.lerp(b, 0.19), a.lerp(b, 0.53), a.lerp(b, 0.96), b]
	var radii := [1.54, 1.16, 0.99, 0.84, 0.71, 0.0]
	var shades := [skin * 0.4, skin * 0.83, colour * 0.92, colour, colour, colour]
	var previous := []
	var ridges := [0.19, 0.12, 0.055, 0.02, 0.0, 0.0]
	const SIDES := 7
	for i in rings.size():
		var row := []
		for j in SIDES + 1:
			var u := float(j) / SIDES
			var angle := TAU * u
			var n := x * cos(angle) + y * sin(angle)
			var rib := sin(phase + 3.0 * angle + a.x * 12.0)
			var flare: float = 1.0 + rib * ridges[i]
			var pos: Vector3 = rings[i] + n * (r * radii[i] * flare)
			row.append([pos, n, shades[i] * (1.0 + 0.12 * rib), Vector2(17.0 + u, pos.y / (r * 14.0))])
			if i == 0 or j == 0: continue
			if i < rings.size() - 1:
				for v: Array in [previous[j - 1], row[j - 1], row[j]]:
					f._dot(st, v[0], v[1], v[2], v[3])
			for v: Array in [previous[j - 1], row[j], previous[j]]:
				f._dot(st, v[0], v[1], v[2], v[3])
		previous = row

# A slender ear, a bud or a fruit. The two ends close at the stalk and the tip.
func _bud(root: Vector3, axis: Vector3, r: float, colour: Color) -> void:
	var d := axis.normalized()
	var x := d.cross(Vector3(0.38, 0.91, 0.14)).normalized()
	var y := d.cross(x)
	var centre := root + axis * 0.48
	if not close:
		for p: Vector3 in [root, centre - x * r, centre + x * r, centre - x * r, root + axis, centre + x * r]:
			f._dot(st, p, Vector3.UP, colour)
		return
	var rims := [x, y, -x, -y]
	for i in 4:
		var a: Vector3 = rims[i]
		var b: Vector3 = rims[(i + 1) % 4]
		f._dot(st, root, -d, colour * 0.74)
		f._dot(st, centre + a * r, a, colour)
		f._dot(st, centre + b * r, b, colour)
		f._dot(st, root + axis, d, colour * 1.17)
		f._dot(st, centre + b * r, b, colour)
		f._dot(st, centre + a * r, a, colour)

# A folded blade. The edge curves with its midrib, the point is a single vertex.
func _blade(root: Vector3, axis: Vector3, width: float, bend: float, colour: Color, steps := 4, blunt := false) -> void:
	var across := axis.cross(Vector3.UP).normalized()
	var n := steps if close else 2
	var prev := []
	for i in n + 1:
		var t := float(i) / n
		var at := root + axis * t + Vector3.UP * bend * t * (1.0 - t)
		var tangent := (axis + Vector3.UP * bend * (1.0 - t * 2.0)).normalized()
		var side := across.rotated(tangent, 0.64 * t * sin(phase + root.y * 47.5))
		var up := side.cross(tangent)
		var w := width * 0.5 * (1.16 if not close else 1.0)
		# Narrow at the petiole, even on the broad paddle leaves.
		w *= pow(maxf(0.0, sin(PI * t)), 0.50 if blunt else 0.72)
		var tint := colour
		if close and root.y < width * 0.45:
			# A folded basal blade first wraps its stem. The oldest sheath
			# darkens near the soil and opens gradually into the green blade.
			var open := smoothstep(0.0, 0.35, t)
			w *= 0.58 + open * 0.42
			tint = colour.lerp(Color(0.088, 0.068, 0.018), 0.7 * (1.0 - open))
		if i == 0: w = width * 0.055
		var row := []
		for j in (3 if close else 2):
			var u := float(j - 1) if close else j * 2.0 - 1.0
			var p := at + (side * u + up * absf(u) * 0.263) * w
			row.append([p, (up - side * u * 0.20).normalized(), tint * (1.22 - 0.36 * absf(u) + 0.043 * t), Vector2(20.0 + u, t)])
			if i > 0 and j > 0:
				for v: Array in [prev[j - 1], row[j - 1], prev[j]]:
					f._dot(st, v[0], v[1], v[2], v[3])
				if i < n:
					for v: Array in [prev[j], row[j - 1], row[j]]:
						f._dot(st, v[0], v[1], v[2], v[3])
		prev = row

# Use the original number of samples per tuft, including the extra stem choices
# in tall grasses. Two nearby meshes may differ without shifting later plants.
func grass(k: Dictionary, h: float) -> ArrayMesh:
	_begin()
	var shoots := []
	var stems := 1 if h < 0.8 else f.rng.randi_range(2, 4)
	for i in clampi(int(34.0 / sqrt(k.w)), 12, 40):
		var angle := f.rng.randf() * TAU
		var width := f.rng.randf_range(0.78, 1.21)
		var base := f.rng.randf()
		var length := f.rng.randf_range(0.72, 1.0)
		if stems > 1:
			base = f.rng.randf()
			length = f.rng.randf_range(0.76, 1.04)
		var lean := f.rng.randf_range(0.72, 1.16)
		var tint := leaf_colour.lerp(Color(0.35, 0.31, 0.08), f.rng.randf() * 0.32) * f.rng.randf_range(0.82, 1.16)
		shoots.append({"a": angle, "w": width, "b": base, "length": length, "lean": lean, "c": tint})
	phase = shoots[0].a
	match k.id:
		"paspalum_conjugatum", "axonopus_compressus", "paspalum_repens": _runners(k.id, h, shoots)
		"olyra_latifolia", "pariana_radiciflora": _bamboo_grass(k.id, h, shoots)
		"guadua_weberbaueri": _thorn_bamboo(h, shoots)
		"gynerium_sagittatum", "oryza_glumaepatula": _reeds(k.id, h, shoots)
		"scleria_secans", "cyperus_odoratus": _sedges(k.id, h, shoots)
		"lasiacis_ligulata": _panic(h, shoots)
	return f._commit(st, false)

func _runners(id: String, h: float, shoots: Array) -> void:
	var water := id == "paspalum_repens"
	var carpet := id == "axonopus_compressus"
	var out := _dir(phase)
	var wide := (0.66 if water else 0.52) * h
	var cane := Color(0.22, 0.09, 0.064) if water else leaf_colour.lerp(Color(0.17, 0.086, 0.035), 0.53)
	var nodes := []
	for i in 5:
		var p := out * ((i - 2) * wide * 0.5) + _dir(phase + 1.57) * h * 0.043 * sin(i * 2.6)
		# Creeping stems root at the soil, with a slight bow between nodes.
		# Keep the floating water grass above the surface.
		p.y = h * (0.018 if water else 0.003)
		if i:
			var a: Vector3 = nodes.back()
			if close and not water:
				var mid := a.lerp(p, 0.48) + h * (Vector3.UP * 0.008 + _dir(phase + 1.57) * 0.014 * sin(phase + i))
				_stem(a, mid, h * 0.006, cane)
				_stem(mid, p, h * 0.005, cane * 0.88)
			else: _stem(a, p, h * (0.026 if water else 0.006), cane)
		nodes.append(p)
		if close and not water:
			_stem(p, p + Vector3.DOWN * h * 0.048, h * 0.007, cane * 0.65)
		elif close and i % 2 == 1: _bud(p, Vector3.DOWN * h * 0.051, h * 0.019, cane * 0.66)
	for i in (14 if close else 9):
		var q: Dictionary = shoots[i]
		var axis := _dir(q.a) * h * (0.62 if water else 0.544) * float(q.lean)
		axis.y = h * (0.44 if water else 0.26 if carpet else 0.40) * q.length
		# These runners sit right at eye level. Extra rows let the blade bend
		# around a passing animal without folding into sharp triangles.
		var steps := 9 if water else 7 if carpet else 6
		_blade(nodes[i % 5], axis, (0.089 if water else 0.126 if carpet else 0.055) * h * q.w, (0.764 if carpet or water else 0.96) * h, q.c, steps, carpet)
	var stem: Vector3 = nodes[2]
	var tip := stem + _dir(phase - 0.73, 0) * h * 0.15 + Vector3.UP * h * (0.647 if water else 0.52 if carpet else 0.594)
	_stem(stem, tip, h * 0.012, leaf_colour * 1.3)
	for i in (7 if water else 3 if carpet else 2):
		var p := tip.lerp(stem, 0.037 * i if water else 0.016 * i)
		var axis := _dir(phase + PI * i + 0.26 * i, 0.58 if carpet else 0.24) * h * (0.136 if water else 0.266)
		_bud(p, axis, 0.017 * h, Color(0.39, 0.33, 0.095))

func _bamboo_grass(id: String, h: float, shoots: Array) -> void:
	var shade := id == "pariana_radiciflora"
	for s in 2:
		var a := phase + s * 2.43
		var top := _dir(a, 0.0) * h * (0.26 if shade else 0.16)
		top.y = h * (0.509 if shade else 0.861) * (1.0 - 0.22 * s)
		_shoot(Vector3.ZERO, top, h * 0.013, leaf_colour * 0.79)
		for j in 6:
			var q: Dictionary = shoots[s * 6 + j]
			var p := top * (0.29 + j * 0.14)
			var length: float = h * q.length * (0.482 if shade else 0.321)
			var dir := _dir(a + j * PI + 0.32 * q.b, 0.26 + 0.24 * q.b)
			_blade(p, dir * length, length * 0.268 * q.w, length, q.c, 5, true)
	var start := _dir(phase + 1.2) * h * 0.086 if shade else _dir(phase, 0) * h * 0.16 + Vector3.UP * h * 0.861
	if shade:
		_stem(Vector3.ZERO, start + Vector3.UP * h * 0.065, 0.013 * h, leaf_colour)
		start.y = 0.065 * h
	_bud(start, Vector3.UP * h * 0.134, h * (0.034 if shade else 0.008), Color(0.47, 0.34, 0.103))
	if close:
		for i in 6:
			_bud(start + Vector3.UP * h * 0.017 * i, _dir(i * 2.4, 1.06) * h * (0.028 if shade else 0.041), h * (0.014 if shade else 0.010), Color(0.75, 0.61, 0.29))

func _thorn_bamboo(h: float, shoots: Array) -> void:
	var top := _dir(phase) * h * 0.153 + Vector3.UP * h
	var cane := leaf_colour.lerp(Color(0.28, 0.18, 0.075), 0.42)
	_shoot(Vector3.ZERO, top, h * 0.014, cane)
	for i in 6:
		var at := top * (0.18 + i * 0.151)
		var d := _dir(phase + i * 2.74)
		if close:
			_bud(at - Vector3.UP * h * 0.023, Vector3.UP * h * 0.046, h * 0.020, cane * 1.4)
			_bud(at, (d + Vector3.DOWN * 0.51) * h * 0.067, h * 0.009, Color(0.25, 0.11, 0.04))
		if i < 2: continue
		var end := at + (d + Vector3.UP * 0.345) * h * 0.157
		_stem(at, end, h * 0.0045, cane)
		for j in (4 if close else 3):
			var q: Dictionary = shoots[i * 4 + j]
			_blade(at.lerp(end, 0.46 + 0.18 * j), d.rotated(Vector3.UP, (j % 2 * 2 - 1) * 0.66) * (q.length * h * 0.145) + Vector3.DOWN * 0.026 * h, 0.037 * h * q.w, 0.189 * h, q.c, 3)

func _reeds(id: String, h: float, shoots: Array) -> void:
	var giant := id == "gynerium_sagittatum"
	var tip := Vector3.UP * h * (0.997 if giant else 0.994) + _dir(phase) * h * 0.065
	_shoot(Vector3.ZERO, tip, h * (0.013 if giant else 0.007), leaf_colour * 1.23)
	for i in (11 if close else 8):
		var q: Dictionary = shoots[i]
		var p := tip * (0.23 + i * 0.039 if giant else 0.022 + 0.05 * i)
		var a: float = phase + PI * i + 0.30 * q.b if giant else float(q.a)
		var axis := _dir(a) * h * (0.422 if giant else 0.327) * float(q.length)
		axis.y = h * (0.134 if giant else 0.327) * q.lean
		_blade(p, axis, h * q.w * (0.037 if giant else 0.023), h * (0.71 if giant else 0.863), q.c)
	var straw := Color(0.57, 0.434, 0.183)
	for i in (11 if close else 6):
		var p := tip * (0.687 + 0.022 * i if close else 0.687 + 0.042 * i)
		var a := _dir(phase + i * 2.4)
		if giant:
			_blade(p, (a * 0.083 + Vector3.UP * (0.146 - 0.007 * i)) * h, h * 0.031, h * 0.035, straw.lerp(Color(0.71, 0.649, 0.45), 0.33 + 0.22 * sin(i)), 2)
		else:
			_bud(p, (a * 0.107 + Vector3.UP * 0.053) * h, h * 0.014, straw.lerp(leaf_colour, i * 0.06))

func _sedges(id: String, h: float, shoots: Array) -> void:
	var flat := id == "cyperus_odoratus"
	var top := _dir(phase) * h * 0.043 + Vector3.UP * h * (0.557 if flat else 0.836)
	# A sedge has a three-sided culm.
	for i in 3:
		var a := _dir(phase + i * TAU / 3.0)
		var b := _dir(phase + (i + 1) * TAU / 3.0)
		var r := h * 0.012
		var base := Vector3.DOWN * r * 2.4
		for p: Vector3 in [base + a * r, base + b * r, top + b * r, base + a * r, top + b * r, top + a * r]:
			var t := 1.0 if p.y > 0.0 else 0.0
			var n := (p - base.lerp(top, t)).normalized()
			var norm := (n * 0.72 + (a + b) * 0.28).normalized()
			var colour := leaf_colour * 1.16 if t > 0.0 else leaf_colour.lerp(Color(0.09, 0.05, 0.013), 0.56)
			f._dot(st, p, norm, colour, Vector2(17.0 + (0.333 if n.dot(b) > 0.9 else 0.0), p.y / (r * 14.0)))
	for i in (12 if close else 7):
		var q: Dictionary = shoots[i]
		var bract := flat and i < 4
		var p := top if bract else top * (i * 0.055 if not flat else 0.0)
		var d := _dir(phase + i * 2.09 + q.b * 0.49, 0.06 if bract else 0.405 + q.b * 0.42)
		var length: float = h * q.lean * (0.293 if bract else 0.52 if flat else 0.39)
		_blade(p, d * length, h * 0.031 * q.w, length * 0.84, q.c)
	for i in (5 if close else 4):
		var at := top + _dir(phase + i * 2.4, 0.46 + 0.26 * i) * 0.075 * h
		_stem(top, at, h * 0.004, leaf_colour)
		var brown := Color(0.291, 0.139, 0.037)
		if flat and close:
			for j in 3:
				_bud(at, _dir(i + j * 2.094, 0.5) * h * 0.052, 0.014 * h, brown * (0.85 + j * 0.24))
		else:
			_bud(at, Vector3.UP * h * 0.049, h * 0.016, Color(0.65, 0.59, 0.416) if i % 2 == 0 and not flat else brown)

func _panic(h: float, shoots: Array) -> void:
	var brown := Color(0.155, 0.085, 0.034)
	var bend := _dir(phase) * 0.131 * h + Vector3.UP * h * 0.72
	var crown := bend + _dir(phase + 0.26, 1.13) * 0.23 * h
	var tip := crown + _dir(phase + 0.44, -0.52) * 0.195 * h
	_shoot(Vector3.ZERO, bend, h * 0.009, brown)
	_stem(bend, crown, h * 0.007, brown)
	_stem(crown, tip, h * 0.006, brown)
	for i in 11:
		var q: Dictionary = shoots[i]
		var at := bend * (0.193 + i * 0.097) if i < 8 else bend.lerp(crown, (i - 7) / 3.0)
		_blade(at, _dir(phase + PI * i + q.b, 0.041) * h * 0.262 * float(q.length), h * 0.068 * q.w, h * 0.156, q.c, 3)
	for i in 5:
		var p := crown.lerp(tip, 0.2 * i)
		var end := p + _dir(i * 2.4, -0.42) * (h * 0.076)
		_stem(p, end, h * 0.0024, brown)
		_bud(end, Vector3.DOWN * h * 0.037, h * 0.014, Color(0.021, 0.011, 0.026))

# Broad leaves use the same UV convention as TreeFactory.leaf. Lobes and windows
# are cuts in the blade itself, visible against the sky from either side.
func _lamina(base: Vector3, axis: Vector3, width: float, arch: float, colour: Color, kind: String) -> void:
	var side := axis.cross(Vector3.UP).normalized()
	var rows := 18 if close else 4
	var pierced := kind == "monstera_adansonii" and close
	var cane := kind == "dieffenbachia_seguine"
	var arrow := kind == "syngonium_podophyllum"
	var veins := kind == "miconia_crenata"
	var nest := kind == "anthurium_ernestii"
	if close:
		if veins: rows = 8
		elif nest: rows = 14
		elif pierced: rows = 24
	for s: float in [-1, 1]:
		var last := []
		for i in rows + 1:
			var t := float(i) / rows
			if nest and close: t = pow(t, 1.4)
			var at := base + axis * t + Vector3.UP * (arch * t * (1.0 - t))
			if nest:
				# Continue the folded blade below the crown. A separate cylindrical
				# stalk leaves an open cut rim visible between the leaves.
				var neck := 1.0 - smoothstep(0.0, 0.15, t)
				at -= (base + Vector3.UP * width * 0.15) * neck
			var up := side.cross(axis + Vector3.UP * arch * (1.0 - 2.0 * t)).normalized()
			var w := 0.5 * width
			if arrow: w *= 0.66 * (1.0 - t) + 0.44 * exp(-pow((t - 0.17) / 0.18, 2.0)) + 0.104 * sin(PI * t)
			elif nest: w *= pow(sin(PI * (0.09 + t * 0.91)), 0.69) * (0.48 + 0.93 * t)
			else: w *= pow(maxf(0, sin(PI * (0.13 + 0.87 * t))), 0.68 if cane else 0.57)
			# Round off the shoulders instead of cutting straight across the blade.
			w *= 0.10 + 0.90 * sqrt(clampf(t / (0.13 if cane else 0.09), 0.0, 1.0))
			if nest and t < 0.14: w = maxf(w, width * 0.075)
			if veins and close: w *= 0.95 + 0.05 * (i % 2)
			var cuts := [0.0, 1.0]
			if pierced:
				var opening := 0.0
				# Stagger the windows. Keep a strip of solid leaf between each
				# pair, rather than letting adjacent holes meet at one point.
				var start := 2 if s > 0 else 3
				var q := (i - start) % 6
				if i > start and i < start + 18 and q >= 1 and q <= 4:
					opening = (0.225 - 0.081 * t) * sqrt(1.0 - pow((q - 2.5) / 2.1, 2.0))
				var centre := 0.51 + 0.04 * sin(0.87 * i + s) - 0.036 * q
				cuts = [0.0, centre - opening, centre + opening, 1.0]
			elif close and cane: cuts = [0.0, 0.27, 0.52, 0.69, 1.0]
			elif close and veins: cuts = [0.0, 0.31, 0.425, 1.0]
			elif close and arrow: cuts = [0.0, 0.18, 0.70, 1.0]
			var next := []
			for j in cuts.size():
				var u: float = cuts[j]
				var p := at + (side * (u * s) + up * (0.25 * u - 0.17 * sin(PI * u))) * w
				if arrow or pierced:
					p -= axis * (0.38 if arrow else 0.18) * u * exp(-7.0 * t) * minf(t * 13.0, 1.0)
				if nest: p += up * w * u * 0.137 * sin(44 * t + s)
				var tint := colour * (0.80 + 0.20 * sin(PI * u) + 0.08 * cos(t * 12.2))
				if j == 0: tint = colour.lerp(Color(0.40, 0.51, 0.123), 0.45)
				if nest: tint = tint.lerp(Color(0.091, 0.054, 0.012), 0.88 * (1.0 - smoothstep(0.0, 0.21, t)))
				if cane and j > 0 and j < 4:
					var fleck := 0.5 + 0.5 * sin(phase + i * 5.0 + j * 7.1 + s)
					tint = colour.lerp(Color(0.53, 0.58, 0.263), clampf(0.72 + 0.7 * fleck - 0.38 * j, 0, 0.94))
				if veins and j == 2: tint *= 1.83
				if arrow and j == 1: tint *= 1.44
				next.append([p, (up - side * s * u * 0.30).normalized(), tint, Vector2(20.0 + s * u, t)])
				if i == 0 or j == 0 or (pierced and j == 2): continue
				var quad := [last[j - 1], next[j - 1], next[j], last[j]]
				var order := [0, 1, 3, 3, 1, 2] if s > 0 else [0, 3, 1, 3, 2, 1]
				if i == rows: order.resize(3)
				for k: int in order:
					var v: Array = quad[k]
					f._dot(st, v[0], v[1], v[2], v[3])
			last = next

# Use the original individual scan height as a scale reference. Only the round
# calathea retains its own scan. The other plants now have distinct structures.
func foliage(id: String, h: float) -> ArrayMesh:
	_begin()
	match id:
		"goeppertia_orbifolia":
			var at := _dir(phase) * 0.064 * h + Vector3.UP * 0.364 * h
			_stem(Vector3.ZERO, at, h * 0.012, leaf_colour)
			_blade(at, (_dir(phase) * 0.06 + Vector3.UP * 0.39) * h, h * 0.071, h * 0.087, leaf_colour * 1.46)
		"anthurium_clavigerum": _fingers(h)
		"anthurium_ernestii": _nest(h)
		"adiantum_latifolium", "selaginella_exaltata": _ferns(id, h)
		"miconia_crenata": _glory(h)
		_: _aroid(id, h)
	return f._commit(st, false)

func _aroid(id: String, h: float) -> void:
	var cane := id == "dieffenbachia_seguine"
	var vine := id == "monstera_adansonii"
	var top := Vector3.UP * h * (0.666 if cane else 0.491) + _dir(phase) * h * (0.047 if cane else 0.186 if vine else 0.37)
	_shoot(Vector3.ZERO, top, h * (0.029 if cane else 0.015), leaf_colour * 0.90)
	for i in 8:
		var u := i / 7.0
		var angle := phase + i * 2.4
		var root := top * (0.18 + u * 0.82)
		var node := root + _dir(angle, 0.29 + 0.97 * u).normalized() * h * (0.158 if cane else 0.339)
		var c := leaf_colour * (0.886 + 0.206 * u)
		_stem(root, node, h * (0.012 if cane else 0.009), c)
		var axis := _dir(angle, -0.435 + u * 0.676) * h * (0.466 if cane else 0.523)
		_lamina(node, axis, h * (0.243 if cane else 0.365 if vine else 0.384), h * 0.593, c, id)
		if close and cane:
			_bud(root - top * 0.043, top * 0.086, h * 0.039, leaf_colour * 1.41)
		elif close and i < 3:
			var foot := root * Vector3(1, 0, 1) - _dir(angle) * h * 0.10
			_stem(root, foot, h * 0.006, Color(0.14, 0.079, 0.04))

func _fingers(h: float) -> void:
	for i in 5:
		var u := i * 0.25
		var angle := phase + i * 2.4
		var root := Vector3.UP * 0.127 * h * u
		var palm := _dir(angle, 0.67 + 1.85 * u).normalized() * h * (0.68 + 0.19 * u)
		_shoot(root, palm, h * 0.0145, leaf_colour * 1.18)
		for j in range(-4, 5):
			var fraction := absf(j) / 4.0
			var length := h * (0.63 - 0.273 * fraction)
			var axis := _dir(angle + j * 0.484, 0.084 - 0.36 * fraction - 0.22 * (1.0 - u))
			_blade(palm, axis * length, length * 0.218, length * 0.55, leaf_colour * (0.86 + i * 0.072), 6)
	_stem(Vector3.ZERO, Vector3.UP * h * 0.154, h * 0.034, leaf_colour * 0.65)

func _nest(h: float) -> void:
	for i in 13:
		var u := i / 12.0
		var a := phase + i * 2.4
		var root := _dir(a) * 0.043 * h + Vector3.UP * h * (0.032 + 0.025 * u)
		var axis := _dir(a, 0.14 + 1.84 * u).normalized() * h * (0.916 - 0.24 * u)
		axis.y *= 0.618
		_lamina(root, axis, h * (0.196 + 0.049 * sin(2.3 * i)), h * (0.571 - 0.261 * u), leaf_colour * (0.83 + 0.44 * u), "anthurium_ernestii")
	var pole := _dir(phase, 1.4) * h * 0.216
	_stem(Vector3.ZERO, pole, h * 0.010, leaf_colour)
	_bud(pole, _dir(phase + 0.74, 0.019) * h * 0.235, h * 0.018, Color(0.164, 0.046, 0.059))

## At frog height the base of a shrub may occupy the entire view.
## Roll the bark around a branching, fluted root collar and bury its lower rim.
func _woody_base(foot: Vector3, top: Vector3, r: float, wood: Color) -> void:
	if not close:
		_stem(foot, top, r, wood)
		return
	# Radius in stem widths, height as a fraction of this individual shoot.
	var rings := [Vector2(1.75, -0.02), Vector2(1.17, 0.016), Vector2(1.0, 0.082),
		Vector2(0.91, 0.34), Vector2(0.82, 0.60), Vector2(0.75, 0.84), Vector2(0.70, 1.0)]
	for j in rings.size() - 1:
		for i in 10:
			for idx: int in [0, 2, 3, 0, 3, 1]:
				var band := j + idx / 2
				var k := i + idx % 2
				var a := TAU * k / 10.0
				var normal := _dir(-a)
				var ridge := cos(5 * a + phase)
				var radius: float = r * rings[band].x * (1.0 + ridge * [0.26, 0.13, 0.04, 0.0][mini(band, 3)])
				var pos := foot.lerp(top, rings[band].y) + normal * radius
				var stain: float = [0.38, 0.61, 0.88, 1.0][mini(band, 3)] * (1.0 + 0.14 * ridge)
				f._dot(st, pos, normal, wood * stain, Vector2(14.0 + k * 0.1, rings[band].y * 3.53))

func _glory(h: float) -> void:
	var wood := Color(0.196, 0.115, 0.049)
	var top := Vector3.UP * h * 0.882
	_woody_base(Vector3.ZERO, top, h * 0.0154, wood)
	for s in 4:
		var base := top * (0.26 + s * 0.095)
		var end := base + _dir(phase + s * 2.4, 1.36) * h * 0.283 if s != 3 else top
		if s != 3: _shoot(base, end, h * 0.009, wood, 3)
		for i in 3:
			var at := base.lerp(end, 0.27 + 0.36 * i)
			for j in 2:
				var d := _dir(phase + s * 2.4 + i * 1.57 + PI * j)
				var axis := d * (0.247 - 0.029 * i) + Vector3.UP * (0.098 * i - 0.062)
				_lamina(at, axis * h, h * 0.126, h * 0.187, leaf_colour, "miconia_crenata")
			if i == 1 and close:
				for j in 3:
					_bud(at, _dir(phase + j * 2.3, 0.95) * h * 0.046, 0.024 * h, Color(0.04, 0.024, 0.077))
		for j in 5:
			_bud(end, _dir(j * TAU / 5, 0.47) * h * 0.036, 0.016 * h, Color(0.72, 0.7, 0.54))

func _ferns(id: String, h: float) -> void:
	var fan := id == "adiantum_latifolium"
	var stem := Color(0.055, 0.022, 0.015) if fan else leaf_colour * 0.58
	for i in 5:
		var d := _dir(phase + i * 2.4)
		var tip := (d * (0.81 + 0.20 * sin(i)) + Vector3.UP * (0.54 + i * 0.101)) * h
		var base := tip * (0.48 if fan else 0.212) + Vector3.UP * h * (0.194 if fan else 0.12)
		_stem(Vector3.ZERO, base, h * 0.009, stem)
		_stem(base, tip, h * 0.007, stem)
		for j in range(5 if close else 3):
			var t := j * (0.21 if close else 0.39)
			var side := d.rotated(Vector3.UP, (1.0 if j % 2 == 0 else -1.0) * 1.23)
			var p := base.lerp(tip, t)
			var axis := (side + d * 0.26 + Vector3.DOWN * 0.16) * h * (0.39 - t * 0.16)
			if not fan: axis += d * h * 0.226 + Vector3.UP * h * 0.17
			if close:
				_stem(p, p + axis, h * 0.0048, stem)
				for m in 11:
					var at := p + axis * m * 0.10
					var q := axis.normalized() + d * (1.23 if m % 2 else -1.23)
					if not fan: q = axis.normalized() * 0.59 + d * (1.0 if m % 2 else -1.0)
					var w := h * (0.106 if fan else 0.081) * (1.0 - 0.035 * m)
					_blade(at, q.normalized() * w, w * (0.88 if fan else 0.74), w * 0.394, leaf_colour * (0.88 + (m % 3) * 0.132) if fan else leaf_colour.lerp(Color(0.174, 0.432, 0.085), 0.36 + (m % 3) * 0.175), 2, fan)
			else:
				_blade(p, axis, h * (0.147 if fan else 0.086), h * 0.065, leaf_colour)

# Keep the original paired-seed sequence (one stalk count and four measurements
# per stalk), so introducing a flower on a ginger never moves the next shrub.
func clump(id: String, h: float) -> ArrayMesh:
	_begin()
	var prayer := id == "goeppertia_lutea"
	var n := f.rng.randi_range(6, 9)
	for i in n:
		var a := i * 2.4 + f.rng.randf_range(-0.30, 0.30)
		var out := _dir(a)
		var root := out * 0.037 * h
		var y := f.rng.randf_range(0.35, 0.62)
		var rise := f.rng.randf_range(0.8, 2.2)
		var len := f.rng.randf_range(0.42, 0.6)
		var c := leaf_colour * (0.87 + 0.25 * y + 0.18 * sin(a))
		if prayer:
			var p := root + out * h * 0.118 + Vector3.UP * h * y
			_stem(root, p, h * 0.010, c)
			_blade(p, (out + Vector3.UP * (rise * 0.66 - 0.433)) * h * len * 0.71, h * 0.168, h * 0.462, c, 8, true)
		elif i < 4:
			var p := root + out * (h * 0.14) + Vector3.UP * h * (y + 0.094)
			_shoot(root, p, h * 0.012, c, 3)
			for j in 5:
				var at := root.lerp(p, 0.374 + 0.155 * j)
				var d := _dir(a + PI * j, 0.063 + rise * 0.087)
				_blade(at, d * h * len * 0.60, 0.070 * h, 0.277 * h, c, 3)
	if prayer:
		var spire := _dir(phase, 3.26) * h * 0.147
		_stem(Vector3.ZERO, spire, h * 0.011, leaf_colour * 1.16)
		for i in 7:
			_bud(spire + Vector3.UP * h * i * 0.016, _dir(i * PI, 1.58) * h * 0.04, h * 0.033, Color(0.251, 0.054, 0.018) * (1.0 + 0.065 * i))
	else:
		for j in 2:
			var offset := _dir(phase + j * 2.456) * h * 0.135
			var stalk := offset + Vector3.UP * h * 0.232
			_stem(offset, stalk, h * 0.008, leaf_colour * 0.633)
			for i in 9:
				var at := stalk - Vector3.UP * h * i * 0.013
				var fruit := Color(0.057, 0.012, 0.031) if i > 3 and i % 2 else Color(0.602, 0.054, 0.045)
				_bud(at, _dir(i * 2.40, 1.311) * h * 0.032, h * 0.016, fruit)
	return f._commit(st, false)

func shrub(id: String, h: float) -> ArrayMesh:
	_begin()
	var ant := id == "duroia_hirsuta"
	var wood := Color(0.144, 0.071, 0.031)
	var trunk := Vector3.UP * h * 0.627
	if ant: _woody_base(Vector3.ZERO, trunk, 0.021 * h, wood)
	for i in f.rng.randi_range(6, 9):
		var a := i * 2.4 + f.rng.randf()
		var from := trunk * (0.3 + i * 0.075) if ant else _dir(a) * 0.011 * h
		var top := _dir(a) * h * f.rng.randf_range(0.15, 0.55) + Vector3.UP * h * f.rng.randf_range(0.5, 1.0)
		var bend := from.lerp(top, 0.55) + Vector3.UP * h * (0.044 if ant else -0.034)
		if ant: _stem(from, bend, h * 0.009, wood)
		else: _woody_base(from, bend, h * 0.009, wood)
		_shoot(bend, top, h * 0.0068, wood, 3)
		for j in 11:
			var length := f.rng.randf_range(0.129, 0.195) * h
			var tint := leaf_colour * f.rng.randf_range(0.8, 1.2)
			var t := 0.124 + 0.087 * j
			if ant: t = 0.17 + (j / 2) * 0.166
			var at := bend.lerp(top, t)
			var dir := _dir(a + (j * PI + (j / 2) * 1.571 if ant else j * PI + t * 0.87), -0.38 + t * 0.58)
			_blade(at, dir * length, length * (0.46 if ant else 0.454), length * 0.71, tint, 6)
			if ant and j % 2 == 0 and close:
				_bud(at, (bend - top) * 0.142, 0.012 * h, wood.lerp(leaf_colour, 0.36))
		if not ant:
			for j in 2:
				var at := bend.lerp(top, 0.732 + 0.174 * j)
				var d := _dir(a + PI * j)
				var p := at
				for k in (4 if close else 2):
					var t := float(k + 1) / (4 if close else 2)
					var end := at + (Vector3.UP * t + d * 0.645 * t * t) * 0.089 * h
					_stem(p, end, h * 0.0063, Color(0.573, 0.542, 0.217))
					p = end
	return f._commit(st, false)

func tree_fern(h: float) -> ArrayMesh:
	_begin()
	var trunk := Color(0.14, 0.068, 0.025)
	for i in 3:
		_stem(Vector3.UP * (h * i / 3.0 - (0.30 if i == 0 else 0.0)), Vector3.UP * h * (i + 1) / 3.0, 0.085 - 0.012 * i, trunk)
	var top := Vector3.UP * h
	var n := f.rng.randi_range(9, 13)
	for i in n:
		var a := TAU * i / n + f.rng.randf_range(-0.25, 0.25)
		var length := f.rng.randf_range(1.1, 1.7)
		var lift := f.rng.randf_range(0.2, 1.0)
		var next := f.rng.randi()
		var d := _dir(a)
		var side := _dir(a + PI * 0.5)
		var last := top
		var count := 14 if close else 5
		for j in count:
			var t := float(j + 1) / count
			var at := top + length * (d * (t - 0.12 * t * t) + Vector3.UP * (lift * t - (0.55 + lift * 0.55) * t * t))
			var up := Vector3.UP + d * (1.24 * t - lift)
			var r := length * (0.012 - 0.007 * t)
			for p: Vector3 in [last - side * r, at - side * r, last + side * r, last + side * r, at - side * r, at + side * r]:
				f._dot(st, p, up.normalized(), leaf_colour * 1.34)
			if t > 0.118:
				var l := length * 0.27 * sin(0.33 + t * 2.65)
				for s: float in [-1, 1]:
					var axis := (side * s * 0.86 + d * 0.396 + Vector3.DOWN * (0.34 + t * 0.337)) * l
					_blade(at, axis, length * (0.038 if close else 0.106), l * 0.66, leaf_colour * (1.07 + 0.19 * sin(i * 3.92 + j)), 2)
			last = at
		if close:
			var foot := top - Vector3.UP * (0.069 + i * 0.028)
			_bud(foot, (d - Vector3.UP * 0.79) * 0.14, 0.039, trunk * 1.58)
		f.rng.seed = next
	return f._commit(st, false)
