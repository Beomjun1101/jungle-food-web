class_name AnimalBody
extends Node3D
## The visible body of one animal. Nothing is a recorded clip: legs reach for the ground, wings
## fold and beat, snakes and fish bend, all from how fast the animal really moves.

enum Plan { LEGS, HOPPER, BIRD, SNAKE, FISH, WHALE, RAY }
const SHELLS := 9
const HOPPERS := ["frog", "treefrog", "toad", "pipa"]
const OARS := {"caiman": 1.25, "otter": 1.05}          ## they swim with the tail and lay their legs back; how deep they lie, in leg lengths
const BOUNDERS := ["tapeti", "agouti", "acouchi", "paca", "rat", "mouse_opossum", "opossum"]

static var _coats: Dictionary = {}
static var _shapes: Dictionary = {}
static var _materials: Dictionary = {}

var kind := ""
var shape := ""
var plan := Plan.LEGS
var size := 1.0                ## scale of the body
var length := 1.0              ## metres, nose to tail
var stand := 0.0               ## height of the body's origin above its feet
var skeleton: Skeleton3D
var mesh: MeshInstance3D

# how it is moving; set these, then call animate()
var speed := 0.0
var turn := 0.0
var crouch := 0.0
var feed := 0.0
var reach := 0.0               ## 0..1 paws thrown forward in a pounce or strike
var own := 0.0                    ## 1 for the body you wear yourself: its paws reach up into your view
var peek := 0.0                   ## 0..1: the front feet stand forward, under your own lowered eyes
var afloat := 0.0              ## 0..1 swimming
var air := 0.0                 ## 0..1 off the ground
var flying := false
var glide := 0.0                ## bird holds the primaries out between powered strokes
var landing := 0.0              ## feet forward and tail down before touchdown
var look := Vector2.ZERO       ## yaw, pitch of the head
var hark := INF                ## where the ears listen: an angle to the left of the nose, INF = nothing special
var fear := 0.0                ## 0..1 ears pressed back
var dead := 0.0

var _phase := 0.0
var _ears := [0.0, 0.0]          ## how far each ear is turned to the left now
var _press := 0.0
var _brake := 0.0
var _was := 0.0
var _time := 0.0
var _rest: Array = []          ## resting position of each bone
var _i: Dictionary = {}
var _legs: Array = []
var _fold := 1.0
var _sit := 0.62                   ## how upright a bird sits
var _folded := 0.86               ## length of the folded wing against the open one
var _snake: Array = []
var _tail: Array = []
var _shell_mat: ShaderMaterial
var _bird := false
var _height := 0.3
var _full := 1.0
var _face_source: Mesh            ## the whole body, before the head was cut out

static func coats() -> Dictionary:
	if _coats.is_empty():
		_coats = JSON.parse_string(FileAccess.get_file_as_string("res://data/coats.json"))
		_shapes = JSON.parse_string(FileAccess.get_file_as_string("res://data/shapes.json"))
	return _coats

static func size_of(kind_id: String) -> float:
	return coats()[kind_id].scale * _shapes[coats()[kind_id].shape].length

## indiv: the animal in the ecosystem (size, coat, age ... make it itself)
static func make(kind_id: String, indiv: Dictionary, grown := 1.0) -> AnimalBody:
	var b := AnimalBody.new()
	b._build(kind_id, indiv, grown)
	return b

func _build(kind_id: String, indiv: Dictionary, grown: float) -> void:
	kind = kind_id
	var c: Dictionary = coats()[kind_id]
	shape = c.shape
	_sit = c.get("sit", 0.62)
	size = c.scale * float(indiv.get("size", 1.0)) * grown
	_full = size
	length = _shapes[shape].length * size
	var scene: Node3D = (load("res://assets/animals/%s.glb" % shape) as PackedScene).instantiate()
	add_child(scene)
	scene.scale = Vector3.ONE * size
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	mesh = scene.find_children("*", "MeshInstance3D", true, false)[0]
	for i in skeleton.get_bone_count():
		_i[skeleton.get_bone_name(i)] = i
		_rest.append(skeleton.get_bone_global_rest(i).origin)
	for part: String in String(c.get("parts", "")).split(";", false):      # relatives share a body, but not the size of ears or a nose leaf
		for n: String in _i:
			if n.begins_with(part.get_slice(":", 0)): skeleton.set_bone_pose_scale(_i[n], Vector3.ONE * maxf(0.001, float(part.get_slice(":", 1))))
	mesh.material_override = _material(kind_id, c)
	_shell_mat = mesh.material_override.next_pass
	mesh.set_instance_shader_parameter("own", Vector4(indiv.get("coat", 0.5), fposmod(float(indiv.get("coat", 0.5)) * 7.3, 1.0), fposmod(float(indiv.get("coat", 0.5)) * 13.7, 1.0), fposmod(float(indiv.get("boldness", 0.5)) * 5.1, 1.0)))
	mesh.extra_cull_margin = _shapes[shape].length
	_phase = float(indiv.get("coat", 0.0)) * 9.0
	_bird = _i.has("wr3")
	if _i.has("s0"): plan = Plan.SNAKE
	elif _bird: plan = Plan.BIRD
	elif _i.has("wr2"): plan = Plan.RAY
	elif not _i.has("hr1"): plan = Plan.WHALE if shape in ["dolphin", "tucuxi", "manatee"] else Plan.FISH
	elif shape in HOPPERS: plan = Plan.HOPPER
	if plan in [Plan.FISH, Plan.WHALE, Plan.RAY]: _materials[kind_id].set_shader_parameter("ripple", _shapes[shape].length * (0.012 if plan == Plan.FISH else 0.004))
	for n: String in ["fr", "fl", "hr", "hl"]:
		if _i.has(n + "4"):
			var j := [_i[n + "1"], _i[n + "2"], _i[n + "3"], _i[n + "4"]]
			_legs.append({"n": n, "j": j, "par": skeleton.get_bone_parent(j[0]), "front": n[0] == "f", "right": n[1] == "r"})
	for i in 12:
		if _i.has("tail%d" % i): _tail.append(_i["tail%d" % i])
	for i in 40:
		if _i.has("s%d" % i): _snake.append(_i["s%d" % i])
	if _bird: stand = -_rest[_i.hr4].y * size
	# a folded wing is bent twice, so it is short: it covers the side and ends over the root of the tail
	if _bird: _folded = clampf(_rest[_i.chest].distance_to(_rest[_i.get("tail0", _i.hips)]) * 1.55 / (_rest[_i.wr1].distance_to(_rest[_i.wr3]) * 1.75), 0.30, 0.86)
	_height = maxf(0.02, _rest[_i.hips].y - (_rest[_i.hr4].y if _i.has("hr4") else 0.0)) if _i.has("hips") else 0.05

static func _material(kind_id: String, c: Dictionary) -> ShaderMaterial:
	if _materials.has(kind_id): return _materials[kind_id]
	var m := ShaderMaterial.new()
	m.shader = preload("res://actors/coat.gdshader")
	for k: String in ["back", "belly", "mark", "second", "skin", "horn", "iris"]:
		if c.has(k): m.set_shader_parameter(k, Color(c[k]))
	var long: float = _shapes[c.shape].length
	m.set_shader_parameter("pattern", int(c.pattern))
	m.set_shader_parameter("pattern_size", c.size)
	m.set_shader_parameter("amount", c.amount)
	m.set_shader_parameter("scales", c.get("scales", 0.0))
	m.set_shader_parameter("wetlook", c.get("wet", 0.0))
	m.set_shader_parameter("slit", c.get("slit", 0.0))
	m.set_shader_parameter("rings", c.get("rings", 0.0))
	for k: String in ["flank", "core", "ocelli", "rows", "vary"]: m.set_shader_parameter(k, c.get(k, 0.0))
	if c.has("from") or c.has("to"): m.set_shader_parameter("pattern_span", Vector2(c.get("from", -99.0), c.get("to", 99.0)))
	if c.has("bare"): m.set_shader_parameter("bare", c.bare)
	if c.has("zones"): _paint_zones(m, c.zones)
	var bird: bool = c.has("horn") and not c.has("scales") or c.shape in ["songbird", "manakin", "antpitta", "hummingbird", "hermit", "topaz", "potoo", "hoatzin", "tinamou", "trumpeter", "guan"]
	m.set_shader_parameter("feather", 1.0 if bird else 0.0)
	var fur: float = c.get("fur", 0.0)
	if fur > 0.0:
		m.set_shader_parameter("fur", 0.0125 * fur * minf(1.0, long / 0.8 + 0.25))
		m.set_shader_parameter("strands", 430.0 / clampf(long, 0.25, 1.4))
		var next: ShaderMaterial = null
		for l in SHELLS:
			var s: ShaderMaterial = m.duplicate()
			s.set_shader_parameter("layer", float(SHELLS - l) / SHELLS)
			s.next_pass = next
			next = s
		m.next_pass = next
	_materials[kind_id] = m
	return m

## Places of a species that have their own colour. See the head of tools/build_coats.py.
static func _paint_zones(m: ShaderMaterial, text: String) -> void:
	var at := PackedVector4Array()
	var colours := PackedColorArray()
	for one: String in text.split(";"):
		var z := one.split(",")
		var c := Color(z[4])
		at.append(Vector4(float(z[0]), float(z[1]), float(z[2]), float(z[3])))
		colours.append(Color(c.r, c.g, c.b, "bhwao".find(z[5].to_lower()) + (10.0 if z[5] == z[5].to_upper() else 0.0)))
	m.set_shader_parameter("zone_count", at.size())
	at.resize(24)
	colours.resize(24)
	m.set_shader_parameter("zone_at", at)
	m.set_shader_parameter("zone_col", colours)

# ------------------------------------------------------------------ motion

func _rot(bone: int, pos: Vector3, b: Basis) -> void:
	skeleton.set_bone_global_pose(bone, Transform3D(b, pos))

func _from_parent(bone: int) -> Vector3:
	var p := skeleton.get_bone_parent(bone)
	if p < 0: return _rest[bone]
	return skeleton.get_bone_global_pose(p) * (_rest[bone] - _rest[p])

## A dead body turns brown and dull as it is taken apart, 0..1.
func soil(gone: float) -> void:
	var o: Vector4 = mesh.get_instance_shader_parameter("own")
	o.w = maxf(o.w, 1.0 + gone * 1.2)
	mesh.set_instance_shader_parameter("own", o)

## Changes the size of a living body: 1 is its own full size.
func grow(part: float) -> void:
	size = _full * part
	length = _shapes[shape].length * size
	(get_child(0) as Node3D).scale = Vector3.ONE * size
	if _bird: stand = -_rest[_i.hr4].y * size

## For the body you wear yourself: your head and neck would block your eyes, so they are cut out
## of what is drawn. The whole body still casts the shadow.
func wear() -> void:
	own = 1.0
	_face_source = mesh.mesh
	var whole: MeshInstance3D = mesh.duplicate()
	mesh.get_parent().add_child(whole)
	whole.skeleton = whole.get_path_to(skeleton) if whole.is_inside_tree() else mesh.skeleton
	whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	whole.material_override = _far_material()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gone := {}
	for i in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(i)
		var n := skeleton.get_bone_name(b) if b >= 0 else String(mesh.skin.get_bind_name(i))
		if n in ["neck", "head", "jaw", "ear_r", "ear_l", "fr1", "fl1"] or n in ["chest", "spine"] and _i.has("fr4"): gone[i] = true
	var a := mesh.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var count: int = a[Mesh.ARRAY_VERTEX].size()
	var per := bones.size() / count
	var cut := PackedByteArray()
	cut.resize(count)
	for v in count:
		var w := 0.0
		for j in per: if gone.has(bones[v * per + j]): w += weights[v * per + j]
		cut[v] = 1 if w > 0.3 else 0
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if cut[ix[t]] + cut[ix[t + 1]] + cut[ix[t + 2]] == 0: keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
	var move := PackedInt32Array()
	move.resize(count)
	move.fill(-1)
	var order := PackedInt32Array()
	for k in keep.size():
		var v := keep[k]
		if move[v] < 0:
			move[v] = order.size()
			order.append(v)
		keep[k] = move[v]
	mesh.skin = mesh.skin.duplicate()
	for n: String in ["fr", "fl"]: if _i.has(n + "4"): _add_sleeve(n)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for c in Mesh.ARRAY_MAX:
		if a[c] == null or c == Mesh.ARRAY_INDEX: continue
		var step: int = a[c].size() / count
		var arr: Variant = a[c].duplicate()
		arr.resize(order.size() * step)
		for k in order.size(): for j in step: arr[k * step + j] = a[c][order[k] * step + j]
		out[c] = arr
	out[Mesh.ARRAY_INDEX] = keep
	if _i.has("fr4"): _arms_only(out, per)
	for n: String in ["fr", "fl"]: if _i.has(n + "4"): _elbow(out, n, per)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	mesh.mesh = m

## Of a body with legs you see nothing but your forelegs: belly, flanks and hind feet are behind your eyes,
## and where they were cut from the shoulders they would show as shreds.
func _arms_only(arr: Array, per: int) -> void:
	var arm := {}
	for i in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(i)
		var n := skeleton.get_bone_name(b) if b >= 0 else String(mesh.skin.get_bind_name(i))
		if n in ["fr2", "fr3", "fr4", "fl2", "fl3", "fl4"]: arm[i] = n.left(2)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var low := _low_body()
	var keep := PackedByteArray(); keep.resize(v.size())
	for i in v.size():
		var w := {"fr": 0.0, "fl": 0.0}
		for k in per: if arm.has(bones[i * per + k]): w[arm[bones[i * per + k]]] += weights[i * per + k]
		var leg := "fr" if w.fr > w.fl else "fl"
		if w[leg] <= 0.5: continue
		# where the arm of a low body widens into its shoulder, a round one takes over
		var wrist: Vector3 = _rest[_i[leg + "3"]]; var elbow: Vector3 = _rest[_i[leg + "2"]]
		if low and not coats()[kind].has("scales") and (v[i] - wrist).dot((elbow - wrist).normalized()) > elbow.distance_to(wrist) * 0.72: continue
		keep[i] = 1
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if keep[ix[t]] + keep[ix[t + 1]] + keep[ix[t + 2]] == 3: out.append_array([ix[t], ix[t + 1], ix[t + 2]])
	arr[Mesh.ARRAY_INDEX] = out

## Low, wide bodies have thin arms on broad shoulders.
func _low_body() -> bool:
	# The tayra's short upper arm meets the ribcage along several seams.
	# Bridge its elbow with the same round section used by low runners.
	return shape == "tayra" or not (_rest[_i.fr1].y > _height * 0.9 and _height > 0.12)

## The upper end of a foreleg hangs on a bone of its own, which follows your eyes: see hang().
func _add_sleeve(leg: String) -> void:
	var at := Transform3D(Basis(), _rest[_i[leg + "1"]])
	var b := skeleton.add_bone(leg + "_sleeve")
	skeleton.set_bone_rest(b, at)
	skeleton.set_bone_pose_position(b, at.origin)
	_sleeves[leg] = [b, mesh.skin.get_bind_count()]
	if mesh.skin.get_bind_bone(0) >= 0: mesh.skin.add_bind(b, at.affine_inverse())
	else: mesh.skin.add_named_bind(leg + "_sleeve", at.affine_inverse())

## Leads both upper arms to a place below and behind your eyes, given in the measures of the skeleton.
## However you look or crouch, you never see where they end.
func hang(right: Vector3, left: Vector3) -> void:
	for l: Dictionary in _legs:
		if not _sleeves.has(l.n): continue
		var to: Vector3 = right if l.right else left
		var elbow: Vector3 = skeleton.get_bone_global_pose(l.j[1]).origin
		skeleton.set_bone_pose_position(_sleeves[l.n][0], to)
		skeleton.set_bone_pose_rotation(_sleeves[l.n][0], _turn(_rest[l.j[0]] - _rest[l.j[1]], to - elbow).get_rotation_quaternion())
var _sleeves := {}                ## fr / fl -> [its bone, its number in the skin]

## Your eyes are above your own chest and upper arms, which would only stand in the way.
## They are left out, and a plain sleeve leads from the elbow up out of your sight instead.
func _elbow(arr: Array, leg: String, per: int) -> void:
	var mine := {}
	for i in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(i)
		var n := skeleton.get_bone_name(b) if b >= 0 else String(mesh.skin.get_bind_name(i))
		if n in [leg + "2", leg + "3", leg + "4"]: mine[i] = true
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var limb := PackedByteArray(); limb.resize(v.size())
	for i in v.size():
		var w := 0.0
		for k in per: if mine.has(bones[i * per + k]): w += weights[i * per + k]
		limb[i] = 1 if w > 0.5 else 0
	# vertices that lie on the same spot count as one
	var same := {}; var to := PackedInt32Array(); to.resize(v.size())
	for i in v.size():
		if limb[i] == 0: continue
		var key := v[i].snapped(Vector3.ONE * 0.00005)
		if not same.has(key): same[key] = i
		to[i] = same[key]
	# shreds of skin between the arm and what was left out would hang in the air
	var whole := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var sum := limb[ix[t]] + limb[ix[t + 1]] + limb[ix[t + 2]]
		if sum == 0 or sum == 3: whole.append_array([ix[t], ix[t + 1], ix[t + 2]])
	ix = whole
	var edge := {}
	for t in range(0, ix.size(), 3):
		if limb[ix[t]] == 0: continue
		for k in 3:
			var a := to[ix[t + k]]; var b := to[ix[t + (k + 1) % 3]]
			if edge.has(Vector2i(b, a)): edge.erase(Vector2i(b, a))
			else: edge[Vector2i(a, b)] = true
	# Open seams around individual toes or claws are not the shoulder.
	# Connecting those edges to the arm stretches strips across the view.
	var wrist: Vector3 = _rest[_i[leg + "3"]]
	var forearm: Vector3 = _rest[_i[leg + "2"]] - wrist
	for e: Vector2i in edge.keys():
		if ((v[e.x] + v[e.y]) * 0.5 - wrist).dot(forearm) < 0.20 * forearm.length_squared():
			edge.erase(e)
	if edge.size() < 3: return
	var mid := Vector3.ZERO; var high := 0.0
	for e: Vector2i in edge: mid += (v[e.x] + v[e.y]) * 0.5
	mid /= edge.size()
	var up: Vector3 = (mid - _rest[_i[leg + "3"]]).normalized()
	for e: Vector2i in edge:
		var off := v[e.x] - mid
		high += (off - up * off.dot(up)).length() / edge.size()
	var more := {}          # what is added to each list
	var lower := -1            # the skin's number of the forearm
	for i: int in mine: if (skeleton.get_bone_name(mesh.skin.get_bind_bone(i)) if mesh.skin.get_bind_bone(i) >= 0 else String(mesh.skin.get_bind_name(i))) == leg + "2": lower = i
	var upper: int = _sleeves[leg][1]
	var shoulder: Vector3 = _rest[_i[leg + "1"]]
	var thick := 0.55 if _low_body() else 1.25
	var add := func(like: int, where: Vector3, n: Vector3, arm: float) -> int:
		for c in Mesh.ARRAY_MAX:
			if arr[c] == null or c == Mesh.ARRAY_INDEX: continue
			var step: int = arr[c].size() / v.size()
			var one: Variant = arr[c].slice(like * step, (like + 1) * step)
			match c:
				Mesh.ARRAY_VERTEX: one[0] = where
				Mesh.ARRAY_NORMAL: one[0] = n
				Mesh.ARRAY_TEX_UV: one[0] = Vector2(where.x, where.y)          # the coat is painted by place on the resting body
				Mesh.ARRAY_TEX_UV2: one[0] = Vector2(where.z, one[0].y)
				Mesh.ARRAY_BONES: if arm > 0.0: one.fill(upper); one[1] = lower
				Mesh.ARRAY_WEIGHTS: if arm > 0.0: one.fill(0.0); one[0] = arm; one[1] = 1.0 - arm
			more[c].append_array(one)
		more.count += 1
		return v.size() + more.count - 1
	for c in Mesh.ARRAY_MAX: if arr[c] != null and c != Mesh.ARRAY_INDEX: more[c] = arr[c].slice(0, 0)
	more.count = 0
	var at := {}
	var any: int = edge.keys()[0].x
	var top: int = add.call(any, shoulder, up, 1.0)
	if _low_body() and not coats()[kind].has("scales"):
		var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var y := x.cross(up)
		# Continue the forearm coat around the elbow. The first seam vertex
		# may be on the pale inside on one leg and the dark outside on the other.
		var sides := PackedVector3Array()
		var samples := PackedInt32Array()
		for k in 14:
			var side := x * cos(TAU * k / 14.0) + y * sin(TAU * k / 14.0)
			var sample := any
			var best := -INF
			for e: Vector2i in edge:
				var match_angle := (v[e.x] - mid).slide(up).normalized().dot(side)
				if match_angle > best:
					best = match_angle
					sample = e.x
			sides.append(side)
			samples.append(sample)
		var rings: Array = []
		for part: float in [-0.30, -0.12, 0.0, 0.15, 0.4, 0.9]:
			var ring := []
			for k in sides.size():
				var side := sides[k]
				var wide := high * (0.5 if part < -0.2 else 1.12) * lerpf(1.0, thick, sqrt(maxf(0.0, part)))
				ring.append(add.call(samples[k], mid + (shoulder - mid) * part + side * wide, side, maxf(0.0001, part)))
			rings.append(ring)
		for j in rings.size() - 1: for k in 14:
			var a: int = rings[j][k]; var b: int = rings[j][(k + 1) % 14]; var c: int = rings[j + 1][k]; var d: int = rings[j + 1][(k + 1) % 14]
			ix.append_array([a, b, c, b, d, c])
		edge.clear()
	for e: Vector2i in edge: for i: int in [e.x, e.y]:
		if at.has(i): continue
		var out := v[i] - mid
		out -= up * out.dot(up)
		var side := out.normalized()
		at[i] = [add.call(i, v[i], side, 0.0)]
		for part: float in [0.3, 0.9]: at[i].append(add.call(i, mid.lerp(shoulder, part) + side * high * lerpf(1.0, thick, sqrt(part)), side, part))
	for e: Vector2i in edge:
		var a: Array = at[e.x]; var b: Array = at[e.y]
		ix.append_array([b[0], a[0], a[1], b[0], a[1], b[1], b[1], a[1], a[2], b[1], a[2], b[2], b[2], a[2], top])
	for c: Variant in more:
		if c is int: arr[c].append_array(more[c])
	arr[Mesh.ARRAY_INDEX] = ix
	more.clear()

var more := {}          # what _shoulder is about to add

func animate(delta: float) -> void:
	_time += delta
	if dead > 0.0:
		dead = minf(1.0, dead + delta * 1.8)
		rotation.z = lerpf(0.0, 1.45, smoothstep(0.0, 1.0, dead))
		# it falls over where it stood, not a body's height beside it
		(get_child(0) as Node3D).position = Vector3(cos(rotation.z), -sin(rotation.z), 0.0) * _height * 0.62 * smoothstep(0.0, 1.0, dead)
		speed = 0.0
	match plan:
		Plan.SNAKE: _slither(delta)
		Plan.FISH, Plan.WHALE: _swim(delta)
		Plan.RAY: _glide(delta)
		Plan.BIRD: _bird_move(delta)
		_: _walk(delta)

## A foot's path in one stride, 0..1: on the ground it moves back with the earth, then it swings forward.
func _step(t: float, stride: float, lift: float, duty: float) -> Vector2:
	t = fposmod(t, 1.0)
	if t < duty: return Vector2(lerpf(-0.5, 0.5, t / duty) * stride, 0.0)
	var s := (t - duty) / (1.0 - duty)
	return Vector2(lerpf(0.5, -0.5, smoothstep(0.0, 1.0, s)) * stride, sin(s * PI) * lift)

func _walk(delta: float) -> void:
	var v := speed / size
	var run := smoothstep(2.2, 7.0, v / _height)       # how close to a gallop, in leg lengths per second
	var hop := plan == Plan.HOPPER or shape in BOUNDERS
	var stride := _height * lerpf(1.25, 2.5, run)
	if plan == Plan.HOPPER: stride = _height * 5.0
	var going := smoothstep(0.0, 0.15 * _height * 4.0, v)
	_phase = fposmod(_phase + delta * v / maxf(0.001, stride), 1.0)
	var duty := lerpf(0.66, 0.42, run)
	var bob := sin(_phase * TAU * (1.0 if run > 0.5 or hop else 2.0)) * _height * lerpf(0.018, 0.09, run) * going
	var breath := sin(_time * lerpf(1.6, 9.0, run)) * 0.012
	var low := crouch * _height * 0.36 + feed * _height * (0.18 if _height > 0.2 else 0.05) + peek * _height * 0.30
	var hips: int = _i.hips
	var flex := sin(_phase * TAU) * 0.26 * run * going
	var pitch := flex * 0.35 - reach * 0.25 + (air * -0.12)
	_rot(hips, _rest[hips] + Vector3(0, bob - low, 0), Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, turn * 0.10))
	for n: Array in [["spine", -flex * 0.9 - reach * 0.12, 0.10], ["chest", -flex * 0.9 + feed * -0.18, 0.12]]:
		var b: int = _i[n[0]]
		_rot(b, _from_parent(b), skeleton.get_bone_global_pose(skeleton.get_bone_parent(b)).basis * Basis(Vector3.RIGHT, n[1]) * Basis(Vector3.UP, turn * n[2]))
	if _i.has("spine"): skeleton.set_bone_pose_scale(_i.spine, Vector3(1.0 + breath, 1.0 + breath, 1.0))
	# the head keeps still while the body moves, as in real hunters
	var nod := sin(_phase * TAU * 2.0) * 0.05 * going * (1.0 - run)
	var idle := Vector2(sin(_time * 0.37 + _phase) * 0.22, sin(_time * 0.53) * 0.05) * (1.0 - going) * (1.0 - feed)
	_rot(_i.neck, _from_parent(_i.neck), Basis(Vector3.UP, (look.x + idle.x) * 0.5) * Basis(Vector3.RIGHT, (look.y + idle.y) * 0.5 + nod - feed * 1.25 - crouch * 0.35 + reach * 0.15))
	_rot(_i.head, _from_parent(_i.head), Basis(Vector3.UP, look.x + idle.x) * Basis(Vector3.RIGHT, look.y + idle.y - feed * 0.95 + sin(_time * 11.0) * 0.06 * feed))
	skeleton.set_bone_pose_rotation(_i.jaw, Quaternion(Vector3.RIGHT, -0.35 * maxf(reach, feed * (0.5 + 0.5 * sin(_time * 11.0)))))
	_listen(delta, maxf(0.55 * run, fear))
	var row := afloat if shape in OARS else 0.0
	for i in _tail.size():
		var k := float(i) / _tail.size()
		var sway := sin(_time * (1.1 + 3.0 * going) - i * 0.6) * (0.06 + 0.10 * k) - turn * 0.10
		if row > 0.0: sway = lerpf(sway, sin(_time * (1.6 + 2.6 * minf(2.5, v / _shapes[shape].length)) - i * 0.75) * (0.08 + 0.30 * k) * (0.35 + 0.65 * going) - turn * 0.16, row)
		skeleton.set_bone_pose_rotation(_tail[i], Quaternion(Vector3.UP, sway) * Quaternion(Vector3.RIGHT, 0.10 * run + 0.10 * crouch * (0.5 - k)))
	# legs
	for l: Dictionary in _legs:
		var order := 0.0
		if hop: order = 0.0 if not l.front else 0.45
		elif run > 0.55: order = (0.0 if not l.front else 0.5) + (0.10 if l.right else 0.0)                      # gallop
		elif run > 0.12: order = 0.0 if l.right == l.front else 0.5                                                # trot
		else: order = (0.0 if not l.front else 0.25) + (0.5 if l.right else 0.0)                                   # walk
		var s := _step(_phase + order, stride * (0.9 if hop else 1.0) * 0.8, _height * lerpf(0.16, 0.34, run), duty)
		var foot: Vector3 = _rest[l.j[3]]
		foot += Vector3(0, s.y, s.x) * going
		if air > 0.0:
			var out := Vector3(0, _height * 0.30, -_height * 0.55) if l.front else Vector3(0, _height * 0.22, _height * 0.65)
			foot = foot.lerp(_rest[l.j[3]] + out, air)
		l["at"] = foot
		foot.y += float(l.get("low", 0.0)) * (1.0 - air)
		if peek > 0.0 and l.front:
			# Splayed elbows are already outside the ribs. The toes point
			# inwards when bracing, instead of pushing past the joint limit.
			var side := -0.18 if shape in ["caiman", "tegu"] else 0.12
			foot += Vector3(signf(foot.x) * side, 0, -0.85) * _height * peek
		if reach > 0.0 and l.front: foot = foot.lerp(Vector3(_rest[l.j[3]].x * (0.75 + own * 0.5), _height * (0.72 + own * 0.30), _rest[l.j[0]].z - _height * 0.92), reach)
		var bend: float = s.y / maxf(0.001, _height) * going + air * 0.8 + (reach if l.front else 0.0)
		if l.front: bend = lerpf(bend, -0.35, reach * own)          # your own paws spread out towards the prey
		if row > 0.0:
			var root: Vector3 = _rest[l.j[0]]
			var kick := sin(_time * 2.2 + (1.6 if l.right else 0.0)) * _height * 0.10
			foot = foot.lerp(Vector3(lerpf(root.x, foot.x, 0.25), root.y - _height * 0.22 + kick, root.z + _height * (1.3 if l.front else 1.5)), row)
			bend = lerpf(bend, 1.1, row)
		_leg(l, foot, bend)

## Feels the ground under every foot, or under every part of a snake, so that nothing hangs in the air or
## goes through a bump. Works on the place the body had in the last picture.
func feel(world: World, delta: float) -> void:
	feel_at(world, delta, transform)

# The expedition carries its skeleton beneath a pivot node. Foot probes need
# the position of that pivot in the forest, not the skeleton's local origin.
func feel_at(world: World, delta: float, frame: Transform3D) -> void:
	var quick := minf(1.0, delta * 14.0)
	if plan == Plan.SNAKE:
		if _lie.is_empty(): _lie.resize(_snake.size()); _lie.fill(0.0)
		for i in range(0, _snake.size(), 2):
			var here: Vector3 = _rest[_snake[i]]
			var p := frame.origin + frame.basis * (Vector3(0, 0, here.z) * size)
			var off := clampf((world.ground(p) - p.y) / (size * maxf(0.3, frame.basis.y.y)), -0.12, 0.12) if world.soil(p) > -0.05 else 0.0
			_lie[i] = lerpf(_lie[i], off, quick)
		for i in range(1, _snake.size(), 2): _lie[i] = (_lie[i - 1] + _lie[i + 1]) * 0.5 if i + 1 < _snake.size() else _lie[i - 1]
		return
	for l: Dictionary in _legs:
		var foot: Vector3 = l.get("at", _rest[l.j[3]])
		var p := frame.origin + frame.basis * (Vector3(foot.x, 0, foot.z) * size)
		var off := clampf((world.ground(p) - p.y) / (size * maxf(0.3, frame.basis.y.y)), -_height * 0.35, _height * 0.45)
		l["low"] = lerpf(l.get("low", 0.0), off, quick)
var _lie: Array = []             ## for each part of a snake: how much higher or lower the ground is there

func forget_ground(delta: float) -> void:
	for l: Dictionary in _legs: l["low"] = lerpf(l.get("low", 0.0), 0.0, minf(1.0, delta * 8.0))

## Each ear turns by itself. It points at what the animal has heard, even behind it, and at rest
## the two look around in turn. A frightened or striking animal presses both back.
func _listen(delta: float, back: float) -> void:
	_press = move_toward(_press, maxf(back, reach), delta * 5.0)
	for k in 2:
		var e: String = ["ear_l", "ear_r"][k]
		if not _i.has(e): continue
		var side := 1.0 if k == 0 else -1.0
		var want := side * (0.10 + 0.45 * maxf(0.0, sin(floorf(_time * 0.55 + k * 0.5) * 2.4 + k * 1.7)))      # it picks a new direction every two seconds
		if hark < INF:
			var to := wrapf(hark, -PI, PI) * side          # towards its own side an ear turns far, across the head only a little
			want = side * (clampf(to, -0.45, 1.5) if absf(to) < 2.6 else 1.5)
		_ears[k] = lerpf(_ears[k], want * (1.0 - _press), minf(1.0, delta * 9.0))
		var flick := pow(maxf(0.0, sin(_time * 0.9 + k * 2.0)), 40.0) * 0.5
		skeleton.set_bone_pose_rotation(_i[e], Quaternion(Vector3.UP, _ears[k]) * Quaternion(Vector3.RIGHT, _press * 0.95 + flick))

## Bends one leg so its foot lands exactly on target.
func _leg(l: Dictionary, foot: Vector3, lifted: float) -> void:
	var ra: Vector3 = _rest[l.j[0]]; var rb: Vector3 = _rest[l.j[1]]; var rc: Vector3 = _rest[l.j[2]]; var rd: Vector3 = _rest[l.j[3]]
	var par := skeleton.get_bone_global_pose(l.par)
	var a: Vector3 = par * (ra - _rest[l.par])
	var toe := Basis(Vector3.RIGHT, -lifted * (1.1 if l.front else 0.9))
	var c := foot + toe * (rc - rd)
	var l1 := ra.distance_to(rb); var l2 := rb.distance_to(rc)
	var ac := c - a
	var d := clampf(ac.length(), absf(l1 - l2) * 1.02 + 0.0001, (l1 + l2) * 0.998)
	if ac.length() > d:
		c = a + ac.normalized() * d
		foot = c - toe * (rc - rd)
	var dir := (c - a).normalized()
	# knees and elbows bend the way they do at rest
	var rdir := (rc - ra).normalized()
	var pole := (rb - ra) - rdir * (rb - ra).dot(rdir)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var b := a + dir * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x))
	_rot(l.j[0], a, _turn(rb - ra, b - a))
	_rot(l.j[1], b, _turn(rc - rb, c - b))
	_rot(l.j[2], c, _turn(rd - rc, foot - c))
	_rot(l.j[3], foot, Basis(Vector3.RIGHT, -lifted * 0.7))

func _turn(from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from.normalized(), to.normalized()))

func _bird_move(delta: float) -> void:
	_fold = move_toward(_fold, 0.0 if flying else 1.0, delta * 3.5)
	var tiny := clampf(0.35 / maxf(0.03, length), 0.6, 9.0)     # small birds beat faster
	var bat := shape.begins_with("bat")
	var hover := shape in ["hummingbird", "hermit", "topaz"]
	var soar := clampf(glide, 0.0, 1.0) if flying else 0.0
	var beat := 6.0 * tiny + 3.0 if bat else clampf(12.0 + 8.0 * tiny, 13.0, 44.0)
	if hover: beat = 55.0
	_phase += delta * beat * (1.0 - soar * 0.88)
	var open := 1.0 - _fold
	var hips: int = _i.hips
	var up := lerpf(_sit if not bat else 0.1, 0.08, open) - feed * 0.7
	if flying and speed < 1.5 and (hover or bat): up = 0.75
	if flying: up += 0.22 * landing
	var flap := sin(_phase)
	var stroke := flap * (1.0 - 0.91 * soar)
	_rot(hips, _rest[hips] + Vector3(0, -stroke * 0.10 * open * _height, 0), Basis(Vector3.RIGHT, up) * Basis(Vector3.BACK, -turn * 0.5 * open))
	_rot(_i.chest, _from_parent(_i.chest), skeleton.get_bone_global_pose(hips).basis)
	var glance := Vector2(roundf(sin(_time * 0.9 + _phase * 0.0) * 2.0) * 0.35, roundf(sin(_time * 0.7) * 1.5) * 0.12) * _fold * (1.0 - feed)   # quick, jerky looks
	_rot(_i.neck, _from_parent(_i.neck), Basis(Vector3.UP, (glance.x + look.x) * 0.5) * Basis(Vector3.RIGHT, up * 0.35 - feed * 1.2))
	_rot(_i.head, _from_parent(_i.head), Basis(Vector3.UP, glance.x + look.x) * Basis(Vector3.RIGHT, glance.y + look.y - feed * 0.8))
	if _i.has("tail0"):
		if shape == "macaw":
			# Keep the feather roots inside the rump even in a side-on glide.
			skeleton.set_bone_pose_position(_i.tail0, (_rest[_i.tail0] - _rest[hips]) * 0.68)
		skeleton.set_bone_pose_rotation(_i.tail0, Quaternion(Vector3.RIGHT, -0.25 * _fold * (1.0 if up > 0.3 else 0.0) + 0.1 * stroke * open - 0.28 * landing * open))
	for s: float in [1.0, -1.0]:
		var n := "wr" if s > 0.0 else "wl"
		var body := skeleton.get_bone_global_pose(_i.chest).basis
		var up1 := flap * lerpf(0.85, 0.05, soar) + 0.12
		var up2 := sin(_phase - 0.7) * lerpf(0.35, 0.03, soar)
		var up3 := sin(_phase - 1.3) * lerpf(0.45, 0.05, soar) + soar * 0.12
		var spread := Basis(Vector3.BACK, s * up1)
		var closed := Basis(Vector3.BACK, -s * 0.42) * Basis(Vector3.UP, -s * 1.50) * Basis(Vector3.BACK, -s * 0.07)      # flat against the side
		var w1 := Basis(spread.get_rotation_quaternion().slerp(closed.get_rotation_quaternion(), smoothstep(0.0, 1.0, _fold)))
		if bat:
			_bat_wing(n, s, body, [spread, spread * Basis(Vector3.BACK, s * up2 * open), spread * Basis(Vector3.BACK, s * (up2 + up3) * open)])
			continue
		_rot(_i[n + "1"], _from_parent(_i[n + "1"]), body * w1 * Basis.from_scale(Vector3(lerpf(1.0, _folded, _fold), 1, lerpf(1.0, 0.62, _fold))))  # feathers slide over each other
		skeleton.set_bone_pose_rotation(_i[n + "2"], Quaternion(Vector3.BACK, s * up2 * open) * Quaternion(Vector3.UP, s * _fold * 0.08))
		skeleton.set_bone_pose_rotation(_i[n + "3"], Quaternion(Vector3.BACK, s * up3 * open) * Quaternion(Vector3.UP, s * _fold * 0.10))
	var v := speed / size
	var walk := Vector2.ZERO
	var step := fposmod(_time * v / maxf(0.001, _height * 1.4), 1.0)
	for l: Dictionary in _legs:
		var foot: Vector3 = _rest[l.j[3]]
		walk = _step(step + (0.5 if l.right else 0.0), _height * 0.9, _height * 0.25, 0.6) * smoothstep(0.0, _height, v) * _fold
		foot += Vector3(0, walk.y, walk.x)
		if open > 0.0:
			var extend := maxf(reach, landing)
			foot = foot.lerp(skeleton.get_bone_global_pose(hips) * Vector3(foot.x * 0.6, -_height * (0.35 + 0.5 * extend), _height * (0.75 - 1.2 * extend)), open)
		_leg(l, foot, open * 0.8)

## A bat folds its wing like an arm: the elbow back, the wrist forward on the ground, the fingers back along the
## forearm, and the skin between them drawn together.
func _bat_wing(n: String, s: float, body: Basis, spread: Array) -> void:
	var arm: float = _rest[_i[n + "1"]].distance_to(_rest[_i[n + "2"]]); var fore: float = _rest[_i[n + "2"]].distance_to(_rest[_i[n + "3"]])
	var fall := asin(clampf((_rest[_i[n + "1"]].y + arm * 0.15 - _rest[_i.hr4].y) / fore, 0.0, 0.9))
	var closed := [Basis(Vector3.UP, -s * 1.30) * Basis(Vector3.BACK, s * 0.15), Basis(Vector3.UP, s * 1.40) * Basis(Vector3.BACK, -s * fall), Basis(Vector3.UP, -s * 1.62) * Basis(Vector3.BACK, s * 0.24)]
	var part := smoothstep(0.0, 1.0, _fold)
	for i in 3:
		var bone: int = _i[n + str(i + 1)]
		var shut: Basis = closed[i] * Basis(Vector3.RIGHT, 1.25)          # the skin hangs down from the bones
		var turned := Basis((spread[i] as Basis).get_rotation_quaternion().slerp(shut.get_rotation_quaternion(), part))
		_rot(bone, _from_parent(bone), body * turned * Basis.from_scale(Vector3(1, 1, lerpf(1.0, 0.16, part))))

func _slither(delta: float) -> void:
	var v := speed / size
	var L: float = _rest[_snake[-1]].z - _rest[_snake[0]].z
	var wave := 2.3 / L * TAU
	_phase += delta * v * wave
	var amp := L * 0.055
	var coil := smoothstep(0.02 * L, 0.0, v)          # at rest it draws itself together
	var pos: Vector3 = _rest[_snake[0]]
	var head_yaw := 0.0
	var heading := 0.0
	for i in _snake.size():
		var s := float(i) / _snake.size()
		var a := cos(s * L * wave - _phase) * amp * wave * smoothstep(0.0, 0.25, s + 0.10)
		var bend := a + coil * s * s * 5.2 * (0.8 if kind.length() % 2 == 0 else -0.8)
		heading = bend
		if i == 0: head_yaw = -bend * 0.6
		var high := Vector3.ZERO
		var tip := 0.0
		if not _lie.is_empty():
			high.y = _lie[i]
			var j := mini(i + 1, _snake.size() - 1); var k := maxi(i - 1, 0)
			tip = atan2(float(_lie[k]) - float(_lie[j]), maxf(0.001, _rest[_snake[j]].z - _rest[_snake[k]].z))
		_rot(_snake[i], pos + high, Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, tip))
		if i + 1 < _snake.size(): pos += Basis(Vector3.UP, heading) * (_rest[_snake[i + 1]] - _rest[_snake[i]])
	var lift := crouch * 0.5 + reach * 0.3
	_rot(_i.head, _from_parent(_i.head) + Vector3(0, lift * L * 0.05, -reach * L * 0.16), Basis(Vector3.UP, head_yaw + look.x) * Basis(Vector3.RIGHT, lift * 0.5 + sin(_time * 0.8) * 0.04))

func _swim(delta: float) -> void:
	var v := speed / size
	_phase += delta * (2.0 + 5.5 * v / maxf(0.02, _shapes[shape].length))
	var amp := 0.07 + 0.14 * clampf(v / _shapes[shape].length, 0.0, 1.2)
	var axis := Vector3.RIGHT if plan == Plan.WHALE else Vector3.UP
	var eel := shape in ["eel", "swampeel", "knife"]
	_rot(_i.hips, _rest[_i.hips], Basis(axis, sin(_phase) * amp * 0.25) * Basis(Vector3.BACK, -turn * 0.25))
	for i in 3: skeleton.set_bone_pose_rotation(_i["tail%d" % i], Quaternion(axis, sin(_phase - (i + 1) * (1.4 if eel else 0.75)) * amp * (0.9 + i * 0.75) - turn * 0.14 * float(axis == Vector3.UP)))
	skeleton.set_bone_pose_rotation(_i.head, Quaternion(axis, -sin(_phase) * amp * 0.3) * Quaternion(Vector3.UP, look.x * 0.3))
	skeleton.set_bone_pose_rotation(_i.jaw, Quaternion(Vector3.RIGHT, -0.4 * maxf(reach, feed * absf(sin(_time * 9.0)))))
	# side fins: at rest they scull in turn, at speed they lie against the body, and to stop or turn they open like brakes
	var swift := smoothstep(0.35, 1.6, v / _shapes[shape].length)
	if delta > 0.0: _brake = lerpf(_brake, clampf((_was - v) / delta / _shapes[shape].length * 0.6, 0.0, 1.0), minf(1.0, delta * 6.0))
	_was = v
	for s: float in [1.0, -1.0]:
		var open := maxf(_brake, clampf(-turn * s, 0.0, 1.0))        # turning left, the left fin holds the water
		var scull := sin(_time * 3.1 + s * 1.2) * lerpf(0.34, 0.05, swift)
		var tuck := swift * 0.95 * (1.0 - open) * (0.5 if plan == Plan.WHALE else 1.0) + cos(_time * 3.1 + s * 1.2) * 0.16 * (1.0 - swift)
		skeleton.set_bone_pose_rotation(_i["wr1" if s > 0.0 else "wl1"], Quaternion(Vector3.UP, -s * tuck) * Quaternion(Vector3.BACK, s * (scull - 0.15 + open * 0.35)) * Quaternion(Vector3.RIGHT, open * 0.7))

func _glide(delta: float) -> void:
	_phase += delta * (2.0 + 6.0 * speed / size)
	var amp := 0.12 + 0.35 * clampf(speed / size * 1.5, 0.0, 1.0)
	_rot(_i.hips, _rest[_i.hips], Basis(Vector3.RIGHT, sin(_phase) * 0.04))
	for s: float in [1.0, -1.0]:
		var n := "wr" if s > 0.0 else "wl"
		skeleton.set_bone_pose_rotation(_i[n + "1"], Quaternion(Vector3.BACK, s * sin(_phase) * amp * 0.6))
		skeleton.set_bone_pose_rotation(_i[n + "2"], Quaternion(Vector3.BACK, s * sin(_phase - 0.9) * amp))
	for i in _tail.size(): skeleton.set_bone_pose_rotation(_tail[i], Quaternion(Vector3.UP, sin(_phase * 0.6 - i * 0.7) * 0.08))

## Fur is costly, so only close animals carry it.
func set_detail(distance: float) -> void:
	mesh.material_override = _materials[kind] if distance < 9.0 or _shell_mat == null else _far_material()

func _far_material() -> ShaderMaterial:
	var key := kind + "/far"
	if not _materials.has(key):
		var m: ShaderMaterial = _materials[kind].duplicate()
		m.next_pass = null
		m.set_shader_parameter("fur", 0.0)
		_materials[key] = m
	return _materials[key]
