extends RefCounted
## Playing as the ocelot in the real forest.
func run(t) -> void:
	var g := Game.new()
	g.headless_setup(7)
	var p := g.player
	var w := g.world
	t.check(w.ground(p.pos) > 0.1, "you start on dry land")
	g.step(0.03)
	var eye := p.eye_in_body() / p.body.size
	var close := INF
	for v: Vector3 in p.body.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: close = minf(close, v.distance_to(eye) * p.body.size)
	t.check(close > 0.11, "your own head does not block your eyes (%.2f m)" % close)
	var worst := absf(angle_difference(p._body_yaw, p.yaw))
	for i in 20:   # looking around fast while standing
		p.yaw += 0.9
		g.step(0.016)
		worst = maxf(worst, absf(angle_difference(p._body_yaw, p.yaw)))
	t.check(worst < 1.0, "your body never swings in front of your eyes (%.1f rad)" % worst)
	# All three gaits use this individual's speed multiplier. Compare base
	# speeds so a change to the regional birth order cannot skew the check.
	var quick: float = p.animal().quick
	t.check(quick >= 0.75 and quick <= 1.3, "individual speed is in the birth range")
	var walk := _go(g, {"forward": 1.0}, 1.5) / quick
	t.check(walk > 1.6 and walk < 2.4, "walking speed %.2f m/s" % walk)
	var sneak := _go(g, {"forward": 1.0, "crouch": true}, 1.5) / quick
	t.check(sneak > 0.6 and sneak < 1.0, "stalking speed %.2f m/s" % sneak)
	p.stamina.value = 1.0
	var run_ := _go(g, {"forward": 1.0, "sprint": true}, 1.2) / quick
	t.check(run_ > 6.0 and run_ < 10.0, "sprint speed %.2f m/s" % run_)
	t.check(p.stamina.value < 0.95, "sprinting tires you")
	# a pounce that lands
	var eco := g.eco()
	var rabbit := _put(g, "tapeti", 2.6)
	p.stamina.value = 1.0
	p.animal().energy = 0.4
	p.special()
	for i in 40: g.step(0.03)
	t.check(not eco.animals.has(rabbit.id), "the rabbit is caught")
	_eat(g)
	t.check(p.animal().energy > 0.45, "eating it feeds you (%.2f)" % p.animal().energy)
	t.check(g.journal.has("sylvilagus_brasiliensis"), "the field guide remembers the rabbit")
	t.check(g.wildlife.carcasses.size() > 0, "remains are left for scavengers")
	# danger comes before dinner
	p.animal().energy = 0.4
	p.input = {"eat": true}
	g.step(0.03)
	t.check(p._feed > 0.0, "you are still eating")
	p.input = {"forward": 1.0, "sprint": true, "eat": true}
	for i in 12: g.step(0.03)
	t.check(p._feed == 0.0 and p.meal_part == 0.0, "running breaks off a meal")
	p.input = {}
	# a pounce that misses costs strength
	g.wildlife.leave_all()
	p.stamina.value = 1.0
	p.cool = 0.0
	p.rest_special = 0.0
	p.special()
	for i in 30: g.step(0.03)
	t.check(p.stamina.value < 0.85, "a missed pounce costs strength (%.2f)" % p.stamina.value)
	# poison
	g.wildlife.leave_all()
	var frog := _put(g, "frog", 1.6, "dendrobates_tinctorius")
	p.stamina.value = 1.0
	p.cool = 0.0
	p.animal().health = 1.0
	if frog != null and not g.web.link("ocelot", "frog").is_empty():
		p.rest_special = 0.0
		p.special()
		for i in 40: g.step(0.03)
		t.check(p.animal().health > 0.95 or g.wildlife.carcasses.is_empty(), "a dead poison frog hurts nobody yet")
		p.animal().energy = 0.4
		_eat(g)
		t.check(p.animal().health < 0.9, "a poison frog hurts you")
	# hunger is a real clock: a full stomach lasts about one day in the forest, less if you run
	p.animal().energy = 0.9
	for i in 200: p.step(0.05)
	var lost: float = (0.9 - p.animal().energy) * DayCycle.BODY_SECONDS / 10.0
	t.check(lost > 0.6 and lost < 1.3, "resting for a day costs most of a full stomach (%.2f)" % lost)
	p.animal().energy = 0.0
	p.animal().health = 1.0
	for i in 200: p.step(0.05)
	t.check(p.animal().health < 0.99, "an empty stomach costs health")
	p.animal().energy = 0.5
	# danger
	g.wildlife.leave_all()
	p.animal().health = 1.0
	var jaguar := _put(g, "jaguar", 1.0)
	jaguar.a.energy = 0.2
	g._on_wild("attacked", {"by": jaguar, "force": 0.5})
	t.check(p.animal().health < 0.65, "a jaguar's strike wounds you")
	var ended := [""]
	g.died.connect(func(why: String) -> void: ended[0] = why)
	g._on_wild("attacked", {"by": jaguar, "force": 0.9})
	g.step(0.03)
	t.check(ended[0] == "jaguar", "it can kill you, and you are told by whom (%s)" % ended[0])
	g.live_again()
	t.check(p.animal().health > 0.9 and g.eco().animals.has(p.id), "you can live again as a new animal")
	# small food is a snack, not an endless table
	g.wildlife.leave_all()
	g.wildlife.carcasses.clear()
	var shore := _shore(w)
	p.pos = Vector3(shore.x, 0, shore.y)
	p.vel = Vector3.ZERO
	p._leap = -1.0
	p._feed = 0.0
	g.step(0.03)
	g.eco().pools["crabs"] = g.eco().capacity["crabs"]
	p.animal().energy = 0.5
	p.water = 1.0            # at the river a thirsty animal would drink first
	p.eat()
	var once: float = p.animal().energy
	t.check(once > 0.5 and once < 0.56, "a crab is a small meal (%.3f)" % once)
	p._feed = 0.0
	p.eat()
	t.check(p.animal().energy <= once, "a searched place has nothing more for now")
	p.animal().energy = 1.0
	p._places.clear()
	p._feed = 0.0
	p.eat()
	t.check(p._feed == 0.0, "a full cat does not eat")
	# trees, water, long frames, far travel
	var trees := w.trees_near(p.pos, 30.0).filter(func(x: Dictionary) -> bool: return x.r > 0.2)
	if not trees.is_empty():
		p.pos = trees[0].at
		g.step(0.03)
		t.check(Vector2(p.pos.x - trees[0].at.x, p.pos.z - trees[0].at.z).length() > trees[0].r, "you cannot stand inside a tree")
	g.step(4.0)
	t.check(p.pos.is_finite() and p.animal().health > 0.0, "a very long frame breaks nothing")
	var q := _water(w)
	p.pos = Vector3(q.x, 0, q.y)
	for i in 20: g.step(0.05)
	t.check(p.swimming and p.pos.y > -0.6, "in deep water you swim")
	p.pos = Vector3(5200, 0, 300)
	g.step(0.05)
	t.check(p.pos.length() < World.SHIFT, "far travel keeps you near the middle of the scene")
	# the forest goes on around you
	g.wildlife.leave_all()
	for i in 500: g.step(0.05)
	t.check(g.wildlife.actors.size() > 5, "animals gather around you: %d" % g.wildlife.actors.size())
	var held := 0
	for r: Ecosystem in g.forest.regions.values(): for a: Dictionary in r.animals.values(): if a.held and not a.player: held += 1
	t.check(held == g.wildlife.actors.size(), "each body is one real animal (%d held, %d bodies)" % [held, g.wildlife.actors.size()])
	# choosing the time of day moves the whole forest, not only the sun
	g.skip_to(22.0)
	t.check(absf(g.cycle.hour - 22.0) < 0.01 and g.eco().is_night() and g.cycle.darkness() > 0.5, "skipping to night makes it night for every animal")
	g.free()

## Goes to the newest body and holds E.
func _eat(g: Game) -> void:
	var p := g.player
	if g.wildlife.carcasses.is_empty(): return
	p.input = {}
	for i in 12: g.step(0.03)
	p.pos = g.wildlife.carcasses[-1].pos + Vector3(0.25, 0, 0)
	p.input = {"eat": true}
	for i in int(p.meal_time() / 0.03) + 3: g.step(0.03)
	p.input = {}

func _go(g: Game, input: Dictionary, secs: float) -> float:
	var p := g.player
	for y in 12:   # find an open direction
		p.yaw = y * TAU / 12
		var ok := true
		for d in range(1, 12): 
			var at := p.pos + Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * d
			if g.world.ground(at) < 0.1 or g.world.push_out(at, 0.3).distance_to(at) > 0.01: ok = false
		if ok: break
	p.input = input
	for i in 20: g.step(0.03)
	var from := p.pos
	for i in int(secs / 0.03): g.step(0.03)
	p.input = {}
	return Vector2(p.pos.x - from.x, p.pos.z - from.z).length() / (int(secs / 0.03) * 0.03)

func _put(g: Game, sp: String, d: float, kind := "") -> Wildlife.Actor:
	var a := g.eco().add_animal(sp)
	if kind != "": a.kind = kind
	a.age = g.web.species[sp].lifespan_days * 0.3
	var p := g.player
	var at := Vector3.ZERO
	for i in 24:   # face an open, dry direction
		p.yaw = i * TAU / 24
		at = p.pos + p.fwd() * d
		var mid := p.pos + p.fwd() * d * 0.5
		if g.world.ground(at) > 0.1 and g.world.push_out(at, 0.35) == at and g.world.push_out(mid, 0.35) == mid: break
	var n := g.wildlife.add(g.eco(), a, at)
	if n != null: n.pos = Vector3(at.x, g.world.ground(at), at.z)
	return n

func _shore(w: World) -> Vector2:
	for r in range(4, 900, 3): for k in 24:
		var p := Vector2.from_angle(k * TAU / 24) * r
		var h := w.ground(Vector3(p.x, 0, p.y))
		if h > 0.05 and h < 0.2: return p
	return Vector2.ZERO

func _water(w: World) -> Vector2:
	for r in range(10, 600, 6): for k in 16:
		var p := Vector2.from_angle(k * TAU / 16) * r
		if w.ground(Vector3(p.x, 0, p.y)) < -1.0: return p
	return Vector2.ZERO
