class_name Shoals
extends Node3D
## Schools of small river fish. The forest counts them as one mass (smallfish); here some of them swim before
## your eyes. They keep together, flee from you, and whoever bites one takes it out of that mass.

const MOST := 72
const SCHOOLS := 5
const FAR := 11.0
## Colours by species group is too fine for a fish as long as a finger: [back, side, stripe or belly, how deep the body is]
const LOOKS := [[Color(0.10, 0.16, 0.20), Color(0.10, 0.62, 0.95), Color(0.85, 0.10, 0.08), 0.26], [Color(0.22, 0.24, 0.12), Color(0.66, 0.68, 0.58), Color(0.80, 0.62, 0.20), 0.34],
	[Color(0.20, 0.15, 0.08), Color(0.62, 0.52, 0.32), Color(0.10, 0.08, 0.05), 0.28], [Color(0.16, 0.20, 0.18), Color(0.74, 0.76, 0.74), Color(0.70, 0.16, 0.12), 0.42]]
var game: Game
var all: Array = []                ## every fish: {p, v, home, school, big, beat}
var _schools: Array = []           ## {at, yaw, look, kind, scare}
var _mm := MultiMesh.new()
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _t := 0.0

func setup(g: Game) -> void:
	game = g
	_rng.seed = 23
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _shape()
	_mm.instance_count = MOST
	_mm.visible_instance_count = 0
	var m := MultiMeshInstance3D.new()
	m.multimesh = _mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	add_child(m)

func forget() -> void:
	all.clear(); _schools.clear(); _wait = 0.0

func shift(move: Vector3) -> void:
	for f: Dictionary in all: f.p += move
	for s: Dictionary in _schools: s.at += move

func step(dt: float) -> void:
	dt = minf(dt, 0.1)
	_t += dt
	var p := game.player
	var on: bool = game.alive and (p.is_fish() or p.swimming or p._water_near(p.pos, 3.0))
	visible = on
	if not on:
		if not all.is_empty(): forget()
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.4
		_gather()
	var w := game.world
	for s: Dictionary in _schools:
		s.scare = maxf(0.0, s.scare - dt)
		var to: Vector3 = s.at - p.pos
		var ahead := Vector3(-sin(s.yaw), 0, -cos(s.yaw))
		if to.length() < 0.55 + p.vel.length() * 0.45:       # you come too near: away, all together
			s.scare = 1.6
			s.yaw = lerp_angle(s.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 5.0))
		s.yaw += sin(_t * 0.31 + s.seed) * 0.35 * dt
		var bed: float = w.ground(s.at + ahead * 0.8)
		if bed > -0.45: s.yaw += (2.6 if int(s.seed) % 2 == 0 else -2.6) * dt         # turn before the bank
		else:
			var flow := w.river.at(s.at) * 0.3
			s.at += (ahead * (0.16 + 1.1 * minf(1.0, s.scare)) + Vector3(flow.x, 0, flow.y)) * dt
		bed = w.ground(s.at)
		s.at.y = lerpf(s.at.y, lerpf(bed, 0.0, s.high), minf(1.0, dt * 1.5))
		s.bed = bed
	var n := 0
	for f: Dictionary in all:
		var s: Dictionary = f.school
		var turn := Basis(Vector3.UP, s.yaw)
		var want: Vector3 = s.at + turn * (f.home * (1.0 + 0.7 * minf(1.0, s.scare)))
		want += Vector3(sin(_t * 0.9 + f.beat), sin(_t * 0.7 + f.beat * 2.0) * 0.4, cos(_t * 0.8 + f.beat * 1.3)) * minf(0.06, f.big * 0.4)
		var margin := maxf(0.05, f.big * s.clearance)
		var bottom := w.ground(want)
		if bottom > -2.0 * margin:
			want = want.lerp(s.at, 0.55)
			bottom = w.ground(want)
			if bottom > -2.0 * margin:
				want = s.at
				bottom = s.bed
		want.y = clampf(want.y, bottom + margin, -margin)
		var v: Vector3 = (want - f.p) * (2.2 + 3.0 * minf(1.0, s.scare))
		var off: Vector3 = f.p - p.pos
		if off.length() < 0.32: v += off.normalized() * 1.1                   # each one also saves itself
		f.v = (f.v as Vector3).lerp(v.limit_length(1.9), minf(1.0, dt * 6.0))
		if float(f.get("stun", 0.0)) > 0.0:
			f.stun = maxf(0.0, f.stun - dt)
			f.v = Vector3.ZERO
		f.p += f.v * dt
		var speed: float = f.v.length()
		var nose: Vector3 = (turn * Vector3.FORWARD * 0.25 + f.v).normalized()
		nose.y = clampf(nose.y, -0.4, 0.4)
		f.nose = (f.nose as Vector3).lerp(nose.normalized(), minf(1.0, dt * 8.0)).normalized()
		f.swim += dt * (7.0 + 34.0 * speed)
		var b := Basis.looking_at(f.nose, Vector3.UP)
		_mm.set_instance_transform(n, Transform3D(b.scaled_local(s.profile * f.big), f.p))
		_mm.set_instance_custom_data(n, Color(fposmod(f.swim, TAU), float(s.look), 0.06 + 0.05 * minf(1.0, speed), f.beat / TAU))
		_mm.set_instance_color(n, Color.WHITE)
		n += 1
	_mm.visible_instance_count = n

## As many schools near you as the river still feeds.
func _gather() -> void:
	var p := game.player
	var e := game.eco()
	for s: Dictionary in _schools.duplicate():
		if s.at.distance_to(p.pos) > FAR * 1.5:
			_schools.erase(s)
			all = all.filter(func(f: Dictionary) -> bool: return not is_same(f.school, s))
	var full: float = e.biomass("smallfish")
	var many := clampi(roundi(full * SCHOOLS), 0, SCHOOLS)
	if _schools.size() >= many: return
	var first := _schools.is_empty()
	for go in 10:
		var a := _rng.randf() * TAU
		var at := p.pos + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.6 if first else FAR * 0.55, FAR)
		if game.world.ground(at) > -0.55: continue
		var s := {"at": at, "yaw": _rng.randf() * TAU, "seed": _rng.randf_range(1.0, 90.0), "look": 0, "kind": e._pick_kind("smallfish"), "scare": 0.0, "high": _rng.randf_range(0.25, 0.8), "bed": game.world.ground(at)}
		s.look = absi(hash(s.kind)) % LOOKS.size()
		s.at.y = lerpf(s.bed, 0.0, s.high)
		_schools.append(s)
		var length := AnimalBody.size_of(s.kind)
		var shape: Dictionary = AnimalBody._shapes[AnimalBody.coats()[s.kind].shape]
		var depth: float = shape.height / shape.length
		# Match the playable fish's proportions. The shader multiplies Y by deep / 0.31.
		s.profile = Vector3(minf(1.0, depth / 0.15), depth * 0.31 / (0.40 * LOOKS[s.look][3]), 1.0)
		s.clearance = depth * 1.1 + 0.10
		var turn := Basis(Vector3.UP, s.yaw)
		for i in mini(_rng.randi_range(9, 15), MOST - all.size()):
			# Golden angle keeps the school loose even for the longest species.
			var angle: float = s.seed + i * 2.399963 + _rng.randf_range(-0.06, 0.06)
			var radius := sqrt(float(i)) * maxf(0.11, length * 0.9)
			var home := Vector3(cos(angle) * radius * 0.85, _rng.randfn(0, 0.08), sin(angle) * radius * 1.2)
			var big := length * _rng.randf_range(0.90, 1.10)
			var margin := maxf(0.05, big * s.clearance)
			var pos: Vector3 = s.at + turn * home
			var bed := game.world.ground(pos)
			if bed > -2.0 * margin: continue
			pos.y = clampf(pos.y, bed + margin, -margin)
			all.append({"p": pos, "v": Vector3.ZERO, "home": home, "school": s, "big": big, "beat": _rng.randf() * TAU, "swim": 0.0, "nose": Vector3(-sin(s.yaw), 0, -cos(s.yaw))})
		if not first: return

## The one your jaws can reach, or {}.
func within(from: Vector3, look: Vector3, reach: float) -> Dictionary:
	var best := {}
	for f: Dictionary in all:
		var to: Vector3 = f.p - from
		var d := to.length()
		if d < reach and (d < reach * 0.4 or look.angle_to(to) < 0.9): reach = d; best = f
	return best

func take(f: Dictionary) -> void:
	f.school.scare = 1.6
	all.erase(f)

## One metre long, nose at -z. UV.x: how far towards the tail, UV.y: 0 belly, 1 back; 2 = fin.
func _shape() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 9; var round_ := 8
	for i in rows:
		var t := i / float(rows - 1)
		var r := pow(sin(PI * clampf(pow(t, 0.72) * 0.93 + 0.03, 0.0, 1.0)), 0.8) * 0.5
		for j in round_ + 1:
			var a := TAU * j / round_
			st.set_uv(Vector2(t * 0.78, 0.5 + 0.5 * sin(a)))
			st.add_vertex(Vector3(cos(a) * r * 0.30, sin(a) * r * 0.62, -0.5 + t * 0.78))
	for i in rows - 1: for j in round_:
		var q := i * (round_ + 1) + j
		for k: int in [q, q + 1, q + round_ + 1, q + 1, q + round_ + 2, q + round_ + 1]: st.add_index(k)
	var from := rows * (round_ + 1)
	# tail, back fin, belly fin: thin sheets
	for tri: Array in [[Vector3(0, 0, 0.24), Vector3(0, 0.20, 0.50), Vector3(0, 0.02, 0.38)], [Vector3(0, 0, 0.24), Vector3(0, 0.02, 0.38), Vector3(0, -0.20, 0.50)], [Vector3(0, 0.26, -0.14), Vector3(0, 0.44, 0.03), Vector3(0, 0.20, 0.08)], [Vector3(0, -0.24, 0.0), Vector3(0, -0.36, 0.12), Vector3(0, -0.14, 0.18)]]:
		for v: Vector3 in tri:
			st.set_uv(Vector2(v.z + 0.5, 2.0))
			st.add_vertex(v)
			st.add_index(from); from += 1
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://actors/shoal.gdshader")
	var backs := PackedColorArray(); var sides := PackedColorArray(); var marks := PackedColorArray(); var deep := PackedFloat32Array()
	for l: Array in LOOKS: backs.append(l[0]); sides.append(l[1]); marks.append(l[2]); deep.append(l[3])
	m.set_shader_parameter("backs", backs); m.set_shader_parameter("sides", sides); m.set_shader_parameter("marks", marks); m.set_shader_parameter("deep", deep)
	st.set_material(m)
	return st.commit()
