extends RefCounted
## The frog's tongue: it must reach a real insect, bring it back and only then feed you.
var g: Game
var p: Player

func run(t) -> void:
	g = Game.new()
	g.headless_setup(7)
	g.wildlife.leave_all()
	g.wildlife.limit = 0            # no snake may end the test
	g.progress = g.practise("frog")
	g.begin()
	p = g.player
	g.wildlife.leave_all()
	g.step(0.02)
	# insects around you are the ones the forest holds here
	var found := {}
	for i in 60:
		g.bugs._places.clear()
		p.pos = _dry(i * 7)
		g.bugs.step(0.02)
		for b: Dictionary in g.bugs.all: found[b.group] = found.get(b.group, 0) + 1
	t.check(found.size() >= 4, "several groups of small animals live on the ground (%s)" % str(found))
	for x: String in found: t.check(not g.web.link("frog", x).is_empty() and g.eco().biomass(x) > 0.0, "%s are frog food that really lives here" % x)
	# --- a good shot
	var b := _face(0.7)
	p.animal().energy = 1.0
	t.check(not p.in_reach(), "the aiming cross never offers a meal when already full")
	var resting: Vector3 = b.p
	var pool: float = g.eco().pools[b.group]
	p.animal().energy = 0.4
	var meals := g.meals.size()
	var sounds := []
	g.made_sound.connect(func(n: String) -> void:
		if n in ["tongue", "tongue_touch", "gulp"]: sounds.append(n))
	t.check(p.in_reach(), "the frog can strike the insect before it")
	p.attack()
	t.check(not p.in_reach(), "another click cannot launch a second tongue")
	t.check(not p.tongue.is_empty(), "a click sends out the tongue")
	var far := 0.0
	var held := 0
	var early := false
	var removed_early := false
	var key := Vector3i(b.cell.x, b.cell.y, b.i)
	var touched := false
	var time := 0.0
	var shown := 0
	while not p.tongue.is_empty() and time < 2.0:
		g.step(0.01); time += 0.01
		if p.tongue.is_empty(): break
		far = maxf(far, p.tongue.long)
		if g.bugs.gone.has(key): removed_early = true
		if b.state == "stuck": touched = true
		if b.state == "stuck" and p.tongue.tip.is_equal_approx(p.tongue.aim) and resting.distance_to(b.p) < 0.0001: held += 1
		if touched and b.state == "stuck" and b.p.distance_to(p.tongue.tip) < 0.004: shown += 1
		if p.animal().energy > 0.4001 and p.tongue.t < Player.TONGUE[3]: early = true
	t.check(far > 0.01, "it is a real length (%.3f m)" % far)
	t.check(held >= 4 and held <= 5, "the pad holds the catch for about 45 ms without lifting it early")
	t.check(sounds == ["tongue", "tongue_touch", "gulp"], "one launch, one contact and one swallow")
	t.check(touched and shown > 3, "the insect sticks to the tip and rides back (%d pictures)" % shown)
	t.check(not early, "food comes only after the mouth has closed")
	t.check(not removed_early and g.bugs.gone.has(key), "saving during retrieval cannot lose an insect before the meal is recorded")
	t.check(b.state == "gone" and p.animal().energy > 0.4, "then it is swallowed (%.3f)" % p.animal().energy)
	t.check(time > 0.3 and time < 0.9, "all of it takes about half a second (%.2f s)" % time)
	t.check(g.meals.size() == meals + 1 and g.eco().pools[b.group] < pool, "one insect is one record, and one less in the forest")
	# --- it does not come back at once
	g.bugs._places.clear()
	g.bugs.step(0.01)
	t.check(not g.bugs.all.any(func(x: Dictionary) -> bool: return x.cell == b.cell and x.i == b.i), "an eaten insect stays eaten")
	p._clock += 500.0
	g.bugs._places.clear()
	g.bugs.step(0.01)
	t.check(g.bugs.all.any(func(x: Dictionary) -> bool: return x.cell == b.cell and x.i == b.i), "later another takes its place")
	# --- nothing there
	sounds.clear()
	p.animal().energy = 0.4
	p.pitch = 0.9
	meals = g.meals.size()
	p.attack()
	for i in 16: g.step(0.01)
	t.check(p.tongue.tip.distance_to(p.tongue.aim) > 0.0001, "a miss comes straight back")
	_wait()
	t.check(sounds == ["tongue"], "a miss makes only the launch sound")
	t.check(p.animal().energy <= 0.4 and g.meals.size() == meals, "a tongue in the air brings nothing")
	# --- too far
	b = _face(3.0)
	p.attack()
	_wait()
	t.check(b.state != "gone" and g.meals.size() == meals, "nor does one that is too far away")
	# --- a leap breaks it off
	b = _face(0.7)
	p.animal().energy = 0.4
	p.attack()
	while p.tongue.t < Player.TONGUE[2] + 0.02 if not p.tongue.is_empty() else false: g.step(0.01)
	p.stamina.value = 1.0; p.cool = 0.0
	p.jump()
	t.check(p.tongue.is_empty() and b.state == "" and p.animal().energy <= 0.4 and g.meals.size() == meals, "jumping away lets the insect go, and feeds nobody")
	# --- the same at any speed of the computer
	var gains := []
	for dt: float in [0.004, 0.016, 0.05, 0.12]:
		for i in 40: g.step(0.1)
		b = _face(0.7)
		b.group = "mites"
		p.animal().energy = 0.4
		var n := g.meals.size()
		p.attack()
		for i in 400: if not p.tongue.is_empty(): g.step(dt)
		gains.append(g.meals.size() - n)
	t.check(gains == [1, 1, 1, 1], "slow or fast pictures give the same meal %s" % str(gains))
	# Releasing movement and clicking on the same frame should brake the
	# frog even if it was sprinting sideways when you turned to the insect.
	for dt: float in [0.01, 0.05]:
		b = _face(0.70)
		b.group = "mites"
		p.animal().energy = 0.4
		p.vel = Vector3.RIGHT * p.r.run * 0.8
		var before := g.meals.size()
		p.attack()
		for i in 60:
			if p.tongue.is_empty(): break
			g.step(dt)
		t.check(g.meals.size() == before + 1, "braking to strike a stationary mite works at %.2f s frames" % dt)
	# A failed transfer from the local food pool leaves no phantom
	# disappearance or meal record. The insect can move again.
	b = _face(0.7)
	b.group = "mites"
	p.animal().energy = 0.4
	meals = g.meals.size()
	key = Vector3i(b.cell.x, b.cell.y, b.i)
	p.attack()
	p._lap(Player.TONGUE[3] + 0.01)
	var eco := g.eco_of(p.id)
	var mites: float = eco.pools.mites
	eco.pools.mites = 0.0
	p._lap(0.25)
	t.check(b.state == "" and not g.bugs.gone.has(key) and meals == g.meals.size(), "a failed swallow releases the insect without recording a meal")
	eco.pools.mites = mites
	# Braking should not erase a noisy approach.
	b = _face(0.5)
	b.group = "flies"
	p.vel = Vector3.RIGHT * p.r.run * 0.8
	p.attack()
	g.step(0.01)
	t.check(b.air > 0.0, "a nearby fly still flees a sprinting frog")
	p._let_go()        # finish the previous shot at the fly
	g.progress.quests = [g.progress._empty_quest("insects")]
	for ant: String in ["atta_cephalotes", "paraponera_clavata", "atta_cephalotes", "azteca_alfari", "odontomachus_bauri"]:
		b = _face(0.6)
		b.group = "ants"
		b.kind = ant
		p.animal().energy = 0.4
		g.eco_of(p.id).pools.ants = g.eco_of(p.id).capacity.ants
		g.rng.seed = 7       # no random slip in the species test
		var before := g.meals.size()
		p.attack()
		for i in 30:
			if p.tongue.is_empty(): break
			p._lap(0.02)
		t.check(g.meals.size() == before + 1 and g.meals.back() == ant, "the eaten ant is recorded as " + ant)
	var q: Dictionary = g.progress.quests[0]
	t.check(q.done and q.count == 4.0 and q.seen.size() == 4, "four ant species complete the quest, a duplicate is ignored")
	g.free()

func _wait() -> void:
	for i in 200:
		if p.tongue.is_empty(): return
		g.step(0.01)

func _dry(from: int) -> Vector3:
	for i in range(from, from + 400):
		var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 2.0
		var h := g.world.ground(q)
		if h > 0.4 and g.world.push_out(q, 0.3) == q and is_equal_approx(h, g.world.soil(q)): return Vector3(q.x, h, q.z)
	return p.pos

## Stands in front of an insect that sits still, at a part of the tongue's reach.
func _face(part: float) -> Dictionary:
	p._leap = -1.0; p.vel = Vector3.ZERO; p.input = {}
	for i in 300:
		p.pos = _dry(i * 5)
		g.bugs.step(0.01)
		for b: Dictionary in g.bugs.all:
			if b.group == "flies" or b.state != "" or b.p.y > g.world.soil(b.p) + 0.005: continue
			b.v = 0.0; b.wait = 99.0
			p.pos = b.p + Vector3(0, 0, p.reach() * part)
			p.pos.y = g.world.ground(p.pos)
			p._y = p.pos.y
			p.swimming = false
			p.yaw = 0.0
			var to: Vector3 = b.p - p.mouth_eye()
			p.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			if part > 1.0 or g.bugs.target(p.mouth_eye(), p.aim(), p.reach()) == b: return b
	return {}
