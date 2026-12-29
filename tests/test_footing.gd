extends RefCounted
## Whatever goes over the ground takes its bumps, roots and logs smoothly: no jerks, no trembling on the spot.
var g: Game
var _tree: SceneTree
const DT := 1.0 / 60.0

func run(t) -> void:
	_tree = t
	_others(t)
	_yourself(t)
	_eyes(t)
	g.free()

func _start(role: String) -> void:
	if g != null: g.free()
	g = Game.new()
	_tree.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	g.progress = g.practise(role)
	g.begin()
	g.wildlife.leave_all()
	g.step(0.02)

## Places with a log, a root or a steep bump a few steps ahead: [from, yaw]
func _bumps(many: int) -> Array:
	var out := []
	var w := g.world
	for i in 9000:
		var q := g.player.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 0.35
		if w._top(q) < w.soil(q) + 0.05 or w._top(q) > w.soil(q) + 0.5 or w.soil(q) < 0.3: continue
		var yaw := i * 1.7
		var from := q - Vector3(-sin(yaw), 0, -cos(yaw)) * 1.0
		if w._top(from) > w.soil(from) or w.push_out(from, 0.3) != from: continue
		if out.any(func(o: Array) -> bool: return (o[0] as Vector3).distance_to(from) < 1.0): continue
		from.y = w.ground(from)
		out.append([from, yaw])
		if out.size() >= many: break
	return out

func _others(t) -> void:
	_start("jaguar")
	var spots := _bumps(4)
	t.check(spots.size() == 4, "there is rough ground to try (%d places)" % spots.size())
	for sp: String in ["rat", "groundsnake", "lizard", "armadillo", "caiman", "tapeti", "ocelot"]:
		if not g.web.species.has(sp): print("no ", sp); continue
		var jerk := 0.0; var still := 0; var turns := 0; var frames := 0
		for spot: Array in spots:
			g.wildlife.leave_all()
			var a := g.eco().add_animal(sp)
			g.eco().hold(a.id)
			var n := Wildlife.Actor.new()
			g.wildlife.enter(n, g.eco(), a, spot[0], Wildlife.Life.GROUND)
			n.yaw = spot[1]
			var act := {"speed": maxf(n.slow, 0.4), "dir": Vector2(-sin(n.yaw), -cos(n.yaw))}
			n.brain._dir = act.dir
			var last := [n.pos.y, 0.0, n.yaw, 0.0]
			for i in 300:
				var before := n.pos
				act.dir = n.brain._dir
				g.wildlife._on_ground(n, DT, act)
				g.wildlife._place(n, DT)
				n.body.animate(DT)
				if n.body.plan == AnimalBody.Plan.HOPPER: continue
				var vy: float = (n.pos.y - last[0]) / DT
				if i > 2: jerk = maxf(jerk, absf(vy - last[1]))
				var spin := angle_difference(last[2], n.yaw)
				if signf(spin) != signf(last[3]) and absf(spin) > 0.02 and absf(last[3]) > 0.02: turns += 1
				last = [n.pos.y, vy, n.yaw, spin]
				if i > 40:
					frames += 1
					if Vector2(n.pos.x - before.x, n.pos.z - before.z).length() < act.speed * DT * 0.12: still += 1
		print("%s: jerk %.2f m/s, stands %.0f%%, trembles %d" % [sp, jerk, 100.0 * still / maxi(1, frames), turns])
		t.check(jerk < 1.2, "%s: goes over bumps without a jerk (%.2f m/s from one picture to the next)" % [sp, jerk])
		t.check(still <= frames * 0.10, "%s: does not get stuck (%d of %d)" % [sp, still, frames])
		t.check(turns < 6, "%s: does not tremble (%d)" % [sp, turns])

func _yourself(t) -> void:
	for role: String in ["frog", "tapeti", "ocelot", "caiman", "jaguar"]:
		_start(role)
		var p := g.player
		var jerk := 0.0; var still := 0; var frames := 0
		for spot: Array in _bumps(4):
			p.pos = spot[0]; p._y = p.pos.y; p._feed = 0.0; p._leap = -1.0
			p.yaw = spot[1]; p.pitch = -0.1
			p.input = {"forward": 1.0}
			var last := [INF, 0.0]
			for i in 240:
				g.wildlife.leave_all()
				var before := p.pos
				p.step(DT)
				var vy: float = (p._y - last[0]) / DT if is_finite(last[0]) else 0.0
				if i > 2: jerk = maxf(jerk, absf(vy - last[1]))
				last = [p._y, vy]
				if i > 30:
					frames += 1
					if Vector2(p.pos.x - before.x, p.pos.z - before.z).length() < float(p.r.walk) * DT * 0.08: still += 1
		print("you as %s: jerk %.2f m/s, stand %.0f%%" % [role, jerk, 100.0 * still / maxi(1, frames)])
		t.check(jerk < 1.6, "%s: your eyes go over bumps without a jerk (%.2f)" % [role, jerk])
		t.check(still <= frames * 0.12, "%s: roots and logs do not hold you (%d of %d)" % [role, still, frames])

## Your eyes do not shake with every stone: what is left when smooth movement is taken away, against the height of your eyes.
func _eyes(t) -> void:
	for x: Array in [["frog", 0.30], ["tapeti", 0.14], ["ocelot", 0.06], ["jaguar", 0.05]]:
		_start(x[0])
		g.wildlife.limit = 0
		var p := g.player
		var ys := []
		var low := INF
		for i in 700:
			p.stamina.value = 1.0; p.animal().energy = 0.8; p.water = 1.0
			p.input = {"forward": 1.0, "sprint": true}
			p.yaw = 0.8 + sin(i * 0.004) * 0.5
			g.step(DT)
			ys.append(NAN if p.swimming else p.camera.position.y)
			low = minf(low, p.camera.position.y - maxf(g.world.ground(p.camera.position), 0.0))
		var left := []
		for i in range(4, ys.size() - 4):
			var m := 0.0
			for k in range(-4, 5): m += ys[i + k] / 9.0
			if not is_nan(m): left.append(absf(ys[i] - m))
		left.sort()
		var shake: float = left[int(left.size() * 0.95)] / p.eye_in_body().y if left.size() > 50 else 0.0
		t.check(left.size() > 50 and shake < x[1], "%s runs over rough ground and its view stays steady (%.0f%% of its eye height)" % [x[0], shake * 100.0])
		t.check(low > p.camera.near, "%s: and never sees from under the ground" % x[0])
