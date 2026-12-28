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
		blobs.append([tip, spread * rng.randf_range(0.42, 0.7)])
	blobs.append([Vector3(0, H - 0.6, 0), spread * 0.6])
	return {"trunk": _commit(st), "crown": _crown(blobs, cards, card_size, H < 14.0), "radius": r, "height": H, "buttress": buttress}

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
func palm(H: float, r: float) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []; var rad := []
	for j in 22:
		var y := H * j / 21.0
		pts.append(Vector3(sin(y * 0.3) * 0.12, y - 0.4, cos(y * 0.23) * 0.12))
		rad.append(r * (1.25 - 0.4 * j / 21.0) * (1.0 + 0.07 * (j % 2)))
	_tube(st, 0, pts, rad, 10)
	var lf := SurfaceTool.new()
	lf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := rng.randi_range(9, 13)
	for f in fronds:
		var a := TAU * f / fronds + rng.randf_range(-0.25, 0.25)
		frond(lf, pts[-1], a, rng.randf_range(1.8, 3.0) * clampf(H / 7.0, 0.45, 1.3), rng.randf_range(0.2, 1.15))
	return {"trunk": _commit(st), "crown": _commit(lf, false), "radius": r, "height": H, "buttress": 0.0}

func frond(lf: SurfaceTool, base: Vector3, a: float, L: float, lift: float) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	var spine := func(t: float) -> Vector3: return base + out * L * (t - 0.12 * t * t) + Vector3.UP * L * (lift * t - (0.55 + lift * 0.55) * t * t)
	for i in 26:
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

func grass_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 34:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.004, 0.011)
		var b := out * rng.randf_range(0.0, 0.09)
		var h := rng.randf_range(0.12, 0.42)
		var lean := rng.randf_range(0.2, 1.1) * h
		var p := []
		for k in 4:
			var t := k / 3.0
			p.append(b + out * lean * t * t + Vector3(0, h * (t - 0.18 * t * t), 0))
		for k in 3:
			var w0 := side * (1.0 - k / 3.0); var w1 := side * (1.0 - (k + 1) / 3.0)
			for v: Vector3 in [p[k] - w0, p[k] + w0, p[k + 1] + w1, p[k] - w0, p[k + 1] + w1, p[k + 1] - w1]:
				st.set_normal((Vector3.UP + out * 0.4).normalized())
				st.set_uv(Vector2(0.25, 0.22))
				st.add_vertex(v)
	return _commit(st, false)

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
