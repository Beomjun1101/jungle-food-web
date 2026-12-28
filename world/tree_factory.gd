class_name TreeFactory
extends RefCounted
## Grows tree, palm, vine and small-life meshes from the world seed, so every world has its own
## trees. The shaders then bend and colour each standing tree differently.

var rng := RandomNumberGenerator.new()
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

## Returns {trunk: Mesh, crown: Mesh, radius, height}
func tree(r: float, H: float, buttress: float, spread: float, cards: int, card_size: float) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 40 if buttress > 0.2 else (18 if r > 0.12 else 9)
	var R := 26 if buttress > 0.2 else 14
	var ph := rng.randf() * TAU
	var fins := rng.randi_range(4, 7)
	var fin_len := []
	for i in fins: fin_len.append(rng.randf_range(0.45, 1.3))
	for j in R + 1:
		var t := pow(float(j) / R, 1.7)
		var y := t * H - 0.6
		for i in N + 1:
			var a := TAU * i / N
			var w := (a + ph) / TAU * fins
			var fin := pow(absf(cos((w - roundf(w)) * PI)), 9.0) * float(fin_len[posmod(int(roundf(w)), fins)])
			var rr := r * (1.0 - 0.5 * t) + fin * buttress * exp(-maxf(y, 0.0) / (0.5 + buttress * 0.6))
			rr += _noise.get_noise_3d(cos(a) + ph, y * 0.6, sin(a)) * r * 0.22
			st.set_uv(Vector2(float(i) / N * maxf(1.0, roundf(r * 5.0)), y * 0.5))
			st.add_vertex(Vector3(cos(a) * rr, y, sin(a) * rr))
	for j in R:
		for i in N:
			var q := j * (N + 1) + i
			for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]: st.add_index(k)
	var count := (R + 1) * (N + 1)
	var blobs := []
	var perches := []
	var limbs := rng.randi_range(4, 7) if H > 10.0 else rng.randi_range(2, 4)
	for i in limbs:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / limbs
		var from := Vector3(0, H * rng.randf_range(0.62, 0.86) - 0.6, 0)
		var tip := from + Vector3(cos(a), rng.randf_range(0.35, 1.0), sin(a)) * spread * rng.randf_range(0.6, 1.0)
		var pts := []; var rad := []
		for k in 5:
			var u := k / 4.0
			pts.append(from.lerp(tip, u) + Vector3(0, sin(u * PI) * -0.12 * spread, 0) + Vector3(rng.randf(), rng.randf(), rng.randf()) * 0.08 * spread * u)
			rad.append(lerpf(r * 0.42, r * 0.08, u))
		count = _tube(st, count, pts, rad, 7)
		perches.append(pts[2] + Vector3(0, rad[2], 0))
		blobs.append([tip, spread * rng.randf_range(0.42, 0.7)])
	blobs.append([Vector3(0, H - 0.6, 0), spread * 0.6])
	return {"trunk": _commit(st), "crown": _crown(blobs, cards, card_size, H < 14.0), "radius": r, "height": H, "buttress": buttress, "perches": perches}

func _crown(blobs: Array, cards: int, size: float, layered := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector3.ZERO
	for b: Array in blobs: mid += b[0] / blobs.size()
	for i in cards:
		var b: Array = blobs[i % blobs.size()]
		var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.9 - 0.25, rng.randfn()).normalized()
		var c: Vector3 = b[0] + d * Vector3(1, 0.62, 1) * b[1] * rng.randf_range(0.35, 1.25)
		if layered: c = Vector3(b[0].x, b[0].y, b[0].z) * Vector3(rng.randf_range(0.2, 1.5), 1, rng.randf_range(0.2, 1.5)) + Vector3(rng.randfn(), rng.randfn() * 0.8 - 0.5, rng.randfn()) * b[1] * 0.75
		var face := (d * (0.7 if layered else 1.0) + Vector3(0, 0.3 if layered else 0.0, 0) + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, 0.7), rng.randf_range(-0.6, 0.6))).normalized()
		var x := face.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()).normalized()
		var y := face.cross(x)
		var s := size * rng.randf_range(0.7, 1.25)
		var q := rng.randi() % 4
		var uv0 := Vector2(q % 2, q / 2) * 0.5
		var n := (d * 0.7 + (c - mid).normalized() * 0.6 + face * 0.4).normalized()
		var bend := s * rng.randf_range(0.1, 0.28)
		var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			var p: Vector2 = corners[k]
			st.set_normal((n + (x * p.x + y * p.y) * 0.45).normalized())
			st.set_uv(uv0 + (p * 0.485 + Vector2(0.5, 0.5)) * 0.5)
			st.add_vertex(c + (x * p.x + y * p.y) * s * 0.5 - Vector3(0, bend * p.length_squared() * 0.5, 0))
	return _commit(st, false)

## Palms such as acai: thin ringed trunk and long feather leaves.
func palm(H: float, r: float, fan := false, stilt := false, green := Color(0.1, 0.2, 0.04)) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []; var rad := []
	for j in 22:
		var y := H * j / 21.0
		pts.append(Vector3(sin(y * 0.3) * 0.12, y - 0.4, cos(y * 0.23) * 0.12))
		rad.append(r * (1.25 - 0.4 * j / 21.0) * (1.0 + 0.07 * (j % 2)))
	var count := _tube(st, 0, pts, rad, 10)
	if stilt:  # a walking palm stands on a cone of roots
		for i in 11:
			var d := _around(i * TAU / 11 + rng.randf_range(-0.2, 0.2), 0)
			var y := rng.randf_range(0.7, 1.7)
			count = _tube(st, count, [Vector3(0, y, 0), d * 0.25 + Vector3(0, y * 0.6, 0), d * 0.5 + Vector3(0, -0.3, 0)], [0.04, 0.03, 0.022], 6)
	var lf := SurfaceTool.new()
	lf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := rng.randi_range(9, 13)
	for f in fronds:
		var a := TAU * f / fronds + rng.randf_range(-0.25, 0.25)
		var L := rng.randf_range(1.8, 3.0) * clampf(H / 7.0, 0.45, 1.3)
		if fan: _fan(lf, pts[-1], a, L, rng.randf_range(-0.2, 1.4), green)
		else: frond(lf, pts[-1], a, L, rng.randf_range(0.2, 1.15), green)
	return {"trunk": _commit(st), "crown": _commit(lf, false), "radius": r, "height": H, "buttress": 0.0, "perches": [pts[-1] + Vector3(0, 0.1, 0)]}

func frond(lf: SurfaceTool, base: Vector3, a: float, L: float, lift: float, green: Color) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	var spine := func(t: float) -> Vector3: return base + out * L * (t - 0.12 * t * t) + Vector3.UP * L * (lift * t - (0.55 + lift * 0.55) * t * t)
	for i in 26:
		var shade := rng.randf_range(0.8, 1.2)
		var t := 0.12 + 0.88 * i / 25.0
		var p: Vector3 = spine.call(t)
		var fwd: Vector3 = (spine.call(t + 0.02) - p).normalized()
		var up := side.cross(fwd).normalized()
		var len := L * 0.30 * sin(clampf(t * 1.08, 0.0, 1.0) * PI * 0.86 + 0.32) * rng.randf_range(0.88, 1.08)
		for s: float in [-1.0, 1.0]:
			var dir := (side * s * 0.85 + fwd * 0.5 - up * 0.22 + Vector3.DOWN * rng.randf_range(0.0, 0.25)).normalized()
			var wide := fwd * L * 0.016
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
		for k in 4:
			var t0 := k / 4.0; var t1 := (k + 1) / 4.0
			var p0 := base + out * lean * t0 * t0 + Vector3(0, h * (t0 - 0.3 * t0 * t0), 0)
			var p1 := base + out * lean * t1 * t1 + Vector3(0, h * (t1 - 0.3 * t1 * t1), 0)
			var w0 := side * sin(minf(1.0, t0 + 0.35) * PI * 0.98) ; var w1 := side * sin(minf(1.0, t1 + 0.35) * PI * 0.98)
			if k == 3: w1 = Vector3.ZERO
			for v: Vector3 in [p0 - w0, p0 + w0, p1 + w1, p0 - w0, p1 + w1, p1 - w1]: _dot(st, v, (Vector3.UP + out * 0.5).normalized(), col)
	if stems > 1:
		for s in stems: _stem(st, Vector3(sin(s * 2.4), 0, cos(s * 2.4)) * 0.05 * h_max, Vector3(sin(s * 2.4) * 0.1, 1, cos(s * 2.4) * 0.1) * h_max, 0.004 + 0.004 * h_max, c * 0.8)
	return _commit(st, false)

func _dot(st: SurfaceTool, v: Vector3, n: Vector3, c: Color) -> void:
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(Vector2(v.x + v.y * 0.3, v.z + v.y))
	st.add_vertex(v)

func _stem(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var f := (b - a).normalized()
	var x := f.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	var y := f.cross(x)
	for i in 5:
		var d0 := x * cos(TAU * i / 5) + y * sin(TAU * i / 5)
		var d1 := x * cos(TAU * (i + 1) / 5) + y * sin(TAU * (i + 1) / 5)
		for q: Array in [[a, d0, r], [b, d0, r * 0.7], [b, d1, r * 0.7], [a, d0, r], [b, d1, r * 0.7], [a, d1, r]]: _dot(st, q[0] + q[1] * q[2], q[1], c)

## One broad leaf or petal: curves down along its length and folds along its middle.
func leaf(st: SurfaceTool, base: Vector3, dir: Vector3, L: float, W: float, droop: float, c: Color, fold := 0.25, tip := 0.9) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.05: side = Vector3.RIGHT
	side = side.normalized()
	var N := 7
	for k in N:
		var row := []
		for t: float in [float(k) / N, float(k + 1) / N]:
			var p := base + dir * L * t + Vector3.DOWN * droop * L * t * t
			var w := W * 0.5 * pow(sin(clampf(0.06 + t * tip, 0.0, 1.0) * PI), 0.75)
			var up := side.cross((dir + Vector3.DOWN * droop * 2.0 * t).normalized()).normalized()
			row.append([p - side * w + up * w * fold, p, p + side * w + up * w * fold, up])
		var up: Vector3 = row[0][3]
		var dark := c * (0.8 + 0.12 * (k % 2)); dark.a = 1.0
		for v: Vector3 in [row[0][0], row[0][1], row[1][1], row[0][0], row[1][1], row[1][0]]: _dot(st, v, (up - side * 0.25).normalized(), dark if v != row[0][1] and v != row[1][1] else c * 1.15)
		for v: Vector3 in [row[0][1], row[0][2], row[1][2], row[0][1], row[1][2], row[1][1]]: _dot(st, v, (up + side * 0.25).normalized(), dark if v != row[0][1] and v != row[1][1] else c * 1.15)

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
				for i in 22:
					var f := i / 22.0
					leaf(st, top + Vector3(0, f * 0.13, 0), _around(i * 2.4, 1.0 + f * 2.0), 0.05 * (1.15 - f), 0.03, 0.0, col, 0.7)
		"rosette", "nest":
			var n := 22 if style == "rosette" else 13
			for i in n:
				var ring := float(i) / n
				leaf(st, Vector3(0, 0.02, 0), _around(i * 2.4, lerpf(0.5, 2.2, ring)), h * lerpf(1.0, 0.75, ring), h * (0.10 if style == "rosette" else 0.26), 0.5, green * lerpf(0.85, 1.15, ring), 0.6, 0.86)
			if style == "rosette":
				_stem(st, Vector3.ZERO, Vector3(0, h * 0.8, 0), 0.008, col * 0.7)
				for i in 26:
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
						for i in 40: leaf(st, top + Vector3(i % 9 * 0.012, 0, 0), _around(i * 2.4, rng.randf_range(0.4, 2.5)), 0.055, 0.004, 0.0, col, 0.0)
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

func mushroom(style: String, s: float, c: Color) -> ArrayMesh:
	var pale := Color(0.62, 0.55, 0.42)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in rng.randi_range(3, 7):  # fungi come in groups
		var at := _around(m * 2.4, 0) * 0.035 * s * m
		var q := s * rng.randf_range(0.6, 1.2)
		match style:
			"shelf":
				for i in 5: _turned(st, at + Vector3(0, i * 0.02 * q, 0), [Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.055, 0.010), Vector2(0.0, 0.014)], q * (1.1 - i * 0.12), c * (0.6 + 0.25 * (i % 3)), pale)
			"coral":
				for i in 16: _stem(st, at, at + _around(i * 2.4, rng.randf_range(1.2, 3.0)).normalized() * 0.06 * q, 0.003, c.lerp(Color(0.5, 0.42, 0.6), rng.randf()))
			"hair":
				for i in 7: _stem(st, at, at + _around(i * 2.4, 2.0).normalized() * 0.08 * q, 0.0008, Color(0.03, 0.02, 0.02))
				_turned(st, at + Vector3(0, 0.07 * q, 0), [Vector2(0.010, 0.0), Vector2(0.007, 0.005), Vector2(0.0, 0.007)], q, c, pale)
			"cup": _turned(st, at, [Vector2(0.004, 0), Vector2(0.004, 0.02), Vector2(0.02, 0.035), Vector2(0.025, 0.055), Vector2(0.018, 0.038), Vector2(0.0, 0.03)], q, c, c)
			"veil":
				_turned(st, at, [Vector2(0.012, 0), Vector2(0.012, 0.13), Vector2(0.022, 0.12), Vector2(0.018, 0.145), Vector2(0.0, 0.16)], q, Color(0.25, 0.20, 0.10), Color(0.42, 0.40, 0.34))
				for i in 26: _stem(st, at + Vector3(0, 0.125 * q, 0), at + Vector3(0, 0.03 * q, 0) + _around(i * TAU / 26, 0) * 0.06 * q, 0.0014, Color(0.45, 0.43, 0.37))
			"spike": _turned(st, at, [Vector2(0.002, 0), Vector2(0.0015, 0.05), Vector2(0.006, 0.055), Vector2(0.004, 0.075), Vector2(0.0, 0.08)], q, c, pale)
			_: _turned(st, at, [Vector2(0.005, 0), Vector2(0.0035, 0.05), Vector2(0.026, 0.047), Vector2(0.030, 0.053), Vector2(0.020, 0.066), Vector2(0.0, 0.073)], q, c, pale)
	return _commit(st, false)

func _turned(st: SurfaceTool, at: Vector3, prof: Array, s: float, top: Color, foot: Color) -> void:
	var N := 11
	for j in prof.size() - 1:
		var a: Vector2 = prof[j]; var b: Vector2 = prof[j + 1]
		var c := foot if j < 2 and prof.size() > 4 else top
		var nr := Vector2(b.y - a.y, a.x - b.x).normalized()
		for i in N:
			var d0 := _around(TAU * i / N, 0); var d1 := _around(TAU * (i + 1) / N, 0)
			for q: Array in [[d0, a], [d0, b], [d1, b], [d0, a], [d1, b], [d1, a]]: _dot(st, at + (q[0] * q[1].x + Vector3(0, q[1].y, 0)) * s, (q[0] * nr.x + Vector3(0, nr.y, 0)).normalized(), c)

func _fan(lf: SurfaceTool, base: Vector3, a: float, L: float, lift: float, c: Color) -> void:
	var hub := base + _around(a, lift).normalized() * L * 0.55
	_stem(lf, base, hub, 0.02, c * 0.8)
	for i in 22:
		var t := (i / 21.0 - 0.5) * 4.6
		var d := (_around(a, lift * 0.5).normalized() * cos(t) + _around(a + PI / 2, 0) * sin(t) + Vector3(0, 0.1, 0)).normalized()
		leaf(lf, hub, d, L * 0.5, 0.07 * L, 0.35, c, 0.2)

## A single dead leaf, curled by drying.
func dead_leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 0.11; var curl := rng.randf_range(-0.03, 0.04)
	for k in 5:
		var t0 := k / 5.0; var t1 := (k + 1) / 5.0
		for s: float in [-1.0, 1.0]:
			var q := func(t: float, o: float) -> Vector3: return Vector3(o * 0.026 * sin(t * PI) , 0.006 + curl * sin(t * PI * 1.3) + absf(o) * 0.010, (t - 0.5) * L)
			var v := [q.call(t0, 0.0), q.call(t0, s), q.call(t1, s), q.call(t0, 0.0), q.call(t1, s), q.call(t1, 0.0)]
			for p: Vector3 in v:
				st.set_uv(Vector2(0.25, 0.22) + Vector2(p.x, p.z) * 0.4)
				st.add_vertex(p)
	return _commit(st)

## Turned shape: mushrooms, fruit and termite mounds.
func lathe(profile: Array, sides: int, wobble := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size():
		for i in sides + 1:
			var a := TAU * i / sides
			var r: float = profile[j].x * (1.0 + wobble * _noise.get_noise_3d(cos(a) * 1.5, profile[j].y * 3.0, sin(a) * 1.5))
			st.set_uv(Vector2(float(i) / sides * 2.0, float(j) / profile.size()))
			st.add_vertex(Vector3(cos(a) * r, profile[j].y, sin(a) * r))
	for j in profile.size() - 1:
		for i in sides:
			var q := j * (sides + 1) + i
			for k: int in [q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]: st.add_index(k)
	return _commit(st)
