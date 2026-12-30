extends RefCounted
## Hand-built at startup, shared across the whole forest. All lengths are in radii.
## A single surface per nest, and one more for its clutch or brood.
const BARK := Color("886043")
const STRAW := Color("c9a26b")
const MOSS := Color("78873e")
const DOWN := Color("827264")
var _tool := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()

func make(style: String) -> ArrayMesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rng.seed = hash(style)
	match style:
		"hollow": _hollow()
		"eggs", "speckled":
			for side: float in [-1.0, 1.0]:
				_egg(Vector3(side * 0.22, 0.19, side * 0.06), style == "speckled")
		"chicks":
			_chick(Vector3(0.27, 0.0, 0.0), 0.45)
			_chick(Vector3(-0.28, -0.08, -0.03), -0.8)
		"eaglet": _chick(Vector3.ZERO, 0.25, true)
		"eagle_egg": _egg(Vector3.UP * 0.19, false)
		_: _woven(style)
	if style in ["cup", "moss", "platform", "hollow", "eyrie"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/nest.gdshader")
		mat.set_shader_parameter("bark", preload("res://assets/textures/bark_brown_02_diff.jpg"))
		mat.set_shader_parameter("hollow", style == "hollow")
		_tool.set_material(mat)
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.95
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_tool.set_material(mat)
	_tool.generate_normals()
	_tool.index()
	return _tool.commit()

func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_tool.set_color(color)
	_tool.add_vertex(a)
	_tool.add_vertex(b)
	_tool.add_vertex(c)

func _join(a: Array, b: Array, col: Color, variation := 0.1) -> void:
	for i in a.size():
		var j := (i + 1) % a.size()
		var paint := col.lerp(Color.BLACK, _rng.randf() * variation)
		_tri(a[i], a[j], b[i], paint)
		_tri(b[i], a[j], b[j], paint)

func _twig(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var dir := (b - a).normalized()
	var u := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized() * r
	var v := dir.cross(u)
	var p := [a + u, a + v, a - u, a - v]
	var q := [b + u * 0.63, b + v * 0.63, b - u * 0.63, b - v * 0.63]
	_join(q, p, col)
	_tri(q[0], q[2], q[1], col)
	_tri(q[0], q[3], q[2], col)
	_tri(p[0], p[1], p[2], col)
	_tri(p[0], p[2], p[3], col)

static func _out(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

# The inner surface slopes down to a lined bowl. Irregular ribs, projecting stems
# and leaf fragments break the contour, especially when looking up from below.
func _woven(style: String) -> void:
	var flat := style in ["platform", "eyrie"]
	var green := style == "moss"
	var height := 0.47 if flat else 1.0
	var husk := BARK.lerp(MOSS, 0.8) if green else BARK
	var previous := []
	for pair: Vector2 in [Vector2(0.01, -0.08), Vector2(0.58, 0.12), Vector2(0.93, 0.55), Vector2(1, 0.94), Vector2(0.74, 0.96), Vector2(0.47, 0.47), Vector2(0.01, 0.42)]:
		var ring := []
		for i in 18:
			var a := TAU * i / 18.0
			ring.append(_out(a) * (pair.x * (1.0 + sin(a * 5.0) * 0.05)) + Vector3.UP * (pair.y * height + cos(a * 3.0) * pair.x * 0.05))
		if not previous.is_empty(): _join(previous, ring, husk.lerp(STRAW, pair.y * 0.36), 0.36)
		previous = ring
	# Thread narrow arcs around the rim and along the inner wall.
	for i in 58:
		var a := i * 2.4
		var start := _rng.randf_range(0.35, 1.03)
		var pitch := _rng.randf_range(-0.12, 0.12)
		var last := Vector3.ZERO
		var straw := STRAW.lerp(husk, _rng.randf()).darkened(_rng.randf_range(0.0, 0.51))
		for j in 4:
			var t := clampf(start + j * pitch, 0.34, 1.04)
			var radius := (0.24 + t * 0.50) if i % 3 == 0 else (0.56 + 0.47 * sin(t * PI * 0.50))
			var step_ := a + j * 0.43
			var p := _out(step_) * radius + Vector3.UP * (height * t + 0.055 * sin(5 * step_))
			if j > 0:
				var v := _out(step_) * 0.016 + Vector3.UP * 0.026
				_tri(last - v, last + v, p + v, straw)
				_tri(last - v, p + v, p - v, straw)
			last = p
	for i in (68 if flat else 84):
		var a := i * 2.4
		var t := _rng.randf_range(0.04, 1.0)
		var h := t * height
		var p := _out(a) * (0.47 + 0.49 * sin(t * PI * 0.55)) + Vector3.UP * h
		var dir := _out(a + 1.57 + _rng.randf_range(-0.28, 0.28))
		dir.y = _rng.randf_range(-0.27, 0.27)
		var wide := _rng.randf_range(0.22, 0.6) * (1.38 if flat else 1.0)
		var start := p - dir * wide
		var end := p + dir * wide
		var col := husk.lerp(STRAW, _rng.randf_range(0.0, 0.88)).lerp(Color.BLACK, _rng.randf_range(0.0, 0.38))
		var thick := _rng.randf_range(0.025, 0.064) if flat else _rng.randf_range(0.032, 0.073)
		if flat:
			_twig(start, end, thick, col)
		else:
			# Strands curve back into the weave.
			var pull := _out(a) * wide * 0.46
			_twig(start - pull, p, thick, col)
			_twig(p, end - pull * 0.6, thick, col)
		if i % (2 if green else 6) == 0:
			var leaf := p + _out(a) * 0.075
			var tip := leaf + dir * 0.36 + Vector3.UP * 0.12
			var tint := MOSS.lerp(STRAW, _rng.randf() * (0.27 if green else 0.7))
			_tri(leaf, leaf + dir * 0.17 + Vector3.UP * 0.17, tip, tint)
			_tri(leaf, tip, leaf + dir * 0.16 - Vector3.UP * 0.09, tint.darkened(0.18))
	# Crossing braces support the whole bundle from beneath the bough.
	for i in 7:
		var d := _out(i * 2.4)
		_twig(-d * 0.83 + Vector3.UP * 0.26 * height, d * 0.7 - Vector3.UP * 0.04, 0.073, BARK.darkened(0.28))

# The old broken branch projects from the bark. Its split lip gives the bird
# somewhere to land. The deep end is closed, even when looking directly inside.
func _hollow() -> void:
	var previous := []
	for part: Vector3 in [Vector3(2.0, -1.2, 0.65), Vector3(1.6, 0.03, 0.88), Vector3(1.24, 0.59, 1.1), Vector3(1.0, 0.58, 1.42), Vector3(0.84, 0.33, 0.48), Vector3(0.55, 0.23, 0.16), Vector3(0.01, 0.22, 0.04)]:
		var ring := []
		for i in 18:
			var a := i * TAU / 18
			var r := part.x * (1.0 + 0.05 * sin(a * 7) + 0.1 * sin(a * 3))
			ring.append(Vector3(cos(a) * r, sin(a) * r * 1.24, part.y + cos(5.0 * a) * 0.07 * r))
		if not previous.is_empty(): _join(previous, ring, BARK * part.z, 0.32)
		previous = ring
	for i in 19:
		var a := i * TAU / 19
		var dir := Vector3(cos(a), sin(a) * 1.24, 0) * (1.0 + 0.05 * sin(a * 7) + 0.1 * sin(a * 3))
		_twig(dir * 1.64 - Vector3.BACK * 0.39, dir * 1.20 + Vector3.BACK * 0.5, 0.115, BARK.darkened(_rng.randf_range(0.12, 0.51)))
	_twig(Vector3(0, -1.6, -0.25), Vector3(0.01, -1.36, 1.58), 0.29, BARK)
	_twig(Vector3(0, -1.48, 0.72), Vector3(0.46, -1.34, 1.31), 0.13, BARK.lightened(0.1))

func _ball(at: Vector3, radii: Vector3, color: Color, egg := false, spots := false) -> void:
	var previous := []
	var sides := 12 if egg else 9
	for i in 8:
		var a := lerpf(-1.56, 1.56, i / 7.0)
		var ring := []
		for j in sides:
			var radial := cos(a) * (1.0 - 0.13 * sin(a) if egg else 1.0)
			var p := (_out(j * TAU / sides) * radial + Vector3.UP * sin(a)) * radii
			if egg: p = p.rotated(Vector3.RIGHT, 1.1).rotated(Vector3.UP, 0.38)
			ring.append(at + p)
		if not previous.is_empty():
			_join(previous, ring, color, 0.08)
			if spots:
				for j in sides:
					if _rng.randf() < 0.14:
						var pos: Vector3 = ring[j].lerp(previous[j], 0.6)
						var dir := (pos - at).normalized()
						var side := dir.cross(Vector3.UP).normalized()
						var up := dir.cross(side)
						pos += dir * 0.004
						_tri(pos + side * 0.02, pos + up * 0.024, pos - side * 0.018, BARK)
		previous = ring

func _egg(at: Vector3, spots: bool) -> void:
	_ball(at, Vector3(0.18, 0.26, 0.18), Color("e9e6cf"), true, spots)

func _chick(at: Vector3, yaw: float, pale := false) -> void:
	var front := Vector3.BACK.rotated(Vector3.UP, yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var head := at + Vector3.UP * 0.53 + front * 0.09
	var col := Color("cabfa6") if pale else DOWN.darkened(0.16)
	_ball(at + Vector3.UP * 0.22, Vector3(0.30, 0.34, 0.31), col.darkened(0.21))
	_ball(head, Vector3(0.24, 0.245, 0.23), col)
	for i in 16:
		var feather := head + _out(i * 0.9) * 0.105 + Vector3.UP * 0.18
		var tip := feather + Vector3.UP * _rng.randf_range(0.04, 0.10) - front * 0.085
		_twig(feather, tip, 0.022, col.lightened(_rng.randf_range(0.0, 0.18)))
	for side: float in [-1.0, 1.0]:
		_ball(at + Vector3.UP * 0.24 + right * side * 0.22, Vector3(0.125, 0.22, 0.18), col.darkened(0.39))
		var eye := head + right * side * 0.172 + front * 0.14 + Vector3.UP * 0.039
		_ball(eye, Vector3.ONE * 0.043, Color("1f1816"))
		_ball(eye + (right * side + front + Vector3.UP).normalized() * 0.038, Vector3.ONE * 0.01, Color("d2cbb4"))
	var gape := head + front * 0.18
	var a := gape + right * 0.14
	var b := gape - right * 0.14
	var tip := gape + front * 0.225 + Vector3.UP * 0.18
	var under := gape + front * 0.22 - Vector3.UP * 0.036
	_tri(a, b, tip, Color("f2a631"))
	_tri(a, under, b, Color("ed9027"))
	_tri(a, tip, under, Color("a8422f"))
	_tri(b, under, tip, Color("ba5233"))
