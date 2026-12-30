extends RefCounted
## An entrance to an underground colony. The player, a worker and the lip of the tunnel
## use the same vertical profile. At the skirt the mesh continues below the soil.

const CELL := 3.8
const R := [0.0, 0.073, 0.103, 0.145, 0.22, 0.38, 0.6, 0.81, 1.0, 1.08]
const H := [0.04, 0.055, 0.159, 0.241, 0.246, 0.198, 0.112, 0.046, 0.0, -0.075]

static func height(r: float) -> float:
	for i in range(1, R.size()):
		if r <= R[i]: return lerpf(H[i - 1], H[i], inverse_lerp(R[i - 1], R[i], r))
	return H[-1]

static func surface(n: Dictionary, point: Vector3, base: float) -> float:
	var d := Vector2(point.x - n.p.x, point.z - n.p.z)
	if d.length_squared() > n.r * n.r: return base
	var raised: float = height(d.length() / n.r) * n.r * n.lift
	return maxf(base, n.p.y + d.dot(n.grade) + raised)

const SHADES := ["21120b", "31180e", "572914", "a95b2c", "c57c46", "b56a32", "a65a29", "8a4a29", "6d3a21", "492410"]
const SIDES := 26

static func make(seed_id: int, grain: Texture2D) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Pits inside the rim are darker than the fresh red soil brought up from the tunnel.
	var last := PackedVector3Array()
	for i in R.size():
		var ring := PackedVector3Array()
		for j in SIDES:
			var a := j * TAU / SIDES
			var r := float(R[i]) * (1.0 + sin(a * 3.0) * 0.032 + rng.randf_range(-0.035, 0.035))
			var y := float(H[i]) * (1.0 + 0.033 * sin(a * 6.0) + rng.randf_range(-0.047, 0.047))
			ring.append(Vector3(r * cos(a), y, r * sin(a)))
		if i > 0:
			for j in SIDES:
				var k := (j + 1) % SIDES
				var shade := rng.randf_range(0.82, 1.13)
				var a := Color(SHADES[i - 1]) * shade
				var b := Color(SHADES[i]) * shade
				_face(st, last[j], ring[j], ring[k], a, b, b)
				if i > 1: _face(st, last[j], ring[k], last[k], a, b, a)
		last = ring
	# Broken pellets, discarded stems and the occasional piece of a green leaf.
	for i in 210:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.18, 0.94)
		var p := Vector3(cos(a) * r, height(r), sin(a) * r)
		var w := 0.014 + 0.049 * pow(rng.randf(), 3.0)
		var c := Color("b86834").lerp(Color("d09054"), rng.randf()) * rng.randf_range(0.62, 1.09)
		var x := Vector3(sin(a), 0, -cos(a)) * w
		var z := Vector3(cos(a), -0.32, sin(a)) * w * 0.82
		var top := p + Vector3.UP * w * rng.randf_range(0.33, 0.88)
		if i % 11 == 1:
			x = (x + z * 0.3) * 2.2
			c = Color("69401f") if i % 3 else Color("7d942c")
			top = p + Vector3.UP * w * 0.37
		p -= Vector3.UP * w * 0.19
		_face(st, p - x, top, p + z, c, c * 1.13, c * 0.67)
		_face(st, p + z, top, p + x, c * 0.67, c * 1.13, c)
		_face(st, p + x, top, p - z, c, c * 1.13, c * 0.64)
		_face(st, p - z, top, p - x, c * 0.64, c * 1.13, c)
	st.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/ant_hill.gdshader")
	material.set_shader_parameter("grain", grain)
	material.set_shader_parameter("earth", preload("res://assets/textures/brown_mud_leaves_01_diff.jpg"))
	st.set_material(material)
	return st.commit()

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca); st.add_vertex(a)
	st.set_color(cb); st.add_vertex(b)
	st.set_color(cc); st.add_vertex(c)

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
