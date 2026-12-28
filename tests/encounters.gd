extends SceneTree
## How alive is the forest for one animal? It walks about like a curious player and only looks.
## -- <role> <minutes> [seed] [hour]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var role: String = args[0]
	var minutes := float(args[1])
	var g := Game.new()
	root.add_child(g)
	g.set_process(false)
	g.setup(7, 1, int(args[2]) if args.size() > 2 else 3)
	g.progress = g.practise(role)
	g.begin()
	if args.size() > 3: g.skip_to(float(args[3]))
	var p := g.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var goal := rng.randf() * TAU
	var first := {}
	var saw := {}
	var kinds := {}
	var acts := {}
	var was := {}
	var visible := 0.0
	var food := 0.0
	var pop := 0
	var known := {}
	g.wildlife.happened.connect(func(w: String, _d: Dictionary) -> void: acts[w] = acts.get(w, 0) + 1)
	var time := 0.0
	while time < minutes * 60.0:
		time += 0.1
		p.animal().energy = 0.7; p.animal().health = 1.0; p.water = 1.0; p.poison = 0.0; p.bleeding = 0.0
		if int(time * 10) % 80 == 0: goal = rng.randf() * TAU
		if g.world.ground(p.pos + p.fwd() * 2.0) < (-0.2 if p.r.moves in ["walk", "hop"] else -9.0): goal += 0.4
		p.yaw = lerp_angle(p.yaw, goal, 0.12)
		p.input = {"forward": 1.0 if int(time) % 12 < 9 else 0.0}
		g.step(0.1)
		var now := 0
		for n: Wildlife.Actor in g.wildlife.actors:
			var to := n.pos - p.camera.position
			var d := to.length()
			var clear: bool = d < 4.0 + n.body.length * 24.0 and to.normalized().dot(p.aim()) > 0.6 and g.world.clear_view(p.camera.position, n.pos + Vector3(0, n.body.length * 0.2, 0))
			if not known.has(n.id):
				known[n.id] = true
				if clear and d < 26.0 and time > 1.0: pop += 1
			if n.brain.state != was.get(n.id, 0) or n.feeding > 0.0 and not was.has("f%d" % n.id):
				if d < 45.0 and (n.brain.state in [AnimalBrain.FLEE, AnimalBrain.STALK, AnimalBrain.CHARGE] or n.feeding > 0.0):
					var w: String = "feeding" if n.feeding > 0.0 else {AnimalBrain.FLEE: "fleeing", AnimalBrain.STALK: "stalking", AnimalBrain.CHARGE: "charging"}[n.brain.state]
					acts[w] = acts.get(w, 0) + 1
					if clear: acts["seen " + w] = acts.get("seen " + w, 0) + 1
			was[n.id] = n.brain.state
			if n.feeding > 0.0: was["f%d" % n.id] = true
			else: was.erase("f%d" % n.id)
			if not clear: continue
			now += 1
			saw[n.id] = true
			kinds[n.a.kind] = true
			if p._can_eat(n) and not first.has("prey"): first["prey"] = time
			if not g.web.link(n.a.species, role).is_empty() and not first.has("hunter"): first["hunter"] = time
		visible += now * 0.1
		var ok := false
		if role == "frog": ok = not g.bugs.seen(p.pos, p.fwd(), 1.2).is_empty()
		else: ok = p.target(6.0 + p.body.length * 4.0, func(n: Wildlife.Actor) -> bool: return p._can_eat(n)) != null or not p._blood(12.0).is_empty()
		if ok: food += 0.1
	print("%-8s first prey %s s, first hunter %s s | animals seen %.1f/min, %d kinds, in view %.2f at a time | food in reach %d%% | near: %s | popped up in view: %d | closing with %d bodies" % [role, "%.0f" % first.prey if first.has("prey") else "-", "%.0f" % first.hunter if first.has("hunter") else "-",
		saw.size() / minutes, kinds.size(), visible / time, food / time * 100.0, acts, pop, g.wildlife.actors.size()])
	g.free()
	quit()
