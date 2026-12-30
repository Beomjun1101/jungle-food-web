class_name OwnFace
extends Node3D
## Your own muzzle and jaws, in front of your eyes. They are cut from the same body that others see,
## and stand low in the picture until you bite.

## long, flat: how much a short face is drawn out forward and pressed down for its owner.
## low: how far below the middle of the picture the closed muzzle stays, in degrees. back: how far behind the eyeballs
## you look from, as part of the muzzle's length. open: how far the jaw turns. jut: how far it comes forward in a bite.
## seam: where to split two lips bound to the same bone, from head (0) to hinge (1).
## roof: how far the palate can arch as a fraction of the snout length.
## broad: relative spread of the lower arcade. lift: how far the skull bends back.
const LOOK := {
	"frog": {},
	"rat": {"roof": 0.018, "long": 1.72, "flat": 0.63, "slim": 0.54, "sink": 0.42, "low": 27.0, "back": 0.20, "open": 0.29, "jut": 0.56, "raise": 0.14, "broad": 1.25, "lift": 0.13, "teeth": {"incisors": 0.58}},
	"paca": {"long": 1.53, "flat": 0.64, "slim": 0.58, "sink": 0.39, "low": 25.0, "back": 0.2, "open": 0.20, "jut": 0.88, "raise": 0.71, "broad": 1.44, "lift": 0.15, "teeth": {"incisors": 0.90}},
	"armadillo": {"roof": 0.018, "long": 1.26, "flat": 0.73, "slim": 0.78, "sink": 0.39, "low": 24.0, "back": 0.18, "open": 0.21, "jut": 0.25, "raise": 0.02, "broad": 1.46, "lift": 0.13, "teeth": {"many": 7, "long": 0.005, "thin": 0.34, "fang": 0.4, "row": 0.62, "chin": 1}},
	"tegu": {"roof": 0.018, "long": 1.37, "flat": 0.72, "slim": 0.78, "sink": 0.36, "low": 23.0, "back": 0.11, "open": 0.30, "jut": 0.38, "raise": 0.08, "broad": 1.65, "lift": 0.15, "teeth": {"many": 11, "long": 0.0045, "thin": 0.23, "fang": 0.75, "more": 0.5, "row": 0.86, "chin": -1}},
	"tayra": {"long": 1.75, "flat": 0.62, "slim": 0.62, "sink": 0.41, "low": 23.5, "back": 0.22, "open": 0.33, "jut": 0.59, "raise": 0.18, "broad": 1.76, "lift": 0.16, "teeth": {"many": 7, "long": 0.006, "thin": 0.20, "fang": 0.65, "more": 1.8, "row": 0.78, "chin": -2}},
	"margay": {"long": 2.35, "flat": 0.56, "slim": 0.50, "sink": 0.43, "low": 22.5, "back": 0.22, "open": 0.41, "jut": 0.96, "raise": 0.59, "broad": 2.20, "lift": 0.16, "teeth": {"many": 7, "long": 0.0072, "thin": 0.16, "fang": 0.64, "more": 2.1, "row": 0.80, "chin": -4}},
	"catfish": {"hide": 1.5, "seam": 0.16, "long": 1.16, "flat": 0.74, "slim": 0.9, "sink": 0.20, "low": 25.0, "back": 0.11, "open": 0.40, "jut": 0.46, "raise": 0.20, "broad": 1.17, "lift": 0.16, "teeth": {"many": 14, "long": 0.008, "thin": 0.29, "fang": 0.5, "row": 0.75, "chin": 1}},
	"eel": {"hide": 1.45, "long": 1.70, "flat": 0.58, "slim": 0.68, "sink": 0.40, "low": 24.0, "back": 0.12, "open": 0.39, "jut": 0.36, "raise": 0.14, "broad": 1.35, "lift": 0.14, "teeth": {"many": 8, "long": 0.004, "thin": 0.24, "fang": 0.5, "row": 0.82, "chin": 1}},
	"arapaima": {"hide": 1.6, "seam": 0.06, "long": 1.36, "flat": 0.60, "slim": 0.91, "sink": 0.31, "low": 24.0, "back": 0.13, "open": 0.47, "jut": 0.58, "raise": 0.27, "broad": 1.55, "lift": 0.12, "teeth": {"many": 12, "long": 0.009, "thin": 0.20, "fang": 0.62, "row": 0.86, "chin": 1}},
	"dolphin": {"roof": 0.018, "long": 1.0, "flat": 0.72, "slim": 0.96, "sink": 0.34, "low": 25.0, "back": 0.09, "open": 0.19, "jut": 0.21, "raise": 0.10, "broad": 1.60, "lift": 0.18, "teeth": {"many": 20, "long": 0.0075, "thin": 0.26, "fang": 0.7, "row": 0.77, "chin": 1}},
	"boa": {"roof": 0.018, "seam": 0.14, "long": 1.96, "flat": 0.67, "slim": 0.62, "sink": 0.45, "low": 25.0, "back": 0.18, "open": 0.38, "jut": 0.44, "raise": 0.09, "broad": 1.26, "lift": 0.17, "teeth": {"many": 12, "long": 0.0023, "thin": 0.20, "fang": 0.75, "row": 0.87, "chin": 1}},
	"anaconda": {"roof": 0.018, "seam": 0.18, "long": 1.92, "flat": 0.68, "slim": 0.66, "sink": 0.43, "low": 24.0, "back": 0.2, "open": 0.39, "jut": 0.42, "raise": 0.07, "broad": 1.22, "lift": 0.17, "teeth": {"many": 13, "long": 0.0021, "thin": 0.21, "fang": 0.70, "row": 0.84, "chin": 1}},
	"piranha": {"hide": 1.6, "long": 1.9, "flat": 0.45, "slim": 0.8, "sink": 0.35, "low": 24.0, "back": 0.05, "open": 0.45, "jut": 0.45, "raise": 0.3, "broad": 1.5, "lift": 0.10, "teeth": {"many": 9, "long": 0.022, "thin": 0.36, "flat": 0.35, "fang": 0.9, "row": 0.9}},
	"agouti": {"long": 1.60, "flat": 0.68, "slim": 0.61, "sink": 0.39, "low": 26.0, "back": 0.18, "open": 0.28, "jut": 0.73, "raise": 0.262, "broad": 1.4, "lift": 0.15, "teeth": {"incisors": 1.0}},
	"otter": {"long": 1.96, "flat": 0.58, "slim": 0.56, "sink": 0.40, "low": 23.5, "back": 0.24, "open": 0.36, "jut": 0.71, "raise": 0.39, "broad": 2.06, "lift": 0.14, "teeth": {"many": 7, "long": 0.0060, "thin": 0.20, "fang": 0.64, "more": 1.8, "row": 0.78, "chin": -3}},
	"puma": {"long": 2.30, "flat": 0.56, "slim": 0.52, "sink": 0.41, "low": 22.5, "back": 0.22, "open": 0.41, "jut": 0.84, "raise": 0.42, "broad": 2.10, "lift": 0.16, "teeth": {"many": 7, "long": 0.0072, "thin": 0.16, "fang": 0.64, "more": 2.1, "row": 0.80, "chin": -4}},
	"blackcaiman": {"low": 23.0, "back": 0.11, "behind": 0.10, "open": 0.27, "jut": 0.19, "raise": 0.10, "broad": 1.53, "lift": 0.235, "teeth": {"many": 18, "long": 0.009, "thin": 0.19, "fang": 0.64, "more": 0.9, "row": 0.87, "chin": 1}},
	"tapeti": {"long": 1.7, "flat": 0.6, "slim": 0.5, "sink": 0.45, "low": 26.0, "back": 0.2, "open": 0.22, "jut": 0.3, "raise": 0.0, "broad": 1.2, "lift": 0.08},
	"ocelot": {"long": 2.2, "flat": 0.55, "slim": 0.5, "sink": 0.45, "low": 23.0, "back": 0.2, "open": 0.45, "jut": 0.75, "raise": 0.45, "broad": 2.3, "lift": 0.15, "teeth": {"many": 8, "long": 0.0075, "thin": 0.26, "fang": 0.72, "more": 2.6, "row": 0.8}},
	"caiman": {"low": 22.0, "back": 0.10, "behind": 0.1, "open": 0.24, "jut": 0.2, "raise": 0.2, "broad": 1.9, "lift": 0.24, "teeth": {"many": 17, "long": 0.0085, "thin": 0.24, "fang": 0.62, "more": 0.9, "row": 0.85}},
	"jaguar": {"long": 2.0, "flat": 0.55, "slim": 0.5, "sink": 0.45, "low": 23.0, "back": 0.2, "open": 0.45, "jut": 0.75, "raise": 0.42, "broad": 2.1, "lift": 0.15, "teeth": {"many": 8, "long": 0.008, "thin": 0.28, "fang": 0.72, "more": 2.6, "row": 0.8}}}

var look: Dictionary = {}
var muzzle := MeshInstance3D.new()
var jaw := MeshInstance3D.new()
var _body: AnimalBody
var _hinge := Vector3.ZERO
var _eye := Vector3.ZERO
var _rest_angle := 0.0
var _edge := 0.90
var _field := 0.0
var _tip := 0.0
var _nose := Vector3.ZERO            ## the foremost point of your muzzle
var food := ""                       ## what is between your teeth: "", meat, grass, leaf or fruit
var left := 0.0                      ## how much of it is still there, 1..0
var _bit := MeshInstance3D.new()

func setup(body: AnimalBody, role: String) -> void:
	_body = body
	look = LOOK[role]
	for n: MeshInstance3D in [muzzle, jaw, _bit]:       # also for a frog, which sees nothing of them
		add_child(n)
		_plain(n)
	_bit.visible = false
	if look.is_empty(): return
	var f := _cut(body, look)
	_hinge = f.hinge
	_eye = f.view
	_tip = f.tip
	_nose = f.nose
	_field = Roles.ALL[role].fov
	_rest_angle = f.angle
	# A caiman looks along the length of its jaws. A rodent sees only
	# a sliver of its nose in the lower margin of its much wider field.
	if role in ["caiman", "blackcaiman"]: _edge = 0.77
	elif role in ["boa", "anaconda", "tegu", "armadillo", "dolphin"]: _edge = 0.84
	for k: int in [1, 2]:
		var n := muzzle if k == 1 else jaw
		n.mesh = f.get("muzzle" if k == 1 else "jaw")
		n.material_override = body.mesh.material_override
		n.set_instance_shader_parameter("own", body.mesh.get_instance_shader_parameter("own"))
		for extra: String in ["flesh%d" % k, "teeth%d" % k]:
			var m: Variant = f.get(extra)
			if m == null or m.get_surface_count() == 0: continue
			var x := MeshInstance3D.new()
			x.mesh = m
			n.add_child(x)
			_plain(x)
	pose(0.0, 0.0)

func _plain(n: MeshInstance3D) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 1.0

## gape: 0 closed, 1 as wide as it goes.
## toss: 0 at rest, 1 with the head thrown back for a bite. It stays back while the jaws snap shut.
func pose(gape: float, toss: float, fov := 0.0) -> void:
	if look.is_empty(): return
	var s := _body.size
	# Only the tip of the snout enters the lower periphery. In particular
	# looking over one's nose cannot reveal the roof of one's own mouth.
	toss = clampf(toss, 0.0, 1.0)
	# Compose the resting view in screen space. A fixed skull angle alone
	# makes the nose loom up whenever the field widens on a sprint.
	var tilt := float(look.lift) * 0.67 * toss
	if not look.has("hide"):
		var half_view := deg_to_rad(fov if fov > 0.0 else _field) * 0.5
		var lower := maxf(0.0, atan(tan(half_view) * _edge) - _rest_angle)
		# Release the full bite, chew and drinking poses around the same eye.
		tilt -= lower * (1.0 - smoothstep(0.0, 1.0, maxf(toss, _body.feed)))
	var place := Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3.ONE * s), -_eye * s)
	var about := Transform3D(Basis(), _hinge)
	# While resting, a snake's two flexible lower jaw halves fit inside the skull.
	# They spread apart as it bites to expose its hooked teeth.
	if _body.plan == AnimalBody.Plan.SNAKE:
		about.basis = Basis.from_scale(Vector3(lerpf(0.71, 1.0, toss), 1.0, 1.0))
	# a fish has its eyes at its sides and sees nothing of itself, until its jaws shoot forward
	if look.has("hide"):
		place.origin.y -= _tip * float(look.hide) * s * (1.0 - toss)
		visible = toss > 0.03
	muzzle.transform = place
	jaw.transform = place * about * Transform3D(Basis(Vector3.RIGHT, -float(look.open) * gape), Vector3(0, float(look.raise) * 0.30, -float(look.jut) * 0.44) * _tip * toss) * Transform3D(Basis(), -_hinge)

## Puts a bite of food between your teeth, or takes it away.
func hold(what: String, still: float, chew: float) -> void:
	left = still
	if look.is_empty(): return
	if what != food:
		food = what
		_bit.mesh = _morsel(what) if what != "" else null
	_bit.visible = what != "" and still > 0.02
	if not _bit.visible: return
	# it is drawn in little by little, and moves with the jaw
	# Keep food under the bridge of the nose throughout the bite. A
	# swallowed morsel travels back towards the hinge, never above the lip.
	var pull := Vector3(0, -_tip * (0.25 + 0.09 * chew), _tip * 0.42 * (1.0 - still))
	var turn := Basis(Vector3.BACK, 0.12 * sin(chew * 5.0)) * Basis.from_scale(Vector3.ONE * lerpf(0.35, 1.0, still))
	_bit.transform = muzzle.transform * Transform3D(turn, _nose + pull)

func _morsel(what: String) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.55
	if what in ["grass", "leaf"]:
		for i in (7 if what == "grass" else 3):
			var side := -1.0 if i % 2 == 0 else 1.0
			var long := _tip * (0.75 + 0.35 * sin(i * 2.3))
			var wide := _tip * (0.035 if what == "grass" else 0.17)
			var way := Vector3(side * (0.95 - 0.10 * i), 0.10 + 0.06 * sin(i * 1.7), -0.30 - 0.13 * i).normalized()
			var across := way.cross(Vector3.UP).normalized() * wide
			var tint := Color(0.20, 0.36, 0.09).lerp(Color(0.40, 0.50, 0.16), fposmod(i * 0.37, 1.0))
			for k in 5:
				var a := k / 5.0; var b := (k + 1) / 5.0
				var pa := way * long * a - Vector3.UP * long * 0.55 * a * a; var pb := way * long * b - Vector3.UP * long * 0.55 * b * b
				var wa := sin(PI * minf(1.0, a + 0.12)) if what == "leaf" else 1.0 - a; var wb := sin(PI * minf(1.0, b + 0.12)) if what == "leaf" else 1.0 - b
				for q: Vector3 in [pa - across * wa, pb - across * wb, pa + across * wa, pa + across * wa, pb - across * wb, pb + across * wb]:
					st.set_color(tint)
					st.add_vertex(q)
	else:
		var ball := SphereMesh.new()
		ball.radius = _tip * (0.19 if what == "meat" else 0.18); ball.height = ball.radius * 2.0; ball.radial_segments = 28; ball.rings = 16
		var a := ball.get_mesh_arrays()
		var ps: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i: int in a[Mesh.ARRAY_INDEX]:
			var q := ps[i]
			var lump := 0.0
			if what == "meat":
				lump = sin(q.x / _tip * 19.0) * cos(q.z / _tip * 16.0 + 1.0) * 0.16 + sin(q.y / _tip * 27.0 + q.x / _tip * 11.0) * 0.08
				# dark red flesh in strands, with pale sinew between them
				var strand := pow(0.5 + 0.5 * sin((q.x * 0.9 + q.y * 0.5) / _tip * 62.0 + sin(q.z / _tip * 23.0) * 1.6), 5.0)
				st.set_color(Color(0.34, 0.06, 0.05).lerp(Color(0.56, 0.17, 0.13), clampf(0.5 + lump * 3.0, 0.0, 1.0)).lerp(Color(0.74, 0.56, 0.47), strand * 0.55))
			else: st.set_color(Color(0.55, 0.16, 0.05))
			st.add_vertex(Vector3(q.x * (1.25 if what == "meat" else 1.0), q.y * 0.75, q.z) * (1.0 + lump))
		m.roughness = 0.42
	st.generate_normals()
	st.set_material(m)
	return st.commit()

## The tip of your nose, in the measures of the camera.
func nose() -> Vector3: return muzzle.transform * _nose

## The wet inside of the mouth: a floor on the jaw and a roof under the muzzle.
func _flesh(rim: Dictionary, step: float, eye: Vector3, lower: bool, L: float, tip: float, roof: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ways: Array = rim.keys().filter(func(k: int) -> bool: return rim[k][0 if lower else 2] > 0.0 and is_finite(rim[k][1 if lower else 3]) and (lower or k * step > tip * 0.45 and k * step < tip * 0.8))
	ways.sort()
	# A snake's body may be forty times longer than the nose. Limit the curve
	# of the roof to the mouth itself or the gum shows through the skin above.
	var depth := minf(L * 0.006, tip * roof) if roof > 0.0 else L * 0.006
	var up := 1.0 if lower else -1.0
	for n in ways.size():
		var e: Array = rim[ways[n]]
		var x: float = e[0] * (0.90 if roof > 0.0 else 0.80) if lower else e[2] * 0.70
		var y: float = (e[1] if lower else e[3]) + up * L * 0.0015
		if not lower and roof > 0.0:
			y -= depth
			if is_finite(e[1]): y = minf(y, e[1] - depth)
		for j in 5:
			var u := (j - 2) / 2.0
			st.set_color(Color(0.42, 0.13, 0.12).lerp(Color(0.24, 0.05, 0.05), 1.0 - float(n) / ways.size()))
			st.add_vertex(Vector3(u * x, y - up * depth * (1.0 - u * u), eye.z - ways[n] * step))
	for n in ways.size() - 1: for j in 4:
		var a := n * 5 + j
		for k: int in ([a, a + 5, a + 1, a + 1, a + 5, a + 6]): st.add_index(k)
	if ways.size() > 1: st.generate_normals(not lower)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.2
	m.metallic_specular = 0.7
	st.set_material(m)
	return st.commit() if ways.size() > 1 else ArrayMesh.new()

## The part of your own face that you can see: what lies in front of your eyes.
## Two stiff pieces, muzzle and lower jaw, in the measures of the resting body, both with their teeth.
## eye: the middle between the eyeballs. hinge: where the jaw turns. tip: how far the mouth goes forward.
func _cut(body: AnimalBody, bite: Dictionary) -> Dictionary:
	var mesh := body.mesh
	var skeleton := body.skeleton
	var _rest := body._rest
	var _i := body._i
	var L: float = AnimalBody._shapes[body.shape].length
	# Expedition keeps the entire hidden body. The climb keeps a copy
	# of the original head before cutting it out of the visible torso.
	var source: Mesh = body._face_source if body._face_source != null else mesh.mesh
	var a: Array = source.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var jaw := {}; var head := {}
	for i in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(i)
		var n := skeleton.get_bone_name(b) if b >= 0 else String(mesh.skin.get_bind_name(i))
		if n == "jaw": jaw[i] = true
		if n == "head": head[i] = true
	var eye := Vector3.ZERO; var eyes := 0
	for i in v.size():
		if c[i].b > 0.95: eye += v[i]; eyes += 1
	eye = eye / eyes if eyes > 0 else _rest[_i.head]
	eye.x = 0.0
	# A short face falls away so steeply that its owner sees nothing of it. Drawn out a little, the bridge of the nose shows.
	var hinge: Vector3 = _rest[_i.jaw]
	# A few skulls bind both lips to the head. Split their skin along the mouth
	# before shaping the first-person view so the lower half can pivot on the jaw.
	var lower := PackedByteArray()
	if bite.has("seam"):
		var skull: Vector3 = _rest[_i.head]
		var line := lerpf(skull.y, hinge.y, bite.seam)
		lower.resize(v.size())
		for i in v.size(): lower[i] = 1 if v[i].y < line else 0
	var long: float = bite.get("long", 1.0); var flat: float = bite.get("flat", 1.0)
	if long != 1.0 or flat != 1.0:
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in v.size():
			v[i].x *= float(bite.get("slim", 1.0))
			if v[i].z < eye.z: v[i].z = eye.z + (v[i].z - eye.z) * long
			if v[i].y > hinge.y: v[i].y = hinge.y + (v[i].y - hinge.y) * flat
			nr[i] = Vector3(nr[i].x, nr[i].y / flat, nr[i].z / long).normalized()
		a[Mesh.ARRAY_NORMAL] = nr
		a[Mesh.ARRAY_VERTEX] = v
	var most := 0.0            # some skulls give the jaw bone only half of the skin
	for i in v.size():
		var w := 0.0
		for k in per: if jaw.has(bones[i * per + k]): w += weights[i * per + k]
		most = maxf(most, w)
	var part := PackedByteArray(); part.resize(v.size())          # 0 not seen, 1 muzzle, 2 jaw
	var rim := {}             # z in steps -> [jaw: widest x, top y; muzzle: widest x, lowest y]
	var tip := 0.0
	for i in v.size():
		if c[i].b < 0.3: tip = maxf(tip, eye.z - v[i].z)
	# the brow sinks away under your eye: the tip of the nose is the highest thing you see of yourself
	var sink: float = bite.get("sink", 0.0)
	if sink > 0.0:
		for i in v.size(): v[i].y -= maxf(0.0, v[i].z - eye.z + tip * 0.75) * sink
		a[Mesh.ARRAY_VERTEX] = v
	var reach_back := tip * (float(bite.back) + float(bite.get("behind", 1.2)))      # skin as far as under your own eye, so that it has no open end
	var step: float = minf(L * 0.006, tip * 0.06) if not lower.is_empty() else L * 0.006
	for i in v.size():
		if c[i].b > 0.62 or (body.shape in ["agouti", "rat", "paca", "catfish"] and c[i].b > 0.3): continue  # eyes, fins, edge-on whiskers
		var j := 0.0; var h := 0.0
		for k in per:
			if jaw.has(bones[i * per + k]): j += weights[i * per + k]
			if head.has(bones[i * per + k]): h += weights[i * per + k]
		var below := lower[i] == 1 if not lower.is_empty() else j > most * 0.45
		if j + h < 0.6 or v[i].z > (hinge.z if below else eye.z + reach_back): continue
		part[i] = 2 if below else 1
		# A lower jaw fits inside the upper arcade. A small flare remains
		# when the jaw opens, but the gums never extend around the temples.
		if part[i] == 2: v[i].x *= lerpf(0.94, float(bite.broad), 0.065)
		tip = maxf(tip, eye.z - v[i].z)
	# where you look from: just high enough that the front half of the muzzle stays low in the picture
	var view := Vector3(0, -INF, eye.z + float(bite.back) * tip)
	var slope := tan(deg_to_rad(float(bite.low) + 2.5))
	for i in v.size():
		if part[i] == 1 and c[i].b < 0.3 and view.z - v[i].z > 0.0: view.y = maxf(view.y, v[i].y + (view.z - v[i].z) * slope)
	# brow and cheeks that would stand in the way are left out: with two eyes you look past them
	for i in v.size():
		if part[i] == 1 and v[i].y > view.y - (view.z - v[i].z) * slope * 0.98: part[i] = 0
	a[Mesh.ARRAY_VERTEX] = v
	for i in v.size():
		if part[i] == 0 or c[i].b > (0.16 if body.shape == "catfish" else 0.3): continue            # whiskers do not count
		var at := floori((eye.z - v[i].z) / step)
		if not rim.has(at): rim[at] = [0.0, -INF, 0.0, INF]
		if part[i] == 2: rim[at][0] = maxf(rim[at][0], absf(v[i].x)); rim[at][1] = maxf(rim[at][1], v[i].y)
		else: rim[at][2] = maxf(rim[at][2], absf(v[i].x)); rim[at][3] = minf(rim[at][3], v[i].y)
	var nose := Vector3(0, 0, INF)
	for i in v.size(): if part[i] == 1 and c[i].b < 0.3 and v[i].z < nose.z: nose = Vector3(0, v[i].y, v[i].z)
	var out := {"hinge": hinge, "eye": eye, "tip": tip, "view": view, "nose": nose, "angle": atan(slope)}
	for want: int in [1, 2]:
		var st := {}
		var order := PackedInt32Array(); var ix := PackedInt32Array()
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, all.size(), 3):
			var x := part[all[t]]; var y := part[all[t + 1]]; var z := part[all[t + 2]]
			if x == 0 or y == 0 or z == 0 or maxi(x, maxi(y, z)) != want: continue
			for k in 3:
				var i := all[t + k]
				if not st.has(i): st[i] = order.size(); order.append(i)
				ix.append(st[i])
		if order.is_empty(): continue
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if a[what] == null: continue
			var few: Variant = a[what].duplicate(); few.resize(order.size())
			for i in order.size(): few[i] = a[what][order[i]]
			arr[what] = few
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out["muzzle" if want == 1 else "jaw"] = m
		out["flesh%d" % want] = _flesh(rim, step, eye, want == 2, L, tip, bite.get("roof", 0.0))
		if bite.has("teeth"): out["teeth%d" % want] = _teeth(rim, step, eye, bite.teeth, want == 2, L)
	return out

## Cones along the edge of the mouth. teeth: {many, long, thin, fang: at which part the long ones stand}
func _teeth(rim: Dictionary, step: float, eye: Vector3, t: Dictionary, lower: bool, L: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Short muzzles have only one or two rows of chin in front of the eyes.
	var start: int = t.get("chin", 1) if lower else 1
	var ways: Array = rim.keys().filter(func(k: int) -> bool: return k >= start and rim[k][0 if lower else 2] > 0.0 and is_finite(rim[k][1 if lower else 3]))
	ways.sort()
	if ways.is_empty(): return st.commit()
	var last: int = ways[-1]
	if t.has("incisors"):
		var at: int = last if lower else ways[roundi((ways.size() - 1) * 0.82)]
		var base := Vector3(0, rim[at][1 if lower else 3], eye.z - at * step)
		return _incisors(base, lower, L * float(t.incisors))
	var from := start if start < 0 else int(last * (1.0 - float(t.get("row", 0.8))))
	var up := 1.0 if lower else -1.0
	for i in int(t.many):
		var f := (i + 0.5) / float(t.many)
		var want := lerpf(from, last - 1, f)
		var near: int = ways[0]
		for k: int in ways: if absf(k - want) < absf(near - want): near = k
		var e: Array = rim[near]
		var along := float(near)
		if t.has("chin") and ways.size() > 1:
			# Interpolate the gum line so consecutive teeth never share a root on a sparse jaw.
			var j := clampi(ways.bsearch(want), 1, ways.size() - 1)
			var a: int = ways[j - 1]; var b: int = ways[j]
			along = clampf(want, a, b)
			var u := inverse_lerp(a, b, along)
			e = rim[a].duplicate()
			for k: int in ([0, 1] if lower else [2, 3]): e[k] = lerpf(e[k], rim[b][k], u)
		var fang := exp(-pow((f - float(t.fang)) / 0.07, 2.0))
		var long: float = L * t.long * (0.55 + 0.45 * sin(i * 2.7) * 0.5 + 0.2 + fang * float(t.get("more", 0.0)))
		for side: float in [-1.0, 1.0]:
			var x: float = (e[0] if lower else e[2]) * lerpf(0.90, 0.55, pow(f, 6.0)) * (1.0 + (0.0 if lower else 0.35) * fang) * side
			var y: float = e[1] if lower else e[3]
			if not lower and _body.plan == AnimalBody.Plan.SNAKE:
				# The upper teeth sit inside the lip of the broad, low skull.
				x *= 0.68
				y -= 0.002 * L
			cone(st, Vector3(x, y - up * L * 0.002, eye.z - along * step), Vector3(-side * long * 0.12, up * long, -long * 0.10), long * float(t.thin) * (1.0 + 0.5 * fang), t.get("flat", 1.0))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.82, 0.70)
	m.roughness = 0.22
	m.metallic_specular = 0.7
	st.set_material(m)
	return st.commit()

## A rodent cuts with two curved blades at the front of each jaw.
func _incisors(base: Vector3, lower: bool, L: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := 1.0 if lower else -1.0
	var width := L * 0.0058
	for side: float in [-1.0, 1.0]:
		var tooth := PackedVector3Array()
		for i in 5:
			var f := i / 4.0
			var center := base + Vector3(side * width * 1.08, up * L * (f * 0.028 - 0.005), -L * 0.012 * f * (2.0 - f))
			var depth := width * (0.77 - 0.64 * f * f)
			for p: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
				tooth.append(center + Vector3(p.x * width, 0, p.y * depth))
		for i in 16:
			var j := i + 1 if i % 4 != 3 else i - 3
			for k: int in [i, j, i + 4, i + 4, j, j + 4]: st.add_vertex(tooth[k])
		for k: int in [16, 17, 18, 16, 18, 19]: st.add_vertex(tooth[k])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.65, 0.35)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.28
	st.set_material(m)
	return st.commit()

static func cone(st: SurfaceTool, foot: Vector3, way: Vector3, r: float, flat: float) -> void:
	var faces: Array = []
	for i in 7:
		var p := Vector3(cos(TAU * i / 7) * flat, 0, sin(TAU * i / 7)); var q := Vector3(cos(TAU * (i + 1) / 7) * flat, 0, sin(TAU * (i + 1) / 7))
		for k: Array in [[foot + p * r, p], [foot + way * 0.55 + p * r * 0.62, p], [foot + q * r, q], [foot + q * r, q], [foot + way * 0.55 + p * r * 0.62, p], [foot + way * 0.55 + q * r * 0.62, q], [foot + way * 0.55 + p * r * 0.62, p], [foot + way, p], [foot + way * 0.55 + q * r * 0.62, q]]:
			faces.append(k)
	for t in range(0, faces.size(), 3):
		var n: Vector3 = (faces[t + 1][0] - faces[t][0]).cross(faces[t + 2][0] - faces[t][0])
		var out: Vector3 = faces[t][1] + faces[t + 1][1] + faces[t + 2][1]
		for k: int in ([t, t + 1, t + 2] if n.dot(out) < 0.0 else [t, t + 2, t + 1]):          # seen from outside, whichever way the tooth points
			st.set_normal(faces[k][1].normalized()); st.add_vertex(faces[k][0])
