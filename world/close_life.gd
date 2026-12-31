class_name CloseLife
extends Node3D
## What only very small or swimming animals see: single fallen leaves and twigs, crumbs, moss
## and specks drifting in the river. Every leaf keeps its place in the world.

const SIDE := 42
const GRIT := 0.015     ## m between crumbs
const MOSS := 0.026
const WEEDS := 520
var game: Game
var _leaves := MultiMeshInstance3D.new()
var _twigs := MultiMeshInstance3D.new()
var _specks := MultiMeshInstance3D.new()
var _weeds := MultiMeshInstance3D.new()
var _shafts := MultiMeshInstance3D.new()   ## daylight standing in the river
var _crumbs := MultiMeshInstance3D.new()   ## soil, grit and small stones
var _moss := MultiMeshInstance3D.new()
var _at := Vector2i(1 << 30, 0)
var _origin := Vector2.INF
var _role := ""
var _cell := 0.12
var _rng := RandomNumberGenerator.new()

## A carpet of small things that follows you. Every cell of the ground always holds the same thing;
## when you move, only the cells that came into reach are laid again, a few in each picture.
class Carpet:
	var mm: MultiMesh
	var side: int
	var cell: float
	var has: Array = []
	var _mid := Vector2i(1 << 30, 0)
	var _from := 0

	func _init(m: MultiMesh, n: int, c: float) -> void:
		mm = m; side = n; cell = c
		has.resize(n * n)

	func forget() -> void:
		has.fill(null)
		_mid = Vector2i(1 << 30, 0)

	func follow(at: Vector2, lay: Callable, most: int) -> void:
		var mid := Vector2i((at / cell).floor())
		if mid != _mid: _mid = mid; _from = 0
		var low := mid - Vector2i(side, side) / 2
		while _from < side * side:
			var i := _from
			_from += 1
			# the one cell within reach that belongs to this slot
			var c := Vector2i(low.x + posmod(i % side - low.x, side), low.y + posmod(i / side - low.y, side))
			if has[i] == c: continue
			has[i] = c
			lay.call(i, c)
			most -= 1
			if most <= 0: return

var _rugs: Array = []         ## [Carpet, what lays it, how many each picture]
var _fresh := true
# The small leaves cover a wider area than the moss. Keep their transforms
# here so new shoots never need to read a MultiMesh back from the GPU.
var _fragments: Array[Transform3D] = []
var _broad: Array[Transform3D] = []
var _checked_from := Vector2.INF

func setup(g: Game) -> void:
	game = g
	_fragments.resize(SIDE * SIDE)
	_leaves.multimesh = _many(_leaf(), SIDE * SIDE, true)
	_twigs.multimesh = _many(_twig(), SIDE * SIDE / 6 + 1, true)
	_crumbs.multimesh = _many(_crumb(), 33 * 33, true)
	_moss.multimesh = _many(_tuft(), 26 * 26, true)
	_weeds.multimesh = _many(_weed(), WEEDS, true)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.011, 0.011)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://world/specks.gdshader")
	sm.render_priority = 1
	dot.material = sm
	_specks.multimesh = _many(dot, 260, false)
	for i in 260: _specks.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf()) * 4.0))
	_specks.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	var ray := QuadMesh.new()
	ray.size = Vector2.ONE
	ray.center_offset = Vector3(0, -0.5, 0)
	ray.subdivide_depth = 3
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://world/shafts.gdshader")
	rm.render_priority = 1          # after the surface, which would paint over it
	ray.material = rm
	_shafts.multimesh = _many(ray, 34, false)
	for i in 34: _shafts.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), 0, randf()) * 9.0))
	_shafts.custom_aabb = _specks.custom_aabb
	for n: MultiMeshInstance3D in [_leaves, _twigs, _specks, _shafts, _weeds, _crumbs, _moss]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n in [_leaves, _twigs] and g.world.quality > 0 and not Plain.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _many(m: Mesh, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = m
	mm.instance_count = n
	return mm

func _stuff() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/crumb.gdshader")
	m.set_shader_parameter("sediment", preload("res://assets/textures/sediment.png"))
	m.set_shader_parameter("grain", game.world.library.grain)
	return m

## A dry leaf one metre long: pointed, folded along its rib, curling at the edge.
func _leaf() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Curl follows the blade's width. At the narrow tip a full-height
	# fold would leave a vertical spike, conspicuous from an ant's eye.
	var rows := 11
	for i in rows:
		var t := 0.5 - 0.5 * cos(PI * i / float(rows - 1))
		var blade := maxf(0.0, sin(PI * pow(t, 0.85)))
		var wide := 0.222 * pow(blade, 0.83) + 0.002
		var spine := 0.032 * sin(TAU * t) * blade
		for j in 5:
			var u := (j - 2) / 2.0
			var edge := u * u
			var roll := 0.025 * edge + 0.023 * u * sin(6.2 * t) + 0.011 * edge * sin(17.0 * t + u)
			var height := blade * (0.043 + roll + (0.008 if j == 2 else 0.0))
			var x := spine + wide * u * (1.0 + 0.06 * sin(14.0 * t + u))
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(u, t))
			st.add_vertex(Vector3(x, height, t - 0.5))
	for i in rows - 1: for j in 4:
		var a := i * 5 + j
		for k: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]: st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/litter.gdshader")
	m.set_shader_parameter("scrap", true)
	m.set_shader_parameter("grain", game.world.library.grain)
	st.set_material(m)
	return st.commit()

## One ribbon of river weed, one metre tall.
func _weed() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a tuft of six blades from one root, each with its own length and lean
	for b in 6: for i in 8: for side in 2:
		var t := i / 7.0
		var way := Vector3(cos(b * 2.4), 0, sin(b * 2.4))
		var tall: float = [1.0, 0.72, 0.86, 0.55, 0.64, 0.42][b]
		st.set_color(Color.WHITE * lerpf(0.55, 1.1, t) * (0.85 + 0.06 * b))
		st.set_uv(Vector2(side, t))
		st.add_vertex(way * (0.02 + 0.30 * t * t * (1.2 - tall)) + way.cross(Vector3.UP) * (side - 0.5) * 0.045 * (1.0 - pow(t, 3.0)) + Vector3(0, t * tall, 0))
	for n in 48:
		if n % 8 == 7: continue
		var a := n * 2
		for k: int in [a, a + 2, a + 1, a + 1, a + 2, a + 3]: st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/weed.gdshader")
	st.set_material(m)
	return st.commit()

func _twig() -> Mesh:
	# a broken stick, one metre long: crooked, thinner to one end, with a side shoot
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := [Vector3(0, -0.5, 0), Vector3(0.03, -0.25, -0.01), Vector3(0.0, 0.02, -0.013), Vector3(0.05, 0.28, 0.002), Vector3(0.03, 0.5, 0.0)]
	_limb(st, way, [0.026, 0.022, 0.020, 0.014, 0.010], true)
	_limb(st, [way[2], Vector3(0.16, 0.16, -0.067)], [0.012, 0.006], false)
	st.index()
	var bark := _stuff()
	bark.set_shader_parameter("bark", true)
	st.set_material(bark)
	return st.commit()

## Share each bend's ring. Separate capped cylinders left gaps on the
## outside of the bend and pale slivers of cut wood on the inside.
func _limb(st: SurfaceTool, path: Array, widths: Array, broken_base: bool) -> void:
	var ring := PackedVector3Array()
	var normals := PackedVector3Array()
	for j in path.size():
		var along: Vector3 = (path[mini(j + 1, path.size() - 1)] - path[maxi(0, j - 1)]).normalized()
		var x := along.cross(Vector3.BACK).normalized()
		var y := along.cross(x)
		for i in 6:
			var n := x * cos(TAU * i / 6) + y * sin(TAU * i / 6)
			normals.append(n)
			ring.append(path[j] + n * widths[j])
		for i in 6:
			var a := 6 * j + i
			var b := 6 * j + (i + 1) % 6
			if j > 0:
				for k: int in [a - 6, a, b - 6, b - 6, a, b]:
					var shade := 0.88 - 0.12 * normals[k].z
					st.set_color(Color(shade, shade, shade))
					st.set_normal(normals[k])
					st.add_vertex(ring[k])
			if (j == 0 and broken_base) or j == path.size() - 1:
				st.set_color(Color(1.38, 1.26, 1.12))
				st.set_normal(-along if j == 0 else along)
				st.add_vertex(ring[a] if j == 0 else ring[b])
				st.add_vertex(ring[b] if j == 0 else ring[a])
				st.add_vertex(path[j])

## A worn pebble. Spend the faces around the shoulder, where the low
## camera sees its silhouette. The darker lower ring sits inside the soil.
func _crumb() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 9
	for j in 3:
		var r: float = [0.41, 0.50, 0.34][j]
		var y: float = [-0.26, 0.045, 0.248][j]
		var shade: float = [0.50, 0.86, 1.0][j]
		for i in sides:
			var a := TAU * (i + 0.17 * j) / sides
			var radius := r * (1.0 + 0.058 * sin(a * 3.0 + 0.7) + 0.035 * cos(a * 2.0))
			var h := y + 0.029 * cos(a * 2.0 + j * 0.76) + 0.045 * sin(a)
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(Vector3(cos(a) * radius + j * 0.023, h, sin(a) * radius))
	st.set_color(Color(0.42, 0.42, 0.42))
	st.add_vertex(Vector3(0, -0.36, 0))
	st.set_color(Color.WHITE)
	st.add_vertex(Vector3(0.068, 0.364, 0.058))
	for i in sides:
		var next := (i + 1) % sides
		for j in 2:
			var a := i + j * sides
			var b := next + j * sides
			for k: int in [a, b, a + sides, b, b + sides, a + sides]: st.add_index(k)
		for k: int in [3 * sides, next, i, 3 * sides + 1, i + 2 * sides, next + 2 * sides]: st.add_index(k)
	st.generate_normals()
	st.set_material(_stuff())
	return st.commit()

## A tuft of moss, one metre across: many short pointed shoots.
func _tuft() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	# Give the short shoots a folded blade with a lighter rib.
	# Keep the old triangle budget by using fewer, broader shoots.
	for i in 12:
		var a := dice.randf() * TAU
		var r := 0.5 * sqrt(dice.randf())
		var lean := Vector3(cos(a), 0, sin(a))
		# Cluster the roots, then fan the tapered blades out towards the light.
		var foot := lean * (0.50 * r) - Vector3.UP * 0.05
		var tip := foot + lean * (0.52 * r) + Vector3(dice.randfn(0, 0.03), (1.1 - r) * dice.randf_range(0.22, 0.38), dice.randfn(0, 0.03))
		var across := Vector3(-sin(a), 0, cos(a))
		var side := across * dice.randf_range(0.014, 0.026)
		var mid := foot.lerp(tip, 0.48) - lean * 0.010
		var points := [foot - side * 0.35, foot + side * 0.35, mid - side, mid + lean * 0.018, mid + side, tip]
		var tint := Color(dice.randf_range(0.78, 1.22), 1.0, dice.randf_range(0.80, 1.10)) * dice.randf_range(0.73, 1.04)
		for j: int in [0, 2, 3, 0, 3, 1, 1, 3, 4, 2, 5, 3, 3, 5, 4]:
			var shade := 0.54 if j < 2 else 1.22 if j == 5 else 1.12 if j == 3 else 0.83
			st.set_color(Color(tint * shade, 1.0))
			var fold := -0.48 if j == 2 else 0.48 if j == 4 else 0.0
			st.set_normal((Vector3.UP + lean * 0.36 + across * fold).normalized())
			st.add_vertex(points[j])
	var moss := _stuff()
	moss.set_shader_parameter("moss", true)
	st.set_material(moss)
	return st.commit()

func step(dt: float) -> void:
	var p := game.player
	var on: bool = game.alive and p.role in ["frog", "piranha"]
	visible = on
	if not on: return
	if _role != p.role:
		_role = p.role
		_cell = 0.040 if _role == "frog" else 0.30
		_at = Vector2i(1 << 30, 0)
		_fresh = true
		_rugs = [[Carpet.new(_leaves.multimesh, SIDE, _cell), _lay_leaf, 60]]
		if _role == "frog": _rugs.append_array([[Carpet.new(_crumbs.multimesh, 33, GRIT), _lay_crumb, 60], [Carpet.new(_moss.multimesh, 26, MOSS), _lay_moss, 60]])
	_specks.visible = p.is_fish()
	_shafts.visible = p.is_fish() and game.world.quality > 0
	_weeds.visible = p.is_fish()
	_crumbs.visible = not p.is_fish()
	_moss.visible = not p.is_fish()
	var w := game.world
	for n: Node3D in [_leaves, _twigs, _crumbs, _moss, _weeds]: n.position.y = -w.tide        # they lie on the land
	if _origin != Vector2(w.origin):
		_origin = Vector2(w.origin)
		_fresh = true
	if _fresh: for rug: Array in _rugs: rug[0].forget()
	var at := Vector2(w.gx(p.pos.x), w.gz(p.pos.z))
	if _role == "frog" and (_fresh or at.distance_squared_to(_checked_from) > 0.16):
		_checked_from = at
		_find_broad_leaves(p.pos)
	for rug: Array in _rugs: rug[0].follow(at, rug[1], 1 << 30 if _fresh else rug[2])
	_fresh = false
	var here := Vector2i((at / 1.2).floor())
	if here != _at:
		_at = here
		if p.is_fish(): _grow_weeds(Vector2i((at / _cell).floor()))

func _spot(c: Vector2i, cell: float, dice: RandomNumberGenerator) -> Vector3:
	var g := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * cell
	var at := Vector3(g.x - _origin.x * World.SHIFT, 0, g.y - _origin.y * World.SHIFT)
	at.y = game.world.ground(at) + game.world.tide
	return at

func _lay_leaf(i: int, c: Vector2i) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, _role])
	var at := _spot(c, _cell, dice)
	var up := game.world.slope(at, 0.05)
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.012)) * Basis(Vector3.BACK, dice.randfn(0.0, 0.038))
	var long := 0.018 + (0.040 if _role == "frog" else 0.075) * pow(dice.randf(), 2.6) * (1.0 if _role == "frog" else 1.9)
	if _role == "piranha" and at.y >= game.world.tide: long = 0.0001
	if _role == "frog" and game.bugs.swept(at): long = minf(long, 0.012)       # small animals keep their own paths open
	var tint := Color.from_hsv(dice.randf_range(0.045, 0.105), dice.randf_range(0.42, 0.65), dice.randf_range(0.32, 0.52))
	if dice.randf() < 0.07: tint = Color.from_hsv(dice.randf_range(0.17, 0.27), 0.55, 0.42)
	if not Plain.light(): tint = tint.srgb_to_linear()
	if i % 6 == 0:
		var stick := long * 2.6
		if _role == "piranha" and dice.randf() < 0.05 and at.y < game.world.tide - 0.5: stick = dice.randf_range(0.7, 1.7)     # a sunken branch
		# Keep the stick beside the leaf, not on the same centreline.
		var turn := posmod(7 * c.x + 13 * c.y, 29) / 28.0
		var side := 1.0 if turn < 0.5 else -1.0
		var base := at + b.x * side * long * 0.39
		base.y = game.world.ground(base) + game.world.tide
		var wood := b * Basis(Vector3.UP, side * (0.14 + 0.36 * turn)) * Basis(Vector3.RIGHT, PI / 2)
		var bark := Color(0.29, 0.205, 0.14)
		_twigs.multimesh.set_instance_transform(i / 6, Transform3D(wood.scaled_local(Vector3(0.35, 1.0, 0.35) * stick), base + up * (stick * 0.004)))
		_twigs.multimesh.set_instance_color(i / 6, tint.lerp(bark if Plain.light() else bark.srgb_to_linear(), 0.7))
	var leaf := Transform3D(b.scaled_local(Vector3(dice.randf_range(0.7, 1.3), dice.randf_range(0.36, 0.74), 1.0) * long), at - up * long * 0.002)
	_fragments[i] = leaf
	_leaves.multimesh.set_instance_transform(i, leaf)
	_leaves.multimesh.set_instance_color(i, tint)

func _lay_crumb(i: int, c: Vector2i) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, "grit"])
	var at := _spot(c, GRIT, dice)
	var big := 0.0010 + 0.008 * pow(dice.randf(), 6.0)
	# The leaves have already been laid. Keep large stones from poking
	# through them, using the same nearby cells as the moss.
	if big > 0.0014 and game.bugs.ant_trail(at): big *= 0.18
	elif big > 0.0024 and _covered(at, 0.52 * big): big *= 0.18
	var tint := Color(0.26, 0.18, 0.105) if dice.randf() > 0.18 else Color(0.35, 0.31, 0.25)
	var width := dice.randf_range(0.78, 1.38)
	var yaw := dice.randf() * TAU
	var height := dice.randf_range(0.50, 0.91)
	var b := Basis(Vector3.UP, yaw).scaled_local(Vector3(width, height, 1.0) * big)
	_crumbs.multimesh.set_instance_transform(i, Transform3D(b, at))
	tint *= dice.randf_range(0.79, 1.27)
	_crumbs.multimesh.set_instance_color(i, tint if Plain.light() else tint.srgb_to_linear())

## The patch extends 0.34 m from the frog. Include the next 0.4 m of
## travel and the longest leaf on each side. Use the forest's existing cells.
func _find_broad_leaves(p: Vector3) -> void:
	_broad.clear()
	var w := game.world
	for x in range(floori(w.gx(p.x - 1.0) / World.CHUNK), floori(w.gx(p.x + 1.0) / World.CHUNK) + 1):
		for z in range(floori(w.gz(p.z - 1.0) / World.CHUNK), floori(w.gz(p.z + 1.0) / World.CHUNK) + 1):
			var chunk: Variant = w._chunks.get(Vector2i(x, z))
			if chunk == null or not chunk.near: continue
			var base: Vector3 = chunk.node.position
			var q := p - base
			for i in range(floori((q.x - 1.0) / 4), floori((q.x + 1.0) / 4) + 1):
				for j in range(floori((q.z - 1.0) / 4), floori((q.z + 1.0) / 4) + 1):
					for pair: Array in chunk.cells.get(Vector2i(i, j), []):
						var it: Dictionary = pair[0]
						if not it.look.flat: continue
						var leaf: Transform3D = it.xf[pair[1]]
						leaf.origin += base
						if absf(leaf.origin.x - p.x) <= 1.0 and absf(leaf.origin.z - p.z) <= 1.0:
							leaf.origin.y += w.tide
							leaf.basis = leaf.basis.scaled_local(Vector3(0.13, 0.11, 0.11))
							_broad.append(leaf)

## Test an oval in each leaf's own tilted plane. A leaf on the soil
## cannot cover a shoot on top of a log at the same map coordinates.
static func _covers(leaf: Transform3D, root: Vector3, margin: float) -> bool:
	var d := root - leaf.origin
	if d.length_squared() > 0.025: return false
	var x := leaf.basis.x
	var z := leaf.basis.z
	var length_ := z.length()
	if length_ < 0.001 or absf(d.dot(leaf.basis.y.normalized())) > 0.004 + length_ * 0.08: return false
	var a := d.dot(x.normalized()) / (0.23 * x.length() + margin)
	var b := d.dot(z) / (length_ * (0.5 * length_ + margin))
	return a * a + b * b < 1.0

func _covered(at: Vector3, margin: float) -> bool:
	for leaf: Transform3D in _broad:
		if _covers(leaf, at, margin): return true
	var c := Vector2i((game.world.global_xz(at) / _cell).floor())
	for i in range(c.x - 1, c.x + 2):
		for j in range(c.y - 1, c.y + 2):
			if _covers(_fragments[posmod(j, SIDE) * SIDE + posmod(i, SIDE)], at, margin): return true
	return false

## Moss grows in patches.
func _lay_moss(i: int, c: Vector2i) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.x, c.y, "moss"])
	if game.world._patch.get_noise_2d(c.x * 0.8, c.y * 0.8 + 900.0) < 0.12 or dice.randf() > 0.75:
		_moss.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		return
	var at := _spot(c, MOSS, dice)
	var turn := dice.randf() * TAU
	var width := dice.randf_range(0.014, 0.040)
	if _covered(at, 0.43 * width) or game.bugs.ant_trail(at):
		_moss.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		return
	var b := Basis(Quaternion(Vector3.UP, game.world.slope(at, 0.05))) * Basis(Vector3.UP, turn)
	_moss.multimesh.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * width), at))
	var tint := Color.from_hsv(dice.randf_range(0.21, 0.29), 0.66, dice.randf_range(0.30, 0.48))
	_moss.multimesh.set_instance_color(i, tint if Plain.light() else tint.srgb_to_linear())

## Weeds stand in beds, as thick as the noise of the land allows, never higher than the water.
func _grow_weeds(mid: Vector2i) -> void:
	var w := game.world
	var dice := RandomNumberGenerator.new()
	var n := 0
	for i in 18: for j in 18:
		var c := Vector2i(floori(mid.x / 2.0), floori(mid.y / 2.0)) + Vector2i(i - 8, j - 8)
		dice.seed = hash([c.x, c.y, "weed"])
		var bed := w.land.clearing(c.x * 11.0, c.y * 11.0) + dice.randf() * 0.35
		if bed < 0.32: continue
		for k in 1 + int(bed * 3.0):
			if n >= WEEDS: break
			var g := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * _cell * 2.0
			var at := Vector3(g.x - w.origin.x * World.SHIFT, 0, g.y - w.origin.y * World.SHIFT)
			at.y = w.ground(at)
			if at.y > -0.35: continue
			var tall := minf(dice.randf_range(0.25, 1.1), -at.y * 0.85)
			_weeds.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(0.6 + tall * 0.6, tall, 0.6 + tall * 0.6)), at + Vector3(0, w.tide, 0)))
			_weeds.multimesh.set_instance_color(n, Color.from_hsv(dice.randf_range(0.17, 0.27), dice.randf_range(0.50, 0.75), dice.randf_range(0.24, 0.42)))
			n += 1
	_weeds.multimesh.visible_instance_count = n
