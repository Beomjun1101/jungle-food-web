class_name River
extends Node3D
## The moving water: a map of the current around you for the picture of the surface, and what it
## carries along: leaves and seeds on top, and the specks you see when you swim.

const ROOM := 240.0                ## metres of river the map covers
const CELLS := 80
const TOP := 2.0                   ## fastest water the map can hold, in metres per second
const LEAVES := 110
const FAR := 26.0
var world: World
var force := 1.0                   ## 1 on a dry day; rain upstream makes every river run faster
var drift := Vector2.ZERO          ## how far the water at your side has carried things so far
var leaves := MultiMeshInstance3D.new()
var _surface: ShaderMaterial
var _bytes := PackedByteArray()
var _row := -1
var _mid := Vector2.INF            ## the middle of the map in use, and of the one being made
var _next := Vector2.ZERO
var _all: Array = []
var _rng := RandomNumberGenerator.new()
var _turn := 0
var _here := Vector2.ZERO

func setup(w: World, surface: ShaderMaterial) -> void:
	world = w
	_surface = surface
	_bytes.resize(CELLS * CELLS * 4)
	# Use still water until a complete 80-row current map is ready.
	var calm := Image.create(1,1,false,Image.FORMAT_RGBA8)
	calm.fill(Color8(127,127,0))
	_surface.set_shader_parameter("current_map",ImageTexture.create_from_image(calm))
	_rng.seed = w.land.seed_value + 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:            # a leaf, a little curled at its edges
		var a := i / 6.0
		var b := (i + 1) / 6.0
		var wa := sin(a * PI) * 0.26 * (1.0 - a * 0.3)
		var wb := sin(b * PI) * 0.26 * (1.0 - b * 0.3)
		for s: float in [-1.0, 1.0]:
			for v: Vector3 in [Vector3(0, 0, a - 0.5), Vector3(wa * s, wa * 0.22, a - 0.5), Vector3(0, 0, b - 0.5), Vector3(0, 0, b - 0.5), Vector3(wa * s, wa * 0.22, a - 0.5), Vector3(wb * s, wb * 0.22, b - 0.5)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.55
	st.set_material(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = LEAVES
	for i in LEAVES:
		mm.set_instance_color(i, [Color(0.36, 0.23, 0.10), Color(0.52, 0.37, 0.13), Color(0.27, 0.32, 0.10), Color(0.24, 0.14, 0.07)][i % 4])
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		_all.append({"p": Vector3.INF, "v": Vector2.ZERO, "yaw": _rng.randf() * TAU, "spin": _rng.randf_range(-0.4, 0.4), "size": _rng.randf_range(0.07, 0.22)})
	leaves.multimesh = mm
	leaves.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)

const WAKES := 6

## What one body does to the top of the water, or nothing when it is too deep, too slow or ashore.
static func wake(w: World, p: Vector3, yaw: float, v: Vector2, body: AnimalBody) -> Array:
	if w.ground(p) > -0.04: return []
	var speed := (v - w.river.at(p)).length()        # drifting with the water leaves no trace
	var tall := maxf(body._height * body.size, body.length * 0.10)
	var under := -(p.y + tall)                      # water above its back
	var strong := smoothstep(0.12, 0.7, speed) * (1.0 - smoothstep(0.0, maxf(0.12, tall * 0.8), under)) * smoothstep(0.08, 0.5, body.length)
	if strong < 0.02: return []
	return [Vector2(p.x, p.z), Vector2(-sin(yaw), -cos(yaw)), speed, body.length, body.length * 0.14, strong]

## Gives the picture of the water the strongest few.
func part(all: Array) -> void:
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[5] * a[3] > b[5] * b[3])
	var at_ := PackedVector4Array(); var by := PackedVector4Array()
	for i in WAKES:
		var on := i < all.size()
		at_.append(Vector4(all[i][0].x, all[i][0].y, all[i][1].x, all[i][1].y) if on else Vector4.ZERO)
		by.append(Vector4(all[i][2], all[i][3], all[i][4], all[i][5]) if on else Vector4.ZERO)
	_surface.set_shader_parameter("wake_at", at_)
	_surface.set_shader_parameter("wake_by", by)
	_surface.set_shader_parameter("wake_count", mini(all.size(), WAKES))

## The current at a place in the picture, in metres per second. No water, no current.
func at(p: Vector3) -> Vector2: return world.land.flow(world.gx(p.x), world.gz(p.z)) * force

func shift(move: Vector3) -> void:
	for l: Dictionary in _all: if l.p != Vector3.INF: l.p += move
	_mid += Vector2(move.x, move.z)
	_row = -1
	if _mid.is_finite(): _surface.set_shader_parameter("current_at", _mid)

## Makes the whole map at once: only behind a loading picture.
func fill(p: Vector3) -> void:
	_next = Vector2(snappedf(p.x, 3.0), snappedf(p.z, 3.0))
	_row = 0
	while _row >= 0: _make_row()

func _make_row() -> void:
	var k := ROOM / CELLS
	for i in CELLS:
		var v := world.land.flow(world.gx(_next.x + (i + 0.5 - CELLS * 0.5) * k), world.gz(_next.y + (_row + 0.5 - CELLS * 0.5) * k)) / TOP
		var o := (_row * CELLS + i) * 4
		_bytes[o] = roundi(clampf(v.x * 0.5 + 0.5, 0.0, 1.0) * 254.0)
		_bytes[o + 1] = roundi(clampf(v.y * 0.5 + 0.5, 0.0, 1.0) * 254.0)
		_bytes[o + 3] = 255
	_row += 1
	if _row < CELLS: return
	_row = -1
	_mid = _next
	_surface.set_shader_parameter("current_map", ImageTexture.create_from_image(Image.create_from_data(CELLS, CELLS, false, Image.FORMAT_RGBA8, _bytes)))
	_surface.set_shader_parameter("current_at", _mid)

func step(dt: float, p: Vector3, weather: Dictionary) -> void:
	force = 0.8 + 0.3 * world.tide + 0.45 * float(weather.get("wet", 0.4)) + 0.75 * float(weather.get("rain", 0.0))
	_surface.set_shader_parameter("force", force * TOP)
	if _row < 0 and (_mid == Vector2.INF or _mid.distance_to(Vector2(p.x, p.z)) > 36.0):
		_next = Vector2(snappedf(p.x, 3.0), snappedf(p.z, 3.0))
		_row = 0
	if _row >= 0:
		_make_row()
		if _mid == Vector2.INF and _row >= 0: _make_row()
	_turn += 1
	if _turn % 10 == 0: _here = at(p)
	drift += _here * dt
	RenderingServer.global_shader_parameter_set("current", Vector4(_here.x, _here.y, fposmod(drift.x, 4.0), fposmod(drift.y, 4.0)))
	for i in LEAVES:
		var l: Dictionary = _all[i]
		if (i + _turn) % 12 == 0:
			if l.p == Vector3.INF or Vector2(l.p.x - p.x, l.p.z - p.z).length() > FAR or world.ground(l.p) > -0.03: _put(l, p)
			if l.p != Vector3.INF: l.v = at(l.p) + Vector2(_rng.randfn(0, 0.02), _rng.randfn(0, 0.02))
		if l.p == Vector3.INF:
			leaves.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		l.p += Vector3(l.v.x, 0, l.v.y) * dt
		l.yaw += l.spin * dt * (0.3 + l.v.length())
		var near := 1.0 - smoothstep(FAR * 0.7, FAR, Vector2(l.p.x - p.x, l.p.z - p.z).length())
		leaves.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l.yaw).scaled(Vector3.ONE * maxf(l.size * near, 0.0001)), l.p))

func _put(l: Dictionary, p: Vector3) -> void:
	var a := _rng.randf() * TAU
	var q := p + Vector3(cos(a), 0, sin(a)) * FAR * sqrt(_rng.randf()) * 0.97
	q.y = 0.004
	l.p = q if world.ground(q) < -0.15 else Vector3.INF
