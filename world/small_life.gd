class_name SmallLife
extends Node3D
## Butterflies of the species living here, fireflies after dark, and leafcutter ants on their road.

const FLIES := 26
const ANTS := 150
var game: Game
var _b := Node3D.new()
var _wing: Dictionary = {}       ## kind -> its MultiMeshInstance3D
var _f := MultiMeshInstance3D.new()
var _ants := MultiMeshInstance3D.new()
var _bits := MultiMeshInstance3D.new()
var _fly: Array = []
var _road := PackedVector3Array()
var _home := Vector3.INF
var _t := 0.0
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.randomize()
	add_child(_b)
	_make(_f, _quad(0.05), 90, preload("res://world/firefly.gdshader"))
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.20, 0.07, 0.03)
	am.roughness = 0.4
	_make(_ants, _ant(), ANTS, null, am)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.22, 0.42, 0.10)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_make(_bits, _leaf_bit(), ANTS, null, lm)
	for i in 90:
		_f.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(_rng.randf_range(-16, 16), _rng.randf_range(0.2, 3.0), _rng.randf_range(-16, 16))))
		_f.multimesh.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), 1))

func _make(m: MultiMeshInstance3D, mesh: Mesh, n: int, shader: Shader, mat: Material = null) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = Plain.light()
	mm.mesh = mesh
	mm.instance_count = n
	if mm.use_colors: for i in n: mm.set_instance_color(i, Color.WHITE)
	m.multimesh = mm
	if shader != null:
		var s := ShaderMaterial.new()
		s.shader = shader
		mat = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)      # you walk far from the middle of the world
	add_child(m)

func _quad(r: float) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r
	return q

## One kind of butterfly, with its own wings.
func _wings(id: String) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = TinyShapes.of(id)
	m.multimesh.instance_count = FLIES
	var moving: ShaderMaterial = m.multimesh.mesh.surface_get_material(0).duplicate()
	moving.set_shader_parameter("flying", true)
	m.material_override = moving
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	_b.add_child(m)
	return m

func _ant() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in [[-0.0032, 0.0014], [0.0, 0.0010], [0.0036, 0.0018]]:
		var m := SphereMesh.new()
		m.radius = p[1]; m.height = p[1] * 2.0; m.radial_segments = 6; m.rings = 3
		st.append_from(m, 0, Transform3D(Basis.from_scale(Vector3(1, 0.9, 1.3)), Vector3(0, 0.0022, p[0])))
	for s: float in [-1.0, 1.0]: for z: float in [-0.0015, 0.0, 0.0015]:
		var b := BoxMesh.new()
		b.size = Vector3(0.0052, 0.0003, 0.0003)
		st.append_from(b, 0, Transform3D(Basis(Vector3.BACK, -s * 0.55) * Basis(Vector3.UP, z * 260.0 * s), Vector3(s * 0.0026, 0.0012, z)))
	return st.commit()

func _leaf_bit() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for a: float in [-1.0, i * 0.62, (i + 1) * 0.62]:
			st.set_normal(Vector3.RIGHT)
			st.add_vertex(Vector3(0, 0.005, -0.002) if a < 0.0 else Vector3(0.0008, 0.005 + sin(a) * 0.010, -0.002 + cos(a) * 0.008))
	return st.commit()

func shift(move: Vector3) -> void:
	for f: Dictionary in _fly: f.pos += move
	_home = Vector3.INF

func _new_fly(f: Dictionary) -> void:
	var e := game.eco()
	var a := _rng.randf() * TAU
	f.pos = game.player.pos + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(5.0, 17.0)
	f.pos.y = maxf(game.world.ground(f.pos), 0.0) + _rng.randf_range(0.3, 2.2)
	f.yaw = _rng.randf() * TAU
	f.erase("noted")
	for go in 9:       # two of them sit on bark: see SmallAnimals
		f.kind = game.web.kinds[e._pick_kind("butterflies")]
		if TinyShapes.place_of(f.kind.id) == "air": break
	f.rest = 0.0
	f.ph = _rng.randf() * 9.0

var _tide := 0.0
func step(dt: float) -> void:
	if _tide != game.world.tide:
		var up := game.world.tide - _tide
		_tide = game.world.tide
		for f: Dictionary in _fly: f.pos.y -= up
		_home.y -= up
		for i in _road.size(): _road[i].y -= up
	_t += dt
	var dark := game.cycle.darkness()
	var me := game.player.pos
	var full := game.eco().biomass("butterflies")
	_b.visible = dark < 0.7
	var many := int(FLIES * clampf(full * 1.3, 0.1, 1.0))
	var count := {}
	while _fly.size() < FLIES:
		var f := {}
		_new_fly(f)
		_fly.append(f)
	for i in FLIES:
		var f: Dictionary = _fly[i]
		if f.pos.distance_to(me) > 19.0: _new_fly(f)
		f.rest -= dt
		var still: bool = f.rest > 0.0
		if not still:
			f.yaw += (sin(_t * 1.7 + f.ph) + sin(_t * 3.9 + f.ph * 2.0)) * dt * 2.4
			var low := maxf(game.world.ground(f.pos), 0.0)
			var want := low + 0.9 + 0.7 * sin(_t * 0.31 + f.ph)
			f.pos += Vector3(-sin(f.yaw), clampf(want - f.pos.y, -1.0, 1.0) + sin(_t * 7.0 + f.ph) * 0.7, -cos(f.yaw)) * dt * 1.2
			f.pos.y = maxf(f.pos.y, low + 0.05)
			if _rng.randf() < dt * 0.05: f.rest = _rng.randf_range(2.0, 6.0)
		if i >= many: continue
		var id: String = f.kind.id
		if not _wing.has(id): _wing[id] = _wings(id)
		var n: int = count.get(id, 0)
		count[id] = n + 1
		_wing[id].multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * TinyShapes.size_of(id)), f.pos))
		_wing[id].multimesh.set_instance_custom_data(n, Color(0.0, f.ph / 9.0, 1.0 if still else 0.0, 1.0))
		if _b.visible and not f.get("noted", false) and f.pos.distance_to(me) < 3.5 and (f.pos - me).normalized().dot(game.player.fwd()) > 0.8:
			f["noted"] = true
			game.meet(id)
	for id: String in _wing: _wing[id].multimesh.visible_instance_count = count.get(id, 0)
	_f.visible = dark > 0.25
	_f.position = me.snapped(Vector3(8, 0.01, 8))
	_walk_ants(me)

func _walk_ants(me: Vector3) -> void:
	if _home == Vector3.INF or _home.distance_to(me) > 26.0: _new_road(me)
	var some := game.eco().biomass("ants") > 0.05 and _road.size() > 2
	_ants.visible = some
	_bits.visible = some
	if not some: return
	var n := _road.size() - 1
	for i in ANTS:
		var home := i % 2 == 0          # half carry leaves home, half walk out for more
		var pace := 0.035 * (0.8 + 0.4 * fposmod(i * 0.618, 1.0)) / 0.12
		var k := fposmod(i * 0.7548 * n + _t * pace * (1.0 if home else -1.0), float(n))
		var j := int(k)
		var a := _road[j]
		var b := _road[j + 1]
		var c := _road[mini(j + 2, n)]
		var along := (b - a).lerp(c - b, k - j).normalized() * (1.0 if home else -1.0)
		var side := along.cross(Vector3.UP).normalized()
		var p := a.lerp(b, k - j) + side * (0.012 + 0.010 * sin(i * 2.4 + _t * 0.6))
		var x := Transform3D(Basis.looking_at(along, Vector3.UP).scaled(Vector3.ONE * (1.1 + 0.5 * fposmod(i * 0.37, 1.0))), p)
		_ants.multimesh.set_instance_transform(i, x)
		_bits.multimesh.set_instance_transform(i, x.scaled_local(Vector3.ONE * (0.6 + 0.6 * fposmod(i * 0.53, 1.0))) if home else Transform3D(Basis.from_scale(Vector3.ZERO), p))

func _new_road(me: Vector3) -> void:
	_home = me
	_road.clear()
	var dir := _rng.randf() * TAU
	var p := me + Vector3(cos(dir), 0, sin(dir)) * _rng.randf_range(1.6, 4.0)
	dir += PI * 0.5
	p -= Vector3(cos(dir), 0, sin(dir)) * 5.0
	for i in 90:
		p += Vector3(cos(dir), 0, sin(dir)) * 0.12
		dir += _rng.randfn(0.0, 0.13)
		p = game.world.push_out(p, 0.02)
		var h := game.world.ground(p)
		if h < 0.05: break
		_road.append(Vector3(p.x, h + 0.004, p.z))
