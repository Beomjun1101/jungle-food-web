extends RefCounted
## Your eyes must never see the underside of the ground. This reads the triangles that are really
## drawn, so it does not trust the game's own idea of how high the land is.
var _faces: Dictionary = {}

func drawn(w: World, p: Vector3) -> float:
	var k := Vector2i(floori(w.gx(p.x) / World.CHUNK), floori(w.gz(p.z) / World.CHUNK))
	if not w._chunks.has(k): return NAN
	var c: Dictionary = w._chunks[k]
	if not _faces.has(c.ground.mesh):
		var a: Array = (c.ground as MeshInstance3D).mesh.surface_get_arrays(0)
		_faces[c.ground.mesh] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], roundi(sqrt(float(World.GRID * World.GRID if c.near else 64)))]
	var f: Array = _faces[c.ground.mesh]
	var n: int = f[2]
	var q: Vector3 = p - c.node.position
	var i := clampi(int(q.x / World.CHUNK * n), 0, n - 1)
	var j := clampi(int(q.z / World.CHUNK * n), 0, n - 1)
	for t in 2:
		var at := (j * n + i) * 6 + t * 3
		var tri: Array = [f[0][f[1][at]], f[0][f[1][at + 1]], f[0][f[1][at + 2]]]
		var b := Geometry3D.get_triangle_barycentric_coords(Vector3(q.x, 0, q.z), Vector3(tri[0].x, 0, tri[0].z), Vector3(tri[1].x, 0, tri[1].z), Vector3(tri[2].x, 0, tri[2].z))
		if b.x >= -0.001 and b.y >= -0.001 and b.z >= -0.001: return b.x * tri[0].y + b.y * tri[1].y + b.z * tri[2].y + c.node.position.y
	return NAN

func run(t, part := 0, parts := 1) -> void:
	var g := Game.new()
	g.headless_setup(7)
	g.forest.sky.settle("clear")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var gap := 0.0
	for i in 400:
		var q := g.player.pos + Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
		var d := drawn(g.world, q)
		if not is_nan(d): gap = maxf(gap, absf(d - g.world.soil(q)))
	t.check(gap < 0.002, "animals walk on the ground that is drawn (%.3f m apart)" % gap)
	_falls(t, g)
	var roles := Roles.ALL.keys()
	for i in range(part, roles.size(), parts):
		for young: bool in [true, false]: _live(t, g, roles[i], young, rng)
	if part == 0:
		_glide(t, g)
		_footfalls(t, g)
		_settle(t, g)
	g.free()

func _settle(t, g: Game) -> void:
	g.progress = g.practise("tegu")
	g.live_again()
	var p := g.player
	p._new_here = 0
	p._view_y = p._y + 0.28
	p._view_rate = 0.0
	p.vel = Vector3.ZERO
	var previous := p._view_y
	var steady := true
	for i in 60:
		var h := p._steady(0.02)
		if h > previous or h < p._y: steady = false
		previous = h
	t.check(steady and absf(previous - p._y) < 0.001, "a stopped tegu settles without dipping below the target")

## Measure the camera itself at matching walk phase, in eye heights and radians.
func _footfalls(t, g: Game) -> void:
	var last_length := 0.0
	var last_bob := 0.0032
	var last_roll := 0.00051
	for role: String in ["rat", "ocelot", "jaguar"]:
		g.progress = g.practise(role)
		g.progress.growth = 1.0
		g.live_again()
		var p := g.player
		p.vel = p.fwd() * p.r.walk
		p._bob = PI * 0.5
		p.calm = true
		p._draw_body(0, 0)
		var neutral := p.camera.position
		t.check(is_zero_approx(p.camera.rotation.z), role + " has no gait roll on minimum shake")
		p.calm = false
		p._draw_body(0, 0)
		var bob := absf(p.camera.position.y - neutral.y) / p.eye_in_body().y
		var roll := absf(p.camera.rotation.z)
		t.check(p.body.length > last_length and bob > 0 and bob < last_bob and roll > 0 and roll < last_roll,
			"%s: longer bodies have less walking motion (%.5f eye heights, %.6f rad)" % [role, bob, roll])
		last_length = p.body.length
		last_bob = bob
		last_roll = roll

func _glide(t, g: Game) -> void:
	for role: String in ["boa", "anaconda"]:
		g.progress = g.practise(role)
		g.live_again()
		var p := g.player
		var base := p.camera.position.y
		p.camera.position.y += 0.15
		var from := p.camera.position.y
		p._draw_body(0.1, 0.0)
		t.check(p.camera.position.y > from - 0.07 and p.camera.position.y < from, role + ": the neck absorbs a drop on a slow frame")
		for i in 30: p._draw_body(0.05, 0.0)
		t.check(absf(p.camera.position.y - base) < 0.01, role + ": the eyes settle at their real height")

## Stepping off a log is a fall, not a jump in the picture.
func _falls(t, g: Game) -> void:
	g.progress = g.practise("tapeti")
	g.live_again()
	g.wildlife.limit = 0
	g.wildlife.leave_all()
	var p := g.player
	p.input = {}
	for i in 30: g.step(0.016)
	p._y += 0.6
	p.pos.y = p._y
	p._view_y = p._y            # it stood up there already: being lifted is no part of the fall
	var last := p.camera.position.y
	var most := 0.0
	var took := 0
	for i in 60:
		g.step(0.016)
		if i > 0: most = maxf(most, absf(p.camera.position.y - last))
		last = p.camera.position.y
		if p.pos.y > g.world.ground(p.pos) + 0.02: took += 1
	t.check(most > 0.01 and most < 0.09, "a drop of 60 cm is a fall (%.3f m in one picture at most)" % most)
	t.check(took > 8 and took < 40, "and it takes a moment (%.2f s)" % (took * 0.016))

func _live(t, g: Game, role: String, young: bool, rng: RandomNumberGenerator) -> void:
	g.progress = g.practise(role)
	g.progress.growth = 0.0 if young else 1.0
	g.live_again()
	g.wildlife.limit = 0
	g.wildlife.leave_all()
	var p := g.player
	var low := INF         # least room under the eyes, as a part of their normal height
	var what := ""
	var under := 0
	var jump := 0.0
	var wet := 0
	var chunks := {}
	var last := Vector3.INF
	var eye: float = p.body.length * 0.2 if p.is_fish() else p.eye_in_body().y
	for i in 900:
		if not g.alive: break
		p.animal().health = 1.0
		p.animal().energy = 0.6
		p.water = 0.6
		p.stamina.value = 1.0
		if i % 90 == 0: p.yaw = rng.randf() * TAU
		if i % 45 == 0 and p.is_fish(): p.pitch = rng.randf_range(-1.1, 1.1)
		var phase := i / 60 % 6
		p.input = {"forward": -1.0 if phase == 5 else 1.0, "side": 0.4 * (i % 3 - 1), "sprint": phase in [1, 3], "crouch": phase == 2}
		if phase == 3 and i % 20 == 0: p.cool = 0.0; p.jump()
		if phase == 4 and i % 30 == 0: p._feed = 1.0
		# a slow computer and a fast one
		g.step([0.016, 0.033, 0.1][i / 30 % 3])
		var cam := p.camera.position
		var h := drawn(g.world, cam)
		if is_nan(h): continue
		chunks[Vector2i(floori(g.world.gx(cam.x) / 24.0), floori(g.world.gz(cam.z) / 24.0))] = true
		if p.swimming: wet += 1
		var room := (cam.y - h) / eye
		if room < low:
			low = room
			what = "phase %d, %s" % [phase, "in water" if p.swimming else "on land"]
		if p.is_fish(): under += 1 if cam.y > -0.02 else 0
		elif h < 0.0 and cam.y < 0.2 * eye: under += 1
		if last != Vector3.INF and not p.is_fish():
			var gone := Vector2(cam.x - last.x, cam.z - last.z).length()
			jump = maxf(jump, absf(cam.y - last.y) - gone * 1.6 - eye * 0.6 - p.r.jump[3])
		last = cam
	var who := "%s %s" % ["young" if young else "grown", role]
	t.check(low > (0.25 if not p.is_fish() else 0.03 / eye), "%s: the eyes stay above the ground (%.2f of eye height left, %s)" % [who, low, what])
	t.check(under == 0, "%s: the eyes stay on their side of the water (%d moments wrong, %d in water)" % [who, under, wet])
	t.check(jump < 0.02, "%s: the eyes never jump (%.2f m)" % [who, jump])
