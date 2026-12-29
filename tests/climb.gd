extends SceneTree
## A simple robot lives as one animal in the real game: how fast does it grow, and what kills it?
## -- <role> <minutes of play> [seed]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var role: String = args[0]
	var minutes := float(args[1])
	var g := Game.new()
	root.add_child(g)
	g.setup(7, 0, int(args[2]) if args.size() > 2 else 3)
	var climb := Progress.new(3)
	climb.begin(role)
	g.progress = climb
	g.begin()
	var p := g.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var way := rng.randf() * TAU
	var ends := {}
	g.died.connect(func(w: String) -> void: ends[w] = ends.get(w, 0) + 1)
	var time := 0.0
	var grown := -1.0
	var best := 0.0
	var escapes := 0
	var eaten := 0
	var tally := {"tries": 0, "bites": 0, "prey near": 0.0, "hunter near": 0.0, "hungry hunter": 0.0, "chased": 0.0}
	g.wildlife.happened.connect(func(w: String, _d: Dictionary) -> void: if w == "attacked": tally.bites += 1)
	var said := {}
	g.said.connect(func(t: String, _s: float) -> void: said[t] = said.get(t, 0) + 1)
	while time < minutes * 60.0:
		time += 0.1
		if not g.alive:
			eaten += g.meals.size()
			climb.begin(role)
			g.live_again()
		if int(time * 10) % 40 == 0: way = rng.randf() * TAU
		var hunted := false
		var prey: Wildlife.Actor = null
		var near := 45.0
		for n: Wildlife.Actor in g.wildlife.actors:
			var d := n.pos.distance_to(p.pos)
			if d < 30.0 and not g.web.link(n.a.species, role).is_empty():
				tally["hunter near"] += 0.1
				if n.a.energy < 0.72: tally["hungry hunter"] += 0.1
			if n.hunting and n.other is String and d < 16.0:
				hunted = true
				way = atan2(n.pos.x - p.pos.x, n.pos.z - p.pos.z)
			# a caiman lives from the water and its banks, not from a chase through the forest
			elif role == "caiman" and g.world.ground(n.pos) > 0.35: continue
			elif d < near and n.life in [Wildlife.Life.GROUND, Wildlife.Life.SWIM] and g.eco_of(p.id).can_eat(p.id, n.id):
				near = d
				prey = n
		p.input = {"forward": 1.0, "sprint": hunted}
		if hunted: tally.chased += 0.1
		if prey != null: tally["prey near"] += 0.1
		p.pitch = 0.0
		if hunted:
			if not p.r.dash.is_empty() and p.rest_special <= 0.0: p.special()
			elif p.r.hit.is_empty(): p.jump()
		elif prey != null and p.animal().energy < 0.9:
			var to := prey.pos - p.pos
			way = atan2(-to.x, -to.z)
			if p.is_fish(): p.pitch = asin(clampf(to.normalized().y, -1, 1))
			p.input = {"forward": 1.0, "crouch": near > _far(p) and near < 14.0}
			if near < _far(p) * 0.8 + p.body.length * 0.5:
				if p._leap < 0.0 and p.cool <= 0.0: tally.tries += 1
				if role == "ocelot" and p.rest_special <= 0.0: p.special()
				else: p.attack()
		# a caiman does not chase: it floats still at the bank and turns towards what comes to drink
		if role == "caiman" and not hunted and prey != null and p.swimming:
			var to := prey.pos - p.pos
			way = atan2(-to.x, -to.z)
			pass
			p.input = {"forward": 1.0, "crouch": near < 8.0}
			if near < _far(p) * 0.9 + p.body.length * 0.5 and p._leap < 0.0 and p.cool <= 0.0:
				tally.tries += 1
				p.attack()
		if role == "caiman" and not hunted and prey == null and not p.swimming:
			for k in 64:
				var q := p.pos + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * (2.0 + k / 8 * 5.0)
				if g.world.ground(q) < -0.5:
					way = atan2(p.pos.x - q.x, p.pos.z - q.z)
					break
		# a frog looks for insects, hops up to them and aims its tongue
		var bug := {}
		if role == "frog" and not hunted and p.animal().energy < 0.95: bug = _nearest(g, p)
		if not bug.is_empty():
			var to: Vector3 = bug.p - p.mouth_eye()
			way = atan2(-to.x, -to.z)
			p.yaw = way
			p.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
			p.input = {"forward": 0.0 if to.length() < p.reach() * 0.9 else 1.0}
			if to.length() < p.reach() and p.tongue.is_empty() and p._feed <= 0.0 and p._leap < 0.0:
				tally.tries += 1
				p.attack()
		elif role != "frog" and p._feed <= 0.0 and p._leap < 0.0 and int(time * 10) % 12 == 0 and not hunted: p.eat()
		if p.swimming and p.r.moves == "walk" and prey == null:   # swim to the nearest shore
			for k in 48:
				var q := p.pos + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * (3.0 + k / 8 * 6.0)
				if g.world.ground(q) > 0.1:
					way = atan2(p.pos.x - q.x, p.pos.z - q.z)
					break
		# a dead body is food: go to it and hold E
		if not hunted and p.can_eat_now() and p.animal().energy < 0.9:
			if not p.near_body().is_empty(): p.input = {"eat": true}
			else:
				for c: Dictionary in g.wildlife.carcasses:
					if Wildlife.meat(c) and c.pos.distance_to(p.pos) < 6.0 and p._likes_dead(c):
						way = atan2(p.pos.x - c.pos.x, p.pos.z - c.pos.z)
						p.input = {"forward": 1.0}
						break
		p.yaw = way
		if g.world.ground(p.pos + p.fwd() * 2.0) < (-0.2 if p.r.moves == "walk" else -9.0) and not hunted: way += 1.3
		g.step(0.1)
		best = maxf(best, climb.growth)
		if climb.growth >= 1.0 and grown < 0.0:
			grown = time / 60.0
			break
	print("%-8s %s  lives lost: %s  species eaten in this life: %d  food %.2f water %.2f" % [role, "fully grown after %.1f minutes" % grown if grown > 0 else "NOT grown in %.0f minutes, best %.0f%%" % [minutes, best * 100], ends, g.meals.size(), p.animal().energy, p.water])
	print("         ", tally)
	if args.size() > 3: print(said)
	g.free()
	quit()

## How far its strike or pounce carries it.
func _far(p: Player) -> float:
	var m: Array = p.r.dash if p.role == "ocelot" and p.rest_special <= 0.0 else p.r.hit
	return m[0] * m[1] if not m.is_empty() else 1.0

## The closest insect that is not taken yet.
func _nearest(g: Game, p: Player) -> Dictionary:
	var best := {}
	var least := 1.6
	for b: Dictionary in g.bugs.all:
		var d: float = b.p.distance_to(p.pos)
		if b.state == "" and d < least: least = d; best = b
	return best
