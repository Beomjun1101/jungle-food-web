class_name Decay
extends Node3D
## What works on a dead body, for all to see: flies at once, then beetles and ants, at last fungi,
## and the bones they leave behind. In water small bubbles of life rise instead of flies.

const FLIES := 16
const CRAWL := 14
static var _bones: ArrayMesh
static var _mushroom: ArrayMesh
static var _beetle: ArrayMesh
var flies := MultiMeshInstance3D.new()
var crawl := MultiMeshInstance3D.new()
var fungi := MultiMeshInstance3D.new()
var bones := MeshInstance3D.new()
var _wet := false

func setup(body: AnimalBody, wet: bool) -> void:
	_wet = wet
	var L := clampf(body.length, 0.06, 2.2)
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * clampf(0.010 + L * 0.004, 0.010, 0.018)
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://actors/flies.gdshader")
	fm.set_shader_parameter("reach", 0.10 + L * 0.42)
	dot.material = fm
	_many(flies, dot, FLIES)
	flies.custom_aabb = AABB(Vector3.ONE * -L * 2.0, Vector3.ONE * L * 4.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([body.kind, body.length])
	if _beetle == null: _make()
	_many(crawl, _beetle, CRAWL)
	_many(fungi, _mushroom, CRAWL)
	for i in FLIES: flies.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(dice.randf(), dice.randf(), dice.randf())))
	for i in CRAWL:
		var at := Vector3(dice.randfn(0, 0.13), 0, dice.randf_range(-0.42, 0.42)) * L
		var s := clampf(0.010 + 0.006 * L, 0.008, 0.022) * dice.randf_range(0.6, 1.3)
		crawl.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * s), at + Vector3(0, s * 0.4, 0)))
		fungi.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * clampf(0.02 + 0.03 * L, 0.02, 0.07) * dice.randf_range(0.5, 1.2)), Vector3(dice.randfn(0, 0.16), 0, dice.randf_range(-0.45, 0.45)) * L))
	bones.mesh = _bones
	bones.scale = Vector3.ONE * L
	for n: GeometryInstance3D in [flies, crawl, fungi, bones]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)

func _many(to: MultiMeshInstance3D, m: Mesh, n: int) -> void:
	to.multimesh = MultiMesh.new()
	to.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	to.multimesh.mesh = m
	to.multimesh.instance_count = n

## gone: how much of the flesh is eaten. late: how far the bones have gone back into the ground.
func show_stage(at: Vector3, yaw: float, gone: float, late: float) -> void:
	position = at
	rotation.y = yaw
	flies.visible = not _wet and gone < 0.98
	flies.multimesh.visible_instance_count = clampi(int(4 + FLIES * gone * 3.0), 0, FLIES)
	crawl.visible = not _wet and gone > 0.06 and late < 0.4
	crawl.multimesh.visible_instance_count = clampi(int(CRAWL * gone * 2.0), 1, CRAWL)
	fungi.visible = not _wet and gone > 0.45
	fungi.scale = Vector3.ONE * smoothstep(0.45, 0.95, gone) * (1.0 - smoothstep(0.8, 1.0, late))
	if fungi.scale.x < 0.01: fungi.visible = false
	bones.visible = gone > 0.6
	bones.position.y = -bones.scale.x * 0.09 * smoothstep(0.35, 1.0, late) + bones.scale.x * 0.01

static func _paint(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _stick(st: SurfaceTool, a: Vector3, b: Vector3, r: float, s: float) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3(0.31, 0.87, 0.38)).normalized()
	var y := way.cross(x)
	for i in 6:
		var p := x * cos(TAU * i / 6) + y * sin(TAU * i / 6)
		var q := x * cos(TAU * (i + 1) / 6) + y * sin(TAU * (i + 1) / 6)
		for v: Array in [[p, a + p * r], [p, b + p * s], [q, a + q * r], [q, a + q * r], [p, b + p * s], [q, b + q * s]]:
			st.set_normal(v[0])
			st.add_vertex(v[1])

static func _ball(st: SurfaceTool, mid: Vector3, r: Vector3) -> void:
	for i in 6: for j in 10:
		var f := func(a: int, b: int) -> Vector3: return Vector3(sin(PI * a / 6) * cos(TAU * b / 10), cos(PI * a / 6), sin(PI * a / 6) * sin(TAU * b / 10))
		for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var n: Vector3 = f.call(i + k.x, j + k.y)
			st.set_normal((n / r).normalized())
			st.add_vertex(mid + n * r)

static func _make() -> void:
	# a skeleton lying on its side, one metre long, its head towards -z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var z := -0.30 + i * 0.055
		var at := Vector3(0.10 + 0.03 * sin(i * 0.5), 0.016, z)
		_ball(st, at, Vector3(0.014, 0.013, 0.020) * (1.0 if i < 10 else 1.0 - (i - 9) * 0.14))
	for i in 7:
		var z := -0.18 + i * 0.042
		var was := Vector3(0.10, 0.018, z)
		for k in range(1, 6):
			var a := k / 5.0 * 2.5
			var p := Vector3(0.10 - 0.085 * (1.0 - cos(a)), 0.018 + 0.085 * sin(a) * (1.0 - 0.06 * i), z + 0.025 * k / 5.0)
			_stick(st, was, p, 0.0065 - 0.0008 * k, 0.0057 - 0.0008 * k)
			was = p
	_ball(st, Vector3(0.075, 0.034, -0.385), Vector3(0.036, 0.034, 0.055))
	_ball(st, Vector3(0.060, 0.024, -0.448), Vector3(0.020, 0.020, 0.042))
	_stick(st, Vector3(0.045, 0.014, -0.37), Vector3(0.035, 0.010, -0.485), 0.009, 0.005)
	for leg: Array in [[-0.20, -0.24, -0.16], [-0.15, -0.10, -0.02], [0.14, 0.09, 0.18], [0.19, 0.24, 0.34]]:
		_stick(st, Vector3(0.06, 0.014, leg[0]), Vector3(-0.05, 0.016, leg[1]), 0.012, 0.009)
		_stick(st, Vector3(-0.05, 0.014, leg[1]), Vector3(-0.15, 0.010, leg[2]), 0.009, 0.006)
	st.set_material(_paint(Color(0.72, 0.66, 0.53), 0.8))
	_bones = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ball(st, Vector3(0, 0.1, 0.1), Vector3(0.36, 0.26, 0.52))
	_ball(st, Vector3(0, 0.06, -0.48), Vector3(0.20, 0.16, 0.18))
	for k: float in [-1.0, 1.0]: for z: float in [-0.2, 0.1, 0.4]: _stick(st, Vector3(k * 0.25, 0.0, z), Vector3(k * 0.62, -0.25, z * 1.4), 0.04, 0.02)
	st.set_material(_paint(Color(0.035, 0.025, 0.02), 0.25))
	_beetle = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stick(st, Vector3(0, -0.2, 0), Vector3(0.05, 0.8, 0), 0.09, 0.06)
	_ball(st, Vector3(0.05, 0.82, 0), Vector3(0.42, 0.20, 0.42))
	st.set_material(_paint(Color(0.80, 0.72, 0.58), 0.7))
	_mushroom = st.commit()
