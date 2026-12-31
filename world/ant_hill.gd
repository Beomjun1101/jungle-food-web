extends RefCounted
## An entrance to an underground colony. The player, a worker and the lip of the tunnel
## use the same vertical profile. At the skirt the mesh continues below the soil.

const CELL := 3.8
const R := [0.0, 0.073, 0.103, 0.145, 0.22, 0.38, 0.6, 0.81, 1.0, 1.08]
const H := [0.04, 0.055, 0.159, 0.241, 0.246, 0.198, 0.112, 0.046, 0.0, -0.075]

## One immutable lookup per shared mesh. A point visits only triangles
## overlapping its grid cell. Store the barycentric coefficients at build
## time so walking and slope samples require no allocations or raycasts.
class Profile:
	const EXTENT := 1.2
	const WIDTH := 48
	var _cells: Array[PackedInt32Array] = []
	var _faces := PackedVector3Array()

	func _init() -> void:
		_cells.resize(WIDTH * WIDTH)

	static func _cell(x: float) -> int:
		return clampi(floori((x + EXTENT) * (WIDTH / (2.0 * EXTENT))), 0, WIDTH - 1)

	func add(a: Vector3, b: Vector3, c: Vector3) -> void:
		var u := b - a
		var v := c - a
		var area := u.x * v.z - u.z * v.x
		if absf(area) < 1e-10: return
		var index := _faces.size()
		_faces.append(Vector3(a.x, a.z, a.y))
		_faces.append(Vector3(v.z / area, -v.x / area, u.y))
		_faces.append(Vector3(-u.z / area, u.x / area, v.y))
		var left := _cell(minf(a.x, minf(b.x, c.x)))
		var right := _cell(maxf(a.x, maxf(b.x, c.x)))
		var top := _cell(minf(a.z, minf(b.z, c.z)))
		var bottom := _cell(maxf(a.z, maxf(b.z, c.z)))
		for row in range(top, bottom + 1):
			for col in range(left, right + 1):
				_cells[row * WIDTH + col].append(index)

	func sample(x: float, z: float, limit := 0x7fffffff) -> float:
		var highest := -INF
		for index: int in _cells[_cell(z) * WIDTH + _cell(x)]:
			if index >= limit: break
			var a := _faces[index]
			var u := _faces[index + 1]
			var s := (x - a.x) * u.x + (z - a.y) * u.y
			if s < -0.00001 or s > 1.00001: continue
			var v := _faces[index + 2]
			var t := (x - a.x) * v.x + (z - a.y) * v.y
			if t < -0.00001 or s + t > 1.00001: continue
			highest = maxf(highest, a.z + s * u.z + t * v.z)
		return highest

static func surface(n: Dictionary, point: Vector3, base: float) -> float:
	var d := Vector2(point.x - n.p.x, point.z - n.p.z)
	var radius: float = n.r
	if d.length_squared() > radius * radius * Profile.EXTENT * Profile.EXTENT: return base
	var profile: Profile = n.profile
	var raised := profile.sample(d.x / radius, d.y / radius) * radius * float(n.lift)
	return maxf(base, n.p.y + d.dot(n.grade) + raised)

const SHADES := ["21120b", "31180e", "572914", "a95b2c", "c57c46", "b56a32", "a65a29", "8a4a29", "6d3a21", "492410"]
const SIDES := 26

static func make(seed_id: int, grain: Texture2D, profile := Profile.new()) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Pits inside the rim are darker than the fresh red soil brought up from the tunnel.
	var last := PackedVector3Array()
	var last_tints := PackedColorArray()
	for i in R.size():
		var ring := PackedVector3Array()
		for j in SIDES:
			var a := j * TAU / SIDES
			var r := float(R[i]) * (1.0 + sin(a * 3.0) * 0.032 + rng.randf_range(-0.035, 0.035))
			var y := float(H[i]) * (1.0 + 0.033 * sin(a * 6.0) + rng.randf_range(-0.047, 0.047))
			ring.append(Vector3(r * cos(a), H[0] if i == 0 else y, r * sin(a)))
		if i > 0:
			# Share the same shade on each side of a join at the lip.
			var tints := PackedColorArray()
			for j in SIDES: tints.append(Color(SHADES[i]) * rng.randf_range(0.82, 1.13))
			for j in SIDES:
				var k := (j + 1) % SIDES
				_face(st, profile, last[j], ring[j], ring[k], last_tints[j], tints[j], tints[k])
				if i > 1: _face(st, profile, last[j], ring[k], last[k], last_tints[j], tints[k], last_tints[k])
			last_tints = tints
		else:
			last_tints.resize(SIDES)
			last_tints.fill(Color(SHADES[0]))
		last = ring
	# Broken pellets, discarded stems and the occasional piece of a green leaf.
	var soil_end := profile._faces.size()
	for i in 210:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.18, 0.94)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var w := 0.014 + 0.049 * pow(rng.randf(), 3.0)
		var c := Color("b86834").lerp(Color("d09054"), rng.randf()) * rng.randf_range(0.62, 1.09)
		var x := Vector3(sin(a), 0, -cos(a)) * w
		var z := Vector3(cos(a), 0, sin(a)) * w * 0.82
		p.y = profile.sample(p.x, p.z, soil_end)
		var top := p + Vector3.UP * w * rng.randf_range(0.33, 0.88)
		if i % 11 == 1:
			x = (x + z * 0.3) * 2.2
			c = Color("69401f") if i % 3 else Color("7d942c")
			top = p + Vector3.UP * w * 0.37
		# Follow the slope around the whole outline, including the shoulder.
		# Each clod has a broken crown rather than four planes ending in a spike.
		var foot := PackedVector3Array()
		var rim := PackedVector3Array()
		var edge_uv := PackedVector2Array()
		var rim_uv := PackedVector2Array()
		var sides := 6 if w > 0.022 or i % 11 == 1 else 5
		var rise := top.y - p.y
		for j in sides:
			var angle := TAU * j / sides + 0.18 * sin(i * 5.0 + j)
			var radial := (z * sin(angle) - x * cos(angle)) * (1.0 + 0.13 * sin(i + j * 4.0))
			var edge := p + radial
			edge.y = profile.sample(edge.x, edge.z, soil_end) - w * 0.20
			var shoulder := p + radial * (0.49 + 0.10 * cos(i + j * 2.0))
			shoulder.y = profile.sample(shoulder.x, shoulder.z, soil_end) + rise * (0.68 + 0.12 * sin(i + j * 3.0))
			foot.append(edge)
			rim.append(shoulder)
			# Unroll the skin from the crown out to the base. A top-down
			# projection alone stretches specks into stripes on steep faces.
			var direction := Vector2(radial.x, radial.z).normalized()
			var crown := top.distance_to(shoulder)
			rim_uv.append(direction * crown - Vector2(shoulder.x - p.x, shoulder.z - p.z))
			edge_uv.append(direction * (crown + edge.distance_to(shoulder)) - Vector2(radial.x, radial.z))
		for j in sides:
			var k := (j + 1) % sides
			_face(st, profile, foot[j], rim[j], foot[k], c * 0.52, c, c * 0.52, edge_uv[j], rim_uv[j], edge_uv[k])
			_face(st, profile, foot[k], rim[j], rim[k], c * 0.52, c, c, edge_uv[k], rim_uv[j], rim_uv[k])
			_face(st, profile, rim[j], top, rim[k], c, c * 1.09, c, rim_uv[j], Vector2.ZERO, rim_uv[k])
	st.generate_normals()
	st.index()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/ant_hill.gdshader")
	material.set_shader_parameter("sediment", preload("res://assets/textures/sediment.png"))
	material.set_shader_parameter("grain", grain)
	material.set_shader_parameter("earth", preload("res://assets/textures/brown_mud_leaves_01_diff.jpg"))
	st.set_material(material)
	return st.commit()

static func _face(st: SurfaceTool, profile: Profile, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	profile.add(a, b, c)
	st.set_uv(ua); st.set_color(ca); st.add_vertex(a)
	st.set_uv(ub); st.set_color(cb); st.add_vertex(b)
	st.set_uv(uc); st.set_color(cc); st.add_vertex(c)

## A folded blade at the cutting end of an Atta trail. Unequal scallops hollow the
## margin but leave the lighter central vein intact. Length is in metres.
static func forage_leaf(grain: Texture2D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := Color("578623")
	st.set_color(tint if Plain.light() else tint.srgb_to_linear())
	for i in 41:
		var u := i / 40.0
		var center := Vector3(sin(u * PI) * 0.003, 0.0006 + u * u * 0.005, 0.017 - u * 0.091)
		var span := maxf(0.0008, 0.023 * sin(PI * u))
		for side: float in [-1.0, 0.0, 1.0]:
			var notch := 0.0
			for bite: float in ([0.25, 0.36, 0.51] if side > 0.0 else [0.2, 0.31, 0.63, 0.74]):
				notch = maxf(notch, sqrt(maxf(0.0, 1.0 - pow((u - bite) / 0.082, 2.0))))
			var width := maxf(0.0005, span - notch * 0.009)
			# Keep the veins continuous across a bite, right up to the severed edge.
			st.set_uv(Vector2(side * width / span, u))
			st.add_vertex(center + Vector3(side * width, absf(side) * width * (0.1 + 0.06 * sin(u * 20.0)), 0))
		if i > 0:
			for j in 2:
				var k := (i - 1) * 3 + j
				for index: int in [k, k + 3, k + 1, k + 1, k + 3, k + 4]: st.add_index(index)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/litter.gdshader")
	m.set_shader_parameter("grain", grain)
	st.set_material(m)
	return st.commit()
