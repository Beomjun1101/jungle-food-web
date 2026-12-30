extends Node3D
## The entrance, food store and nursery share the same continuous earthen
## passage. Coordinates are local to the mound, with depth along -Z.
## Its own render layer keeps grass, rain and sunlight out of the tunnels.
const LAYER := 1 << 17
const FRONT := 0.19
const STORE := 1.02
const BROOD := 2.00
const END := 2.32
const SIDES := 32
const RINGS := 82
enum Room { SHAFT, PASSAGE, FOOD, NURSERY }

var pos := Vector3.ZERO
var kind := ""
var leafcutter := false
var stores := 1
var visits := 0
var ration := false
var _camera: Camera3D
var _mask := 0
var _outside: Environment
var _sky: DirectionalLight3D
var _sun_mask := 0
var _distance := 0.0
var _worker: MeshInstance3D
var _layer := 0
var _party: Array[MeshInstance3D] = []
var _nurses: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _earth := ShaderMaterial.new()
var _cargo: MeshInstance3D
var _stash: MeshInstance3D
var _larvae: MeshInstance3D
var _time := 0.0
var _feed_time := 0.0
var _last_visit := 0
var _rng := RandomNumberGenerator.new()

# The body and camera use the very same cross sections as the visible clay.
static func _centre(d: float) -> float:
	return 0.031 * sin(d * 4.0) + 0.011 * sin(d * 10.0)

static func _width(d: float) -> float:
	return 0.109 + 0.009 * sin(d * 14.0) + 0.109 * exp(-pow((d - STORE) / 0.23,2)) + 0.115 * exp(-pow((d - BROOD) / 0.22,2))

static func _bed(d: float) -> float:
	return -0.055 * d - 0.11 * smoothstep(0.0, 0.60, d) + 0.006 * sin(16.0 * d)

static func _floor(x: float, d: float) -> float:
	var side := clampf((x - _centre(d)) / _width(d), -1.0, 1.0)
	return _bed(d) + 0.024 * (1.0 - sqrt(1.0 - side * side))

static func _roof(x: float, d: float) -> float:
	var side := clampf((x - _centre(d)) / _width(d), -1.0, 1.0)
	return _bed(d) + 0.024 + (0.065 + _width(d) * 0.69) * sqrt(1.0 - side * side)

static func ground(x: float, d: float) -> Vector3:
	var at := clampf(x - _centre(d), -0.62 * _width(d), 0.62 * _width(d)) + _centre(d)
	return Vector3(at, _floor(at, d), -d)

func room() -> Room:
	var d := -pos.z
	if d < 0.32: return Room.SHAFT
	if absf(d - STORE) < 0.195: return Room.FOOD
	if d > BROOD - 0.20: return Room.NURSERY
	return Room.PASSAGE

## Slide along the curving wall. Travel for quests is the actual displacement,
## so pushing into a wall cannot advance the task.
func move(delta: Vector3) -> float:
	var before := pos
	var depth := clampf(delta.z * -1.0 - pos.z, 0.075, END - 0.10)
	pos = ground(pos.x + delta.x, depth)
	return Vector2(pos.x - before.x, pos.z - before.z).length()

func build(id: String) -> void:
	kind = id
	leafcutter = kind.begins_with("atta_")
	_rng.seed = hash([kind,"brood"])
	_tunnel()
	_details()
	_workers()
	_lamp(Vector3(_centre(0.09), _bed(0.09)+0.095, -0.09), 0.48, Color("fff3c6"), 1.34)
	_lamp(Vector3(_centre(STORE), _bed(STORE)+0.16, -STORE), 0.46, Color("eae2ba"), 0.72)
	_lamp(Vector3(_centre(BROOD), _bed(BROOD)+0.16, -BROOD), 0.47, Color("ffddd2"), 0.73)
	_light = _lamp(Vector3.ZERO, 0.36, Color("ffebc4"), 0.62)

func enter(camera: Camera3D, worker: MeshInstance3D, sun: DirectionalLight3D) -> void:
	_camera = camera
	_sky = sun
	if _sky != null:
		_sun_mask = _sky.light_cull_mask
		_sky.light_cull_mask &= ~LAYER
	_mask = camera.cull_mask
	_distance = camera.far
	_outside = camera.environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1c0f09")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffdebf")
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("462414")
	env.fog_density = 0.46
	camera.environment = env
	camera.cull_mask = LAYER
	camera.far = 4.0
	_worker = worker
	_layer = _worker.layers
	_worker.layers = LAYER
	pos = ground(0.0, FRONT)
	visible = true
	_stash.visible = stores > 0

func leave() -> void:
	if _camera == null: return
	_camera.cull_mask = _mask
	_camera.environment = _outside
	_camera.far = _distance
	_worker.layers = _layer
	if _sky != null: _sky.light_cull_mask = _sun_mask
	visible = false
	_camera = null
	_outside = null
	_worker = null
	_sky = null

## Remain inside the passage at all angles, including an approach to a wall.
func view(aim: Vector3, zoom: float) -> void:
	var target := pos + Vector3.UP * 0.016
	var back := -aim
	back.y = clampf(back.y,0.25,0.81)
	back = back.normalized()
	var length := minf(0.126 * zoom, 0.24)
	var eye := target
	for i in range(1,13):
		var candidate := target + back * (length * i / 12.0)
		if not safe_eye(candidate): break
		eye = candidate
	if eye.distance_to(target) < 0.066:
		# Against a wall a horizontal camera would end up inside the ant.
		# Swing above it and preserve yaw, including when facing the exit.
		var overhead := target + Vector3.UP * 0.071 + Vector3(back.x,0,back.z) * 0.008
		eye = eye.lerp(overhead, smoothstep(0.0, 0.044, 0.066 - eye.distance_to(target)))
	_camera.look_at_from_position(position + eye, position + target)
	_light.position = eye.lerp(target, 0.45) + Vector3.UP * 0.026
	for ant: MeshInstance3D in _party:
		# A passing worker should never fill the lens as the view turns.
		ant.visible = eye.distance_squared_to(ant.position) > 0.0011

static func safe_eye(point: Vector3) -> bool:
	var d := -point.z
	if d < 0.022 or d > END - 0.023: return false
	if absf(point.x - _centre(d)) > _width(d) - 0.014: return false
	return point.y > _floor(point.x, d) + 0.009 and point.y < _roof(point.x, d) - 0.014

func tick(dt: float, facing: float, carrying: bool) -> void:
	_time += dt
	_earth.set_shader_parameter("worker", pos)
	_earth.set_shader_parameter("axis", Vector2(-sin(facing),-cos(facing)))
	_stash.visible = stores > 0
	_cargo.visible = ration or (carrying and not leafcutter)
	_cargo.position = pos + Basis(Vector3.UP, facing) * Vector3(0,0.012,-0.022)
	if visits > _last_visit:
		_last_visit = visits
		_feed_time = 3.8
	_feed_time = maxf(0.0, _feed_time - dt)
	var feeding := smoothstep(0.0,2.0,_feed_time)
	_larvae.scale.y = 1.0 + 0.04 * sin(_time * 2.8) + feeding * 0.12 * sin(_time * 9.0)
	for i in _nurses.size():
		# Nurses turn toward the brood and lower their mandibles after a meal.
		var helper := _nurses[i]
		var depth := BROOD + 0.078 * (i - 1) + 0.013 * sin(_time * 1.48 + i)
		var x := _centre(depth) + 0.076 + feeding*0.012 + 0.006*cos(_time*1.1+i)
		var centre := ground(x,depth)
		if i == 3: centre = ground(_centre(STORE) - 0.09 + 0.008*sin(_time*1.65),STORE + 0.08*cos(_time*1.2))
		helper.position = centre
		helper.rotation = Vector3(-0.08*feeding*(1.0+sin(_time*7.0+i)), (PI*0.5 if i == 3 else -PI*0.5) + 0.78*sin(_time*1.31+i),0)
	for i in _party.size():
		var ant := _party[i]
		var tending := i >= 10
		var a := TAU * (float(i) / (6.0 if tending else 10.0) + _time * (0.021 if tending else 0.018)) + 0.064 * sin(_time * 0.8 + i * 1.5)
		var d := (1.54 if tending else 0.568) - cos(a) * (0.49 if tending else 0.494)
		var x := _centre(d) + sin(a) * (0.052 if tending else 0.049) + 0.003 * sin(_time * 4.0 + i * 9.0)
		# Return trips peel off into the store, then back onto the opposite
		# side of the trail. Give the player's larger silhouette some room.
		x -= 0.076 * exp(-pow((d - STORE) / 0.11, 2.0))
		x += 0.051 * exp(-pow((d - BROOD) / 0.12, 2.0))
		var side := signf(sin(a))
		var near := 1.0 - smoothstep(0.045, 0.086, Vector2(x-pos.x, d+pos.z).length())
		if absf(x-pos.x) < 0.039:
			x = lerpf(x, pos.x + 0.04 * side, near)
		var at := ground(x, d)
		var f := Vector3(cos(a) * 0.05,0,-sin(a) * 0.49)
		if ant.position != Vector3.ZERO and ant.position.distance_to(at) > 0.00001: f = at - ant.position
		ant.position = at
		var s := 0.027 + 0.003 * sin(i * 4.3)
		ant.basis = (Basis.looking_at(f.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, 0.04 * sin(_time * 24.0+i))).scaled(Vector3.ONE * s)
		if leafcutter and not tending: ant.mesh = TinyShapes.worker(kind, sin(a) > 0.0)

func _lamp(at: Vector3, radius: float, tint: Color, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.omni_range = radius
	lamp.omni_attenuation = 0.35
	lamp.light_energy = energy * (0.54 if Plain.light() else 0.92)
	lamp.light_color = tint
	lamp.layers = LAYER
	lamp.light_cull_mask = LAYER
	lamp.position = at
	add_child(lamp)
	return lamp

func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.layers = LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _workers() -> void:
	var walking := TinyShapes.articulated(kind)
	for i in 16:
		var ant := _mesh(TinyShapes.worker(kind,false))
		ant.material_override = walking
		_party.append(ant)
	for i in 4:
		var helper := _mesh(TinyShapes.worker(kind,false))
		helper.scale = Vector3.ONE * (0.021 if i < 3 else 0.026)
		_nurses.append(helper)

func _tunnel() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	for i in RINGS + 1:
		var d := END * i / RINGS
		for j in SIDES + 1:
			var a := TAU * j / SIDES
			var w := _width(d)
			var x := _centre(d) + cos(a) * w
			var y := _roof(x,d) if j <= SIDES / 2 else _floor(x,d)
			var raised := smoothstep(-0.95,-0.3,sin(a))
			var grit := raised * (0.004 * sin(6.0*a + 22.0*d) + 0.0024 * cos(10.0*a - 34.0*d))
			var at := Vector3(x + cos(a) * grit,y + sin(a) * grit,-d)
			var light := (0.78 + 0.17 * absf(sin(a)) + 0.07 * sin(7.0*d + a * 4.0)) * _rng.randf_range(0.89,1.05)
			st.set_color(Color("c28c68").lerp(Color("996449"), raised) * light)
			st.set_uv(Vector2(float(j)/SIDES * 2.0, d * 2.9))
			st.add_vertex(at)
			if i == 0: front.append(at)
			if i == RINGS: rear.append(at)
			if i and j:
				var k := i * (SIDES + 1) + j
				for index: int in [k-SIDES-2, k-1, k, k-SIDES-2, k, k-SIDES-1]:
					st.add_index(index)
	st.generate_normals()
	_earth.shader = preload("res://world/burrow_soil.gdshader")
	_earth.set_shader_parameter("earth", preload("res://assets/textures/brown_mud_leaves_01_diff.jpg"))
	st.set_material(_earth)
	_mesh(st.commit())
	_close(front, true)
	_close(rear, false)

func _close(rim: PackedVector3Array, entry: bool) -> void:
	# The shaft climbs and narrows into daylight. Recesses at the far end
	# transition to solid soil, continuous with the last tunnel section.
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end := Vector3(-0.017,0.116,0.10) if entry else Vector3(_centre(END), _bed(END)+0.067, -END-0.079)
	var hole := PackedVector3Array()
	for i in 7:
		var t := i/6.0
		for j in SIDES+1:
			var a := TAU*j/SIDES
			var q := t * (0.52 + 0.039*cos(3*a) + 0.019*sin(7*a)) if entry else t
			var pt := rim[j].lerp(end,q)
			pt.z += sin(PI*t)*((0.014 if entry else -0.025) + 0.006*sin(8.0*a+t*11.0))
			cap.set_color(Color("996449") * (1.0 - t * (0.08 if entry else 0.55)))
			cap.set_uv(Vector2(pt.x,pt.y)*3.0)
			cap.add_vertex(pt)
			if i == 6 and entry: hole.append(pt)
			if i and j:
				var k := i * (SIDES + 1) + j
				for index: int in [k-SIDES-2,k-1,k,k-SIDES-2,k,k-SIDES-1]: cap.add_index(index)
	cap.generate_normals()
	cap.set_material(_earth)
	_mesh(cap.commit())
	if entry:
		var opening := SurfaceTool.new()
		opening.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in SIDES:
			opening.set_color(Color("f3ca75"))
			opening.add_vertex(hole[j])
			opening.add_vertex(hole[j+1])
			opening.set_color(Color("ffffed"))
			opening.add_vertex(end)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.vertex_color_use_as_albedo = true
		glow.vertex_color_is_srgb = true
		opening.set_material(glow)
		_mesh(opening.commit())

func _bits() -> TinyShapes:
	var batch := TinyShapes.new()
	batch.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.st.set_material(TinyShapes._mat("dull"))
	return batch

func _details() -> void:
	var litter := _bits()
	# Attached rootlets taper from the vaulted roof and split into side shoots.
	for i in 29:
		var d := _rng.randf_range(0.0, END)
		var x := _centre(d) + _rng.randf_range(-0.65,0.65) * _width(d)
		var start := Vector3(x,_roof(x,d) + 0.012,-d)
		var bend := start + Vector3(_rng.randf_range(-0.02,0.02),-0.044,_rng.randf_range(-0.02,0.02))
		var end := bend + Vector3(0.016,-_rng.randf_range(0.004,0.037),0.004)
		litter.limb([start,start.lerp(bend,0.4)+Vector3(0.005,0.0,0.006),bend,bend.lerp(end,0.57)+Vector3(0.003,0.0,-0.004),end],0.003,0.00048,Color("a86937").srgb_to_linear(),6)
		litter.limb([bend, end + Vector3(-0.029,0.005,0.014)],0.0017,0.00038,Color("bd814a").srgb_to_linear(),5)
	# Fine roots catch the daylight along one edge of the lip.
	for i in 6:
		var x := -0.05 + i * 0.012
		var start := Vector3(x - 0.009, 0.173, 0.031)
		var bend := Vector3(x, 0.124 + 0.014 * cos(i * 2.0), 0.033)
		var tip := bend + Vector3(0.007 * sin(i),-0.028 - 0.018 * sin(i * 4.3),0.012)
		litter.limb([start, bend, tip], 0.0017, 0.00033, Color("65502e").srgb_to_linear())
	for i in 290:
		var d := _rng.randf_range(0.01, END - 0.01)
		var side := _rng.randf_range(0.71,0.96) * (1.0 if i%2 else -1.0)
		var x := _centre(d) + side * _width(d)
		var amp := _rng.randf_range(0.004,0.022)
		var tint := Color("50301b").lerp(Color("97623f"),_rng.randf())
		litter.ball(Vector3(x, _floor(x,d) - 0.002, -d), Vector3(amp,amp*0.68,amp*1.3), tint.srgb_to_linear(), Basis(),6)
	for i in 5:
		var x := (i-2) * 0.021
		litter.limb([Vector3(x,0.192,0.013), Vector3(x-0.01,0.128,0.016), Vector3(x+0.009,0.093+sin(i*9.0)*0.019,0.020)],0.003,0.0004,Color("724022").srgb_to_linear())
	_mesh(litter.st.commit())
	var pile := _bits()
	# Leafcutters cultivate a sponge-like fungus. Other species store prey.
	for i in 187:
		var u := _rng.randf_range(-1.0,1.0)
		var d := STORE + 0.132 * u
		var x := _centre(d) - 0.144 + _rng.randf_range(-0.026,0.035)
		var y := _floor(x,d) + (1.0-u*u) * _rng.randf_range(0.003,0.044)
		var at := Vector3(x,y,-d)
		var colour := Color("998255").lerp(Color("efd4a2"),_rng.randf()) if leafcutter else Color("6d3b1f").lerp(Color("d08a40"),_rng.randf())
		pile.ball(at,Vector3(0.012,0.013,0.014)*_rng.randf_range(0.52,1.25),colour.srgb_to_linear(),Basis(),7)
		if leafcutter and i%4 == 0:
			pile.sheet([at+Vector3(-0.015,0.019,0),at+Vector3(0.013,0.022,0.009),at+Vector3(0.022,0.018,0),at+Vector3(0.007,0.013,-0.017)], Color("7b9630").srgb_to_linear())
	_stash = _mesh(pile.st.commit())
	var grubs := _bits()
	# Segmented, curled larvae with brown heads, lying amongst smaller eggs.
	for i in 28:
		var d := BROOD + _rng.randf_range(-0.12,0.11)
		var x := _centre(d)+_rng.randf_range(0.092,0.147)
		var base := Vector3(x, _floor(x,d) - _bed(BROOD), -d)
		var turn := Basis(Vector3.UP, _rng.randf()*TAU)
		if i%3 == 0:
			for j in 7:
				var offset := turn * Vector3(0.003*j,0.0037,0.005*sin(0.51*j))
				grubs.ball(base+offset,Vector3.ONE * (0.0043+0.00095*sin(j*0.61)),Color("a87b52" if j==6 else "e8c898").srgb_to_linear(),Basis(),7)
		else: grubs.ball(base + Vector3.UP*0.004, Vector3(0.0036,0.0038,0.0068), Color("efdea9").srgb_to_linear(),turn,7)
	_larvae = _mesh(grubs.st.commit())
	_larvae.position.y = _bed(BROOD)
	var food := _bits()
	food.ball(Vector3.ZERO,Vector3(0.005,0.004,0.004),Color("e4bd7c").srgb_to_linear(),Basis(),9)
	_cargo = _mesh(food.st.commit())
