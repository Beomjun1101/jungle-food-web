class_name CloseLife
extends Node3D
## What only very small or swimming animals see: single fallen leaves and twigs, ants on their
## way, and specks drifting in the river. Every leaf keeps its place in the world.

const SIDE := 30
const ANTS := 46
const WEEDS := 420
var game: Game
var _leaves := MultiMeshInstance3D.new()
var _twigs := MultiMeshInstance3D.new()
var _ants := MultiMeshInstance3D.new()
var _specks := MultiMeshInstance3D.new()
var _weeds := MultiMeshInstance3D.new()
var _at := Vector2i(1 << 30, 0)
var _origin := Vector2.INF
var _role := ""
var _cell := 0.12
var _way: Array = []          ## ants: {p, yaw, v}
var _rng := RandomNumberGenerator.new()
var _was_eating := false

func setup(g: Game) -> void:
	game = g
	_leaves.multimesh = _many(_leaf(), SIDE * SIDE, true)
	_twigs.multimesh = _many(_twig(), SIDE * SIDE / 6, true)
	_ants.multimesh = _many(_ant(), ANTS, false)
	_weeds.multimesh = _many(_weed(), WEEDS, true)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.011, 0.011)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://world/specks.gdshader")
	dot.material = sm
	_specks.multimesh = _many(dot, 260, false)
	for i in 260: _specks.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf()) * 4.0))
	_specks.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	for n: MultiMeshInstance3D in [_leaves, _twigs, _ants, _specks, _weeds]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n in [_leaves, _twigs] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _many(m: Mesh, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = m
	mm.instance_count = n
	return mm

func _stuff(rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	return m

## A dry leaf one metre long: pointed, folded along its rib, curling at the edge.
func _leaf() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 9
	for i in rows: for j in 5:
		var t := i / float(rows - 1)
		var u := (j - 2) / 2.0
		var wide := 0.23 * pow(sin(PI * pow(t, 0.8)), 0.7) + 0.006
		var rib := 1.0 - absf(u)
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(u, t))
		st.add_vertex(Vector3(u * wide, 0.05 * absf(u) + 0.10 * sin(t * PI) * (0.4 + 0.6 * rib) + 0.05 * u * sin(t * 5.0), t - 0.5))
	for i in rows - 1: for j in 4:
		var a := i * 5 + j
		for k: int in [a, a + 5, a + 1, a + 1, a + 5, a + 6]: st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/litter.gdshader")
	m.set_shader_parameter("grain", game.world.library.grain)
	st.set_material(m)
	return st.commit()

## One ribbon of river weed, one metre tall.
func _weed() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8: for side in 2:
		var t := i / 7.0
		st.set_color(Color.WHITE * lerpf(0.55, 1.1, t))
		st.set_uv(Vector2(side, t))
		st.add_vertex(Vector3((side - 0.5) * 0.045 * (1.0 - pow(t, 3.0)), t, 0))
	for i in 7:
		var a := i * 2
		for k: int in [a, a + 2, a + 1, a + 1, a + 2, a + 3]: st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/weed.gdshader")
	st.set_material(m)
	return st.commit()

func _twig() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.010
	c.bottom_radius = 0.018
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	c.material = _stuff(0.95)
	return c

func _ant() -> Mesh:
	var st := SurfaceTool.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.035, 0.015)
	m.roughness = 0.35
	for p: Array in [[-0.36, 0.17], [-0.02, 0.12], [0.36, 0.24]]:
		var s := SphereMesh.new()
		s.radius = p[1]
		s.height = p[1] * 2.0
		s.radial_segments = 8
		s.rings = 4
		st.append_from(s, 0, Transform3D(Basis.from_scale(Vector3(0.9, 0.8, 1.2)), Vector3(0, 0.22, p[0])))
	for side: float in [-1.0, 1.0]: for z: float in [-0.12, 0.0, 0.14]:
		var l := BoxMesh.new()
		l.size = Vector3(0.5, 0.03, 0.03)
		st.append_from(l, 0, Transform3D(Basis(Vector3.UP, z * 4.0 * side) * Basis(Vector3.BACK, -0.45 * side), Vector3(side * 0.26, 0.13, z)))
	st.set_material(m)
	return st.commit()

func step(dt: float) -> void:
	var p := game.player
	var on: bool = game.alive and p.role in ["frog", "piranha"]
	visible = on
	if not on: return
	if _role != p.role:
		_role = p.role
		_cell = 0.065 if _role == "frog" else 0.36
		_way.clear()
		_at = Vector2i(1 << 30, 0)
	_specks.visible = p.is_fish()
	_weeds.visible = p.is_fish()
	_ants.visible = not p.is_fish()
	var w := game.world
	var here := Vector2i(floori(w.gx(p.pos.x) / _cell / 4.0), floori(w.gz(p.pos.z) / _cell / 4.0))
	if here != _at or _origin != Vector2(w.origin):
		if _origin != Vector2(w.origin): _way.clear()
		_at = here
		_origin = Vector2(w.origin)
		_scatter(here * 4)
		if p.is_fish(): _grow_weeds(here * 4)
	if _ants.visible: _march(dt)

func _scatter(mid: Vector2i) -> void:
	var w := game.world
	var dice := RandomNumberGenerator.new()
	var stick := 0
	var n := 0
	for i in SIDE: for j in SIDE:
		var c := mid + Vector2i(i - SIDE / 2 + 2, j - SIDE / 2 + 2)
		dice.seed = hash([c.x, c.y, _role])
		var g := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * _cell
		var at := Vector3(g.x - w.origin.x * World.SHIFT, 0, g.y - w.origin.y * World.SHIFT)
		at.y = w.ground(at)
		var up := w.land.normal(g.x, g.y)
		var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.13)) * Basis(Vector3.BACK, dice.randfn(0.0, 0.18))
		var long := 0.018 + 0.075 * pow(dice.randf(), 2.6) * (1.0 if _role == "frog" else 1.9)
		var under := at.y < 0.0
		if _role == "piranha" and not under: long = 0.0001
		var tint := Color.from_hsv(dice.randf_range(0.045, 0.105), dice.randf_range(0.50, 0.80), dice.randf_range(0.10, 0.34)).srgb_to_linear()
		if dice.randf() < 0.07: tint = Color.from_hsv(dice.randf_range(0.17, 0.27), 0.6, 0.3).srgb_to_linear()
		if (i * SIDE + j) % 6 == 0 and stick < _twigs.multimesh.instance_count:
			_twigs.multimesh.set_instance_transform(stick, Transform3D(b * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.35, 1.0, 0.35) * long * 2.6), at + up * 0.003))
			_twigs.multimesh.set_instance_color(stick, tint.darkened(0.35))
			stick += 1
		_leaves.multimesh.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(dice.randf_range(0.7, 1.3), dice.randf_range(0.3, 1.5), 1.0) * long), at - up * long * 0.02))
		_leaves.multimesh.set_instance_color(n, tint)
		n += 1

## Weeds stand in beds, as thick as the noise of the land allows, never higher than the water.
func _grow_weeds(mid: Vector2i) -> void:
	var w := game.world
	var dice := RandomNumberGenerator.new()
	var n := 0
	for i in 18: for j in 18:
		var c := Vector2i(floori(mid.x / 2.0), floori(mid.y / 2.0)) + Vector2i(i - 8, j - 8)
		dice.seed = hash([c.x, c.y, "weed"])
		var bed := w.land.clearing(c.x * 11.0, c.y * 11.0) + dice.randf() * 0.35
		if bed < 0.45: continue
		for k in 1 + int(bed * 3.0):
			if n >= WEEDS: break
			var g := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * _cell * 2.0
			var at := Vector3(g.x - w.origin.x * World.SHIFT, 0, g.y - w.origin.y * World.SHIFT)
			at.y = w.ground(at)
			if at.y > -0.35: continue
			var tall := minf(dice.randf_range(0.25, 1.1), -at.y * 0.85)
			_weeds.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(0.6 + tall * 0.6, tall, 1.0)), at))
			_weeds.multimesh.set_instance_color(n, Color.from_hsv(dice.randf_range(0.17, 0.27), dice.randf_range(0.5, 0.8), dice.randf_range(0.14, 0.32)))
			n += 1
	_weeds.multimesh.visible_instance_count = n

## Ants walk by scent: mostly forward, always correcting a little.
func _march(dt: float) -> void:
	var p := game.player
	var near := -1
	var best := 9.0
	for i in _ants.multimesh.instance_count:
		if _way.size() <= i: _way.append({"p": Vector3.INF, "yaw": 0.0, "v": 0.02})
		var a: Dictionary = _way[i]
		if a.p == Vector3.INF or a.p.distance_to(p.pos) > 0.9:
			var turn := _rng.randf() * TAU
			a.p = p.pos + Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(0.10, 0.75)
			a.yaw = _rng.randf() * TAU
			a.v = _rng.randf_range(0.012, 0.035)
		a.yaw += _rng.randfn(0.0, 1.6) * sqrt(minf(dt, 0.1))
		a.p += Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * a.v * dt
		a.p.y = game.world.ground(a.p)
		var d: float = a.p.distance_to(p.pos)
		if d < best:
			best = d
			near = i
		_ants.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a.yaw) * Basis.from_scale(Vector3.ONE * (0.006 + 0.0018 * (i % 4))), a.p + Vector3(0, 0.001, 0)))
	var eating := p._feed > 0.0
	if eating and not _was_eating and near >= 0: _way[near].p = Vector3.INF   # the one you ate
	_was_eating = eating
