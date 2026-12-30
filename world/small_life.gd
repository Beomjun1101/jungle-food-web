class_name SmallLife
extends Node3D
## Butterflies of the species living here and fireflies after dark. Ground colonies live in Bugs.

const FLIES := 26
var game: Game
var _b := Node3D.new()
var _wing: Dictionary = {}       ## kind -> its MultiMeshInstance3D
var _f := MultiMeshInstance3D.new()
var _fly: Array = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.randomize()
	add_child(_b)
	_make(_f, _quad(0.05), 90, preload("res://world/firefly.gdshader"))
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

func shift(move: Vector3) -> void:
	for f: Dictionary in _fly: f.pos += move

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
