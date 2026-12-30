extends RefCounted
## Your own jaws: they open before the bite, shut at the moment of contact, chew, lap, roar, and come to rest again.
var g: Game
var p: Player
var _tree: SceneTree

func run(t) -> void:
	_tree = t
	for role: String in Roles.ALL:
		_start(role)
		if role != "frog": _own_face(t, role)
		if p.r.click == "bite": _miss(t, role)
		if p.body.plan == AnimalBody.Plan.SNAKE: _slither(t, role)
		elif not p.is_fish(): _paws(t, role)
		_look_down(t, role)
	_pounce(t)
	_bite(t)
	_steady(t)
	_chew(t)
	_drink(t)
	_roar(t)
	_calm(t)

func _start(role: String) -> void:
	if g != null: g.free()
	g = Game.new()
	_tree.root.add_child(g)
	g.set_process(false)
	g.setup(7, 0, 1)
	g.world.patient = true      # only the ground nearby needs to be ready before the first frame
	g.progress = g.practise(role)
	g.begin()
	p = g.player
	g.wildlife.leave_all()
	g.step(0.02)

## At rest your own nose stays low; nothing of your face ever comes nearer than the camera can draw.
func _own_face(t, role: String) -> void:
	if p.r.click == "bite":
		t.check(p.face.jaw.get_child_count() >= 2 and p.face.muzzle.get_child_count() >= 2, "%s: each jaw carries gums and teeth" % role)
	for part: Array in [[0.0, 0.0, 14.0, 0.0], [0.0, 0.0, 14.0, 9.0], [1.0, 1.0, 1.0, 0.0], [0.0, 1.0, 1.0, 0.0]]:
		var fov: float = p.r.fov + part[3]
		var tall := tan(deg_to_rad(fov) * 0.5)
		p.face.pose(part[0], part[1], fov)
		var top := -90.0
		var near := INF
		for m: MeshInstance3D in [p.face.muzzle, p.face.jaw]:
			for piece: MeshInstance3D in [m] + m.get_children():
				for v: Vector3 in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var q := m.transform * v
					if absf(q.x) < -q.z * tall * 1.78 and absf(q.y) < -q.z * tall: near = minf(near, -q.z)
					if q.z > -p.camera.near: continue
					if absf(q.x) < -q.z: top = maxf(top, rad_to_deg(atan2(q.y, -q.z)))
		t.check(near > p.camera.near and (is_finite(near) or not p.face.visible), "%s: no muzzle, gums or teeth cut through the near plane (%.4f m)" % [role, near])
		t.check(top < -part[2], "%s: your face stays %d degrees below the middle (mouth %.0f, head %.0f: %.1f)" % [role, part[2], part[0], part[1], top])
		if part[1] == 0.0 and p.face.visible:
			var fraction := 0.5 + 0.5 * tan(deg_to_rad(top)) / tall
			var limit := 0.12 if role in ["caiman", "blackcaiman"] else (0.06 if role in ["rat", "tapeti", "agouti", "paca"] else 0.09)
			t.check(fraction > 0.01 and fraction < limit, "%s: only the tip of the resting snout at %.0f degrees (%.1f%%)" % [role, fov, fraction * 100.0])
	t.check(p.face.jaw.mesh != null and p.face.jaw.mesh.surface_get_array_index_len(0) > 90, "%s: has a lower jaw of its own" % role)

## Looking at a meal used to add another half radian below the steepest
## view, turning the camera backwards between the animal's forelegs.
func _look_down(t, role: String) -> void:
	if p.is_fish():
		t.check(not p.body.mesh.visible and p.face.muzzle.mesh != null, role + ": no clipped fin roots in the swimming view")
		return
	p.pitch = -1.25
	p._feed = 1.0
	p._feed_at = Vector3.INF
	p.input = {}
	p.vel = Vector3.ZERO
	p._leap = -1.0
	p.crouched = 1.0
	for i in 15: p._draw_body(0.04, 0.0)
	t.check((-p.camera.basis.z).dot(p.fwd()) > 0.4, role + ": you still face forward when eating at the steepest downward angle")
	t.check(p.body.peek < 0.01, role + ": the head leans over the forefeet while feeding")

## Where both front paws are in your picture: x and y from -1 to 1, or far outside.
func _feet() -> Array:
	var out := []
	var tall := tan(deg_to_rad(p.camera.fov) * 0.5)
	for l: Dictionary in p.body._legs:
		if not l.front: continue
		var sk := p.body.skeleton
		var at: Vector3 = _whole(sk) * sk.get_bone_global_pose(l.j[3]).origin
		var q := _whole(p.camera).affine_inverse() * at
		out.append(Vector2(q.x / (-q.z * tall * 1.78), q.y / (-q.z * tall)) if q.z < -p.camera.near else Vector2(9, 9))
	return out

func _whole(n: Node3D) -> Transform3D:
	var x := n.transform
	var up := n.get_parent()
	while up is Node3D:
		x = up.transform * x
		up = up.get_parent()
	return x

func _seen(f: Array) -> bool: return f.size() == 2 and f.all(func(v: Vector2) -> bool: return absf(v.x) < 1.0 and absf(v.y) < 1.0)

func _paws(t, role: String) -> void:
	p.swimming = false
	_prey("tapeti", 30.0)
	g.wildlife.leave_all()
	p.pitch = -0.95
	for i in 60: g.step(0.02)
	t.check(_seen(_feet()), "%s: you see your front paws when you look down %s" % [role, str(_feet())])
	p.input = {"forward": 1.0}
	var low := [INF, INF]; var high := [-INF, -INF]
	for i in 100:
		g.step(0.02)
		var f := _feet()
		for k in 2: low[k] = minf(low[k], f[k].y); high[k] = maxf(high[k], f[k].y)
	t.check(high[0] - low[0] > 0.12 and high[1] - low[1] > 0.12, "%s: and they step as you walk %s %s" % [role, str(low), str(high)])

func _slither(t, role: String) -> void:
	_prey("tapeti", 30.0)
	g.wildlife.leave_all()
	t.check(p.body._legs.is_empty() and p.body._snake.size() > 5, role + ": the spine drives a legless body")
	var joint: int = p.body._snake[5]
	var first := p.body.skeleton.get_bone_global_pose(joint).origin
	var sweep := 0.0
	p.input = {"forward": 1.0}
	p.pitch = -0.95
	for i in 80:
		p.step(0.02)
		sweep = maxf(sweep, absf(p.body.skeleton.get_bone_global_pose(joint).origin.x - first.x))
	t.check(sweep * p.body.size > 0.01, role + ": the body bends from side to side while moving")
	t.check(p.camera.position.is_finite() and p.camera.position.y > g.world.ground(p.camera.position), role + ": the eyes stay above the ground")

func _pounce(t) -> void:
	for role: String in ["ocelot", "jaguar", "puma", "margay"]:
		_start(role)
		_prey("tapeti", 30.0)
		g.wildlife.leave_all()
		if p.r.special == "pounce": p.special()
		else: p.attack()
		var seen := false
		for i in 40:
			g.step(0.01)
			seen = seen or _seen(_feet())
		t.check(seen, "%s: your paws reach out in front of you in a pounce" % role)

func _prey(sp: String, far: float) -> Wildlife.Actor:
	g.wildlife.leave_all()
	for i in 600:
		var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 2.0
		if g.world.ground(q) < 0.6: continue
		p.pos = Vector3(q.x, g.world.ground(q), q.z); p._y = p.pos.y
		p.yaw = 0.0; p.pitch = 0.0
		var at := p.pos + p.fwd() * far
		at.y = g.world.ground(at)
		if absf(at.y - p.pos.y) > 0.15 * maxf(1.0, far * 0.5) or at.y < 0.4 or far < 4.0 and not g.world.clear_way(p.pos + Vector3(0, 0.3, 0), at + Vector3(0, 0.15, 0)): continue
		var a := g.eco().add_animal(sp)
		g.eco().hold(a.id)
		var n := Wildlife.Actor.new()
		g.wildlife.enter(n, g.eco(), a, at, Wildlife.Life.GROUND)
		n.think = 99.0
		return n
	return null

func _bite(t) -> void:
	_start("ocelot")
	p.animal().energy = 0.4
	_prey("tapeti", 2.4)
	var at := {"open": 0.0, "hit": -1.0, "shut": -1.0}
	p.struck.connect(func(what: String, _n: Variant) -> void: if at.hit < 0.0: at.hit = p._clock; at["what"] = what)
	p.special()
	for i in 120:
		g.step(0.01)
		if at.hit < 0.0: at.open = maxf(at.open, p.gape)
		elif at.shut < 0.0 and p.gape < 0.1: at.shut = p._clock
	t.check(at.hit > 0.0, "the leap reaches the rabbit")
	t.check(at.open > 0.8, "the mouth is wide open before the bite (%.2f)" % at.open)
	t.check(at.shut > 0.0 and at.shut - at.hit < 0.09, "and shuts at the moment of contact (%.3f s)" % (at.shut - at.hit))

func _steady(t) -> void:
	var wide := []
	for dt: float in [0.004, 0.016, 0.05]:
		_start("jaguar")
		p.stamina.value = 1.0
		p.attack()
		var time := 0.0
		while time < 0.2 - dt * 0.5: g.step(dt); time += dt
		wide.append(p.gape)
	t.check(absf(wide[0] - wide[1]) < 0.12 and absf(wide[0] - wide[2]) < 0.2, "the same at any speed of the computer %s" % str(wide))

func _miss(t, role: String) -> void:
	# At the river a caiman can catch a prawn on the first frame. Keep prey out of this miss.
	g.wildlife.leave_all()
	g.shoals.forget()
	g.smalls.forget()
	p.attack()
	var wide := 0.0
	for i in 200:
		p.step(0.01)
		wide = maxf(wide, p.gape)
	t.check(not p._hit and wide > 0.8 and p.gape == 0.0 and p.toss < 0.01, "%s: a miss also opens and shuts the mouth (%.2f, then %.2f)" % [role, wide, p.gape])

func _chew(t) -> void:
	_start("jaguar")
	p.animal().energy = 0.3
	var n := _prey("deer", 1.0)
	n.eco.hurt(n.id, 5.0, "a test")
	g.wildlife.struck(n)
	p.pos = g.wildlife.carcasses[-1].pos + Vector3(0.2, 0, 0)
	p.input = {"eat": true}
	for i in 3: g.step(0.01)
	t.check(p._feed > 0.0, "you eat from the body")
	p.yaw = p._feed_yaw + 0.8
	var turns := 0
	var up := false
	var held := false
	for i in 500:
		if i == 300: p.input = {}
		g.step(0.01)
		if i == 20: held = p.face.food == "meat" and p.face.left > 0.8
		if i == 200: held = held and p.face.left < 0.5
		if not up and p.gape > 0.25: up = true; turns += 1
		elif up and p.gape < 0.1: up = false
	t.check(held, "with a piece of meat between them, which gets smaller")
	t.check(p.face.food == "", "and is gone at the end")
	t.check(turns >= 4 and turns <= 16, "jaws chew while you eat (%d times in 3 s)" % turns)
	t.check(p.gape == 0.0 and p.toss < 0.01, "and rest when the meal is over")
	t.check(absf(angle_difference(p.yaw, p._feed_yaw)) < 0.3, "your head turns to what you eat")

func _drink(t) -> void:
	_start("jaguar")
	for i in 3000:
		var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 3.0
		var h := g.world.ground(q)
		if h > 0.05 and h < 0.3 and p._water_near(q, 1.0):
			p.pos = Vector3(q.x, h, q.z); p._y = h
			break
	p.water = 0.3
	p.eat()
	t.check(p.water > 0.6, "you drink")
	var laps := 0
	var out := false
	for i in 300:
		g.step(0.01)
		if not out and p._lick.visible: out = true; laps += 1
		elif out and not p._lick.visible: out = false
	t.check(laps >= 3, "with your tongue (%d times)" % laps)
	t.check(not p._lick.visible and p.gape == 0.0, "and then the mouth closes")

func _roar(t) -> void:
	_start("jaguar")
	p.stamina.value = 1.0
	var n := _prey("deer", 12.0)
	n.think = 0.1
	var from := n.pos.distance_to(p.pos)
	p.special()
	var long := 0.0
	for i in 300:
		g.step(0.01)
		if p.gape > 0.5: long += 0.01       # wide, but not so far that your own teeth drop out of view
	t.check(long > 0.7 and long < 2.5, "a roar holds the mouth open as long as it sounds (%.2f s)" % long)
	t.check(n.brain.state == AnimalBrain.FLEE and n.pos.distance_to(p.pos) > from + 3.0, "and the deer runs from you (%.1f to %.1f m)" % [from, n.pos.distance_to(p.pos)])
	t.check(p.gape == 0.0, "then it closes")

func _calm(t) -> void:
	var most := []
	for calm: bool in [false, true]:
		_start("caiman")
		p.calm = calm
		p._roll = 1.2
		var spin := 0.0
		for i in 130:
			g.step(0.01)
			spin = maxf(spin, absf(p.camera.rotation.z))
		most.append(spin)
	t.check(most[0] > 0.5 and most[1] < 0.12, "less motion: the death roll does not turn your view %s" % str(most))
	g.free()
	g = null
