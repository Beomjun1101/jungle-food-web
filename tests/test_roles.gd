extends RefCounted
## Living as each of the playable animals.
var t: Variant
var g: Game

func run(tt, part := 0, parts := 1) -> void:
	t = tt
	if part == 0: _journey()
	if parts == 1 or part == 1:
		g = Game.new()
		g.setup(7, 0, 1)
		_skills()
		g.free()

func _journey() -> void:
	g = Game.new()
	g.headless_setup(7)
	for r: String in Roles.ALL:
		_be(r)
		var p := g.player
		t.check(p.role == r and g.eco_of(p.id).animals[p.id].species == r, r + ": you are one of its kind in the web")
		var h := g.world.ground(p.pos)
		if p.is_fish(): t.check(h < -0.6 and p.pos.y < 0.0 and p.pos.y > h, r + " begins under water")
		else: t.check(h > -0.4, r + " begins on land or at the shore")
		t.check(p.camera.position.distance_to(p.pos) < p.body.length + 0.1 and p.camera.position.y >= h, r + ": your eyes are in your head")
		var nearest := INF
		var eye := p.eye_in_body()
		for v: Vector3 in p.body.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: nearest = minf(nearest, v.distance_to(eye / p.body.size) * p.body.size)
		t.check(nearest > p.camera.near, "%s: nothing of you blocks your eyes (%.3f)" % [r, nearest])
		var home := p.pos
		var a := _pace(false)
		p.stamina.value = 1.0
		var b := _pace(true)
		t.check(a > 0.0 and b > a * 1.4, "%s runs faster than it walks (%.2f, %.2f m/s)" % [r, a, b])
		var s: float = p.stamina.value
		p.cool = 0.0
		if p.swimming and p.r.moves == "walk":       # its run ended in a river, where nobody jumps
			p.pos = home
			g.step(0.03)
		var was := "leap %.2f, stun %.2f, swims %s, strength %.2f, at %s" % [p._leap, g.dangers.stun, p.swimming, p.stamina.value, p.pos]
		p.jump()
		t.check(p._leap >= 0.0 and p._kind == "jump", "%s: Space jumps (%s)" % [r, was])
		for i in 30: g.step(0.03)
		t.check(p.stamina.value < 1.0 and p.pos.is_finite(), r + ": and that costs strength")
		if p.is_fish():
			for i in 200:
				p.yaw += 0.05
				p.pitch = sin(i * 0.1)
				p.input = {"forward": 1.0, "sprint": true}
				g.step(0.05)
				if g.world.ground(p.pos) > -0.25 or p.pos.y > 0.0 or p.pos.y < g.world.ground(p.pos): t.check(false, r + " never leaves the water"); break
			p.input = {}
	_growth()
	_poison()
	_burst()
	_kick()
	_zigzag()
	_freeze()
	_jaguar()
	_caiman()
	_nip()
	_water()
	_tadpole()
	_owl()
	_escape()
	_heat()
	_rise()
	g.free()

func _be(r: String) -> void:
	g.progress = Progress.new(4)
	g.progress.begin(r)
	g.live_again()
	g.wildlife.leave_all()

func _full(quest: String) -> void:
	g.progress.growth = 1.0
	g.progress.quests = [{"id": quest, "count": 0.0, "seen": [], "done": false}]

func _pace(run_: bool) -> float:
	var p := g.player
	p.input = {"forward": 1.0, "sprint": run_}
	p.pitch = 0.0
	var best := 0.0
	for k in 6:
		p.yaw = k * 1.05
		for i in 12: g.step(0.03)
		var from := p.pos
		for i in 8: g.step(0.03)
		best = maxf(best, Vector2(p.pos.x - from.x, p.pos.z - from.z).length() / 0.24)
	p.input = {}
	return best

func _put(sp: String, d: float) -> Wildlife.Actor:
	var a := g.eco().add_animal(sp)
	a.age = g.web.species[sp].lifespan_days * 0.4
	var p := g.player
	var n := Wildlife.Actor.new()
	var at := p.pos
	for i in 24:
		p.yaw = i * TAU / 24
		at = p.pos + p.fwd() * d
		if (g.world.ground(at) > 0.1) == (not p.is_fish()) and g.world.push_out(at, 0.35) == at: break
	g.eco().hold(a.id)
	g.wildlife.enter(n, g.eco(), a, Vector3(at.x, p.pos.y if p.is_fish() else g.world.ground(at), at.z), Wildlife.Life.SWIM if p.is_fish() else Wildlife.Life.GROUND)
	return n

func _growth() -> void:
	_be("tapeti")
	var p := g.player
	p.animal().energy = 0.4
	var small := p.body.size
	for i in 12:
		p._places.clear()
		p._feed = 0.0
		p.pos += Vector3(2.1, 0, 0)
		p.pos.y = g.world.ground(p.pos)
		p.eat()
	t.check(g.progress.growth > 0.05, "grazing makes a tapeti grow (%.2f)" % g.progress.growth)
	g.progress.growth = 1.0
	g.step(0.03)
	t.check(p.body.size > small * 1.2, "growing makes your body larger")

func _poison() -> void:
	_be("frog")
	_full("poison")
	var owl := _put("owl", 0.6)
	var before: float = owl.a.health
	g._on_wild("attacked", {"by": owl, "force": 0.95})
	t.check(g.alive and g.player.animal().health > 0.1, "a grown frog survives a bite")
	t.check(owl.a.health < before - 0.2, "and the biter is poisoned")
	t.check(g.progress.quests[0].done, "which finishes the quest")
	var snake := _put("groundsnake", 0.6)
	before = snake.a.health
	g._on_wild("attacked", {"by": snake, "force": 0.4})
	t.check(is_equal_approx(snake.a.health, before), "ground snakes resist the poison")

func _chase(sp: String, d: float) -> Wildlife.Actor:
	var n := _put(sp, d)
	n.a.energy = 0.1
	n.other = "player"
	n.hunting = true
	n.sig = 1.0
	n.think = 9.0
	n.brain.state = AnimalBrain.CHARGE
	return n

func _burst() -> void:
	_be("frog")
	g.progress.growth = 1.0
	var owl := _chase("owl", 0.6)
	var hp: float = owl.a.health
	g.player.special()
	t.check(owl.a.health < hp and owl.brain.state != AnimalBrain.CHARGE and g.player.slick > 0.0, "a burst of poison makes a hunter let go %s" % str([hp, owl.a.health, owl.brain.state, g.player.slick, owl.pos.distance_to(g.player.pos), g.player.rest_special]))
	hp = owl.a.health
	g.player.special()
	t.check(owl.a.health == hp, "and it has to rest before the next one")

func _kick() -> void:
	var lost := 0
	for i in 12:
		_be("tapeti")
		g.progress.growth = 1.0
		g.rng.seed = i
		var cat := _chase("ocelot", 0.6)
		g.player.attack()
		if cat.brain.state != AnimalBrain.CHARGE: lost += 1
	t.check(lost >= 4 and lost <= 12, "a kick can make a hunter let go (%d of 12)" % lost)

func _zigzag() -> void:
	_be("tapeti")
	g.progress.growth = 1.0
	var lost := 0
	for i in 12:
		g.wildlife.leave_all()
		g.player.stamina.value = 1.0
		g.player.cool = 0.0
		g.player._leap = -1.0
		var cat := _chase("puma", 3.0)
		g.player.rest_special = 0.0
		g.player.special()
		if cat.brain.state != AnimalBrain.CHARGE: lost += 1
	t.check(lost >= 5 and lost <= 12, "a zigzag often shakes off a hunter (%d of 12)" % lost)

func _freeze() -> void:
	_be("tapeti")
	_full("frozen")
	var limit := g.wildlife.limit
	g.wildlife.limit = 0
	var p := g.player
	p.input = {"crouch": true}
	for i in 100: g.step(0.03)
	t.check(is_equal_approx(p.stamina.value, 1.0 - 3.0 * Stamina.SPRINT_COST / p.stamina.capacity), "C spends strength even when frozen in place")
	t.check(p.cover() > 0.9, "a frozen tapeti is almost invisible (%.2f)" % p.cover())
	var cat := _put("puma", 7.0)
	cat.think = 99.0
	for i in 200:
		cat.hunting = false
		cat.pos = p.pos + p.fwd() * 7.0
		g.step(0.03)
	t.check(g.progress.quests[0].done, "a hunter that passes a frozen tapeti finishes the quest")
	cat.a.energy = 0.4
	var wind: Vector2 = g.forest.weather.wind
	g.forest.weather.wind = Vector2.ZERO
	g.wildlife.light = 0.1
	g.wildlife._sense(cat)
	t.check(not cat.hunting, "a quiet hidden animal can avoid a distant hunter")
	cat.pos = p.pos + p.fwd() * 0.9
	g.wildlife._sense(cat)
	t.check(cat.hunting and cat.other is String and cat.sig > 0.9, "a hungry puma notices a hidden tapeti within a step, even at night")
	var bottom := cat.pos
	cat.pos.y = g.world.ground(bottom) - cat.body.length
	g.wildlife._sense(cat)
	t.check(not cat.hunting, "close detection cannot see through terrain")
	cat.pos = bottom
	p.input = {"crouch": true, "forward": 1.0}
	p.step(0.05)
	t.check(not p.frozen and p.cover() < 0.6, "moving breaks the freeze")
	p.input = {"crouch": true, "forward": 1.0, "sprint": true}
	for i in 6: p.step(0.05)
	t.check(p.crouched == 0.0, "sprinting stands up")
	p.input = {}
	g.wildlife.limit = limit
	g.forest.weather.wind = wind

func _jaguar() -> void:
	_be("jaguar")
	g.progress.growth = 1.0
	var deer := _put("deer", 12.0)
	g.player.special()
	t.check(deer.brain.alarm > 0.9 and g.player.detected.has(deer.id) and g.player.sensed.is_empty(), "a roar scares prey and highlights its outline only")
	g.wildlife.leave_all()
	var tries := 0
	var e := g.eco()
	var got := false
	while tries < 8 and not got:
		tries += 1
		g.wildlife.leave_all()
		g.player.stamina.value = 1.0
		g.player.cool = 0.0
		g.player._feed = 0.0
		g.player.animal().energy = 0.4
		g.player.animal().health = 1.0
		var x := _put("capybara", 1.9)
		x.think = 99.0
		g.player.attack()
		for i in 40: g.step(0.03)
		got = not e.animals.has(x.id)
	t.check(got, "a jaguar can bring down a capybara (try %d)" % tries)
	t.check(g.wildlife.carcasses.size() == 1 and g.wildlife.carcasses[0].kg > 20.0 and g.player.animal().energy < 0.41, "all of it lies there, and you have not eaten yet")

func _caiman() -> void:
	_be("caiman")
	g.progress.growth = 1.0
	var p := g.player
	p.animal().energy = 0.4
	var cap := _put("capybara", 1.2)
	for i in 12:           # the weather and so the river differ from run to run: not over a root or a bank, where nobody could bite
		if p.target(p.strike_reach()) == cap: break
		g.wildlife.leave_all()
		p.pos += Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 2.0
		p.pos.y = g.world.ground(p.pos)
		cap = _put("capybara", 1.2)
	var h: float = cap.a.health
	p.stamina.value = 1.0
	p.special()
	t.check(cap.a.health < h - 0.2 or not g.eco().animals.has(cap.id), "a death roll tears large prey")

func _nip() -> void:
	_be("piranha")
	_full("larger")
	var p := g.player
	p.animal().energy = 0.5
	var big := _put("arapaima", 0.5)
	var h: float = big.a.health
	p.stamina.value = 1.0
	p.attack()
	for i in 12: g.step(0.03)
	t.check(big.a.health < h and p.animal().energy > 0.5, "a piranha cuts food from a giant fish")
	t.check(g.progress.quests[0].done, "and feeds on an animal larger than itself")
	p.special()
	t.check(p.frenzy > 0.0, "blood allows a frenzy")
	g.wildlife.leave_all()
	g.wildlife.carcasses.clear()
	p.frenzy = 0.0
	p.rest_special = 0.0
	p.special()
	t.check(p.frenzy == 0.0, "no blood, no frenzy")

func _water() -> void:
	_be("ocelot")
	var p := g.player
	p.water = 0.5
	for i in 100: p.step(0.05)
	t.check(p.water < 0.5, "you get thirsty")
	var shore := Vector3.INF
	for r in range(4, 900, 3): for k in 24:
		var q := Vector3(cos(k * TAU / 24) * r, 0, sin(k * TAU / 24) * r)
		if shore == Vector3.INF and g.world.ground(q) > 0.05 and g.world.ground(q) < 0.15: shore = q
	p.pos = shore
	g.step(0.03)
	p.water = 0.3
	p.eat()
	t.check(p.water > 0.4, "at the water you drink")
	p.water = 0.0
	p.animal().health = 1.0
	for i in 200: p.step(0.05)
	t.check(p.animal().health < 0.99, "thirst costs health")

func _tadpole() -> void:
	_be("frog")
	_full("tadpole")
	for i in 5: g.step(0.03)
	t.check(not g.errand.is_empty() and g.errand.stage == 0, "your tadpole waits somewhere")
	g.player.pos = g.errand.pos
	g.step(0.03)
	t.check(g.errand.stage == 1 and g.errand.pos.distance_to(g.player.pos) > 5.0 and g.world.ground(g.errand.pos) > 0.0, "you carry it to a pool on land, where no fish live")
	g.player.pos = g.errand.pos
	g.step(0.03)
	t.check(g.progress.quests[0].done, "in the pool it is safe")

func _owl() -> void:
	_be("frog")
	var p := g.player
	var a := g.eco().add_animal("owl")
	a.age = 30.0
	a.energy = 0.2
	g.eco().hold(a.id)
	var n := Wildlife.Actor.new()
	g.wildlife.enter(n, g.eco(), a, p.pos + Vector3(5, 4, 0), Wildlife.Life.PERCH)
	n.other = "player"
	n.hunting = true
	n.sig = 1.0
	n.think = 99.0
	var bites := [0]
	g.wildlife.happened.connect(func(w: String, _d: Dictionary) -> void: if w == "attacked": bites[0] += 1)
	for i in 160: g.step(0.03)
	t.check(bites[0] > 0, "a hungry owl dives from its branch at a frog")
	g.wildlife.leave_all()

func _escape() -> void:
	_be("tapeti")
	_full("chases")
	var cat := _chase("puma", 9.0)
	g.step(0.03)
	cat.hunting = false
	cat.other = null
	cat.brain.state = AnimalBrain.ALERT
	g.step(0.03)
	t.check(g.progress.quests[0].count == 1.0, "a hunter that gives up is one escape")
	g._on_wild("attacked", {"by": cat, "force": 0.1})
	t.check(g.progress.quests[0].count == 0.0, "a bite breaks the run")

func _heat() -> void:
	_be("frog")
	var p := g.player
	var ambient: float = g.forest.weather.warmth
	g.forest.weather.warmth = 0.84
	p._warm(1.0, 1.0, 0.0)
	var first := p.body_heat
	t.check(first > 0.5 and p.heat_state() == "Comfortable", "a frog warms gradually in sunlight")
	p.body_heat = 0.5
	for i in 60: p._warm(1.0 / 60, 1.0, 0.0)
	t.check(is_equal_approx(first, p.body_heat), "warming follows elapsed time at any frame rate")
	p._warm(60.0, 1.0, 0.0)
	t.check(p.heat_state() == "Hot", "a frog left in the midday sun gets hot")
	p.swimming = true
	p._warm(60.0, 1.0, 0.0)
	t.check(p.heat_state() == "Comfortable", "the river cools the frog")
	p.swimming = false
	g.forest.weather.warmth = 0.22
	p._warm(90.0, 0.0, 0.0)
	t.check(p.heat_state() == "Comfortable", "a cool night alone need not chill the frog")
	p._warm(60.0, 0.0, 1.0)
	t.check(p.heat_state() == "Cold", "heavy rain in the same air chills the frog")
	var a := p.animal()
	a.energy = 0.8
	for heat: float in [0.0, 1.0, 0.5]:
		p.body_heat = heat
		a.health = 0.5
		p._needs(0.1, a, false, false)
		var rate: float = (a.health - 0.5) / (0.1 * 0.0011)
		if heat == 0.5: t.check(is_equal_approx(rate, 1.0), "usual healing in comfort")
		else: t.check(rate >= 0.9 and rate < 1.0, "even extreme heat or cold only slows healing a little")
	p.body_heat = 0.0
	_be("tapeti")
	t.check(p.body_heat == 0.5, "a new life starts comfortable")
	p._warm(60.0, 0.0, 1.0)
	t.check(p.heat_state() == "Comfortable", "a tapeti stays warm in the same rain")
	var resting := p.body_heat
	p.vel = Vector3.RIGHT * p.r.run
	p._warm(30.0, 0.0, 1.0)
	t.check(p.body_heat > resting, "running warms a tapeti")
	g.forest.weather.warmth = ambient

func _rise() -> void:
	_be("frog")
	_full("night")
	var old := g.player.id
	t.check(g.become("tapeti") == false, "no rising before the quests are done")
	g.progress.quests[0].done = true
	t.check(g.become("tapeti") and g.player.role == "tapeti" and g.alive, "the frog becomes a tapeti")
	var still := false
	for e: Ecosystem in g.forest.regions.values(): still = still or e.animals.has(old)
	t.check(not still, "the old body is gone from the web")
	var ended := [""]
	g.died.connect(func(w: String) -> void: ended[0] = w)
	g.eco_of(g.player.id).kill(g.player.id, "puma")
	g.step(0.03)
	t.check(ended[0] == "puma" and g.progress.died() == Roles.of_rank(1), "a dead tapeti falls to rank 1")

## Run on real ground, with no other hunters or scavengers stealing the test prey.
func _skills() -> void:
	g.wildlife.limit = 0
	g.world.patient = true
	g.rng.seed = 5
	_be("agouti")
	_full("sniffed")
	var p := g.player
	p.special()
	var trail := p.fruit_trail()
	t.check(p.sniff > 0.0 and not trail.is_empty(), "the agouti smells fruit in actual plant cells")
	if not trail.is_empty():
		var fruit: Vector3 = trail.front().point
		p.pos = fruit
		p.pos.y = g.world.ground(fruit)
		p.animal().energy = 1.0
		p.water = 1.0
		p.eat()
		t.check(g.progress.quests[0].count == 0.0 and p._places.is_empty(), "a full agouti leaves the fruit")
		p.animal().energy = 0.35
		p.eat()
		t.check(p.animal().energy > 0.35 and g.progress.quests[0].count == 1.0, "E eats fruit found by scent")
		t.check(not p.fruit_trail().any(func(d: Dictionary) -> bool: return d.point == fruit), "eaten fruit is gone from the scent trail")
		p._feed = 0.0
		p._y = p.pos.y
	var attacker := _put("puma", 0.35)
	attacker.hunting = true
	attacker.other = "player"
	p.attack()
	for k in 10: p.step(0.025)
	t.check(not attacker.hunting and attacker.a.health > 0.0, "incisors break a hunter's grip without killing it")

	for role: String in ["otter", "puma", "blackcaiman"]:
		_be(role)
		_full("rushfish" if role == "otter" else p.r.special)
		p._grow(p.animal())
		t.check(p.sniff == 0.0, "scent ends with the agouti's life")
		p.swimming = role == "puma"
		p.special()
		t.check(p._leap < 0.0 and p.rest_special == 0.0 and p.stamina.value == 1.0, role + ": no skill or cost in the wrong habitat")
		if role != "puma":
			var way := g._river_side(g.world.global_xz(p.pos))
			t.check(not way.is_zero_approx(), role + ": born on a bank beside deep water")
			p.pos += Vector3(way.x, 0, way.y) * 9.0
			p.pos.y = -p.eye_in_body().y * 0.72
			p._y = p.pos.y
		p.step(0.02)
		p.stamina.value = 0.01
		p.special()
		t.check(p.rest_special == 0.0 and p._leap < 0.0, role + ": no cooldown on a tired attempt")
		p.stamina.value = 1.0
		p.animal().energy = 0.35
		if role == "otter":
			var fish := {"p": p.pos + p.fwd() * 0.55, "school": {"kind": g.eco()._pick_kind("smallfish"), "scare": 0.0}}
			g.shoals.all.append(fish)
		else:
			var prey := _put("agouti" if role == "puma" else "capybara", 1.4)
			if role == "puma":
				for i in 24:
					p.yaw = TAU * i / 24
					prey.pos = p.pos + p.fwd() * 4.8
					prey.pos.y = g.world.ground(prey.pos)
					if p.target(7.0) == prey: break
			else:
				# A swimming capybara at the surface, in front of the caiman.
				prey.pos = p.pos + p.fwd() * 1.4
				prey.pos.y = -0.05
			prey.a.quick = 0.75
			g.rng.seed = 7
		p.special()
		t.check(p._leap >= 0.0 and p._kind == p.r.special and is_equal_approx(p.stamina.value, 1.0 - p.r.dash[2] / p.stamina.capacity), role + ": Q launches once")
		for k in 40: p.step(0.025)
		t.check(g.progress.quests[0].count == 1.0, role + ": only a successful catch advances its quest")
		if role == "otter":
			t.check(g.shoals.all.is_empty() and p.animal().energy > 0.35, "one fish leaves the school and feeds the otter")
			_full("swim")
			for k in 6: p.step(0.025)
			t.check(g.progress.quests[0].count == 0.0, "floating with the current earns no metres")
			p.input = {"forward": 1.0}
			for k in 6: p.step(0.025)
			t.check(g.progress.quests[0].count > 0.0, "paddling earns metres")
		else:
			t.check(g.wildlife.carcasses.size() == 1 and p.animal().energy <= 0.35, role + ": the ambush leaves a body for E")
		p.special()
		t.check(p._leap < 0.0 and p.rest_special > 0.0, role + ": no second use while cooling down")
