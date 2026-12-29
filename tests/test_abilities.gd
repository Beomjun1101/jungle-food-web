extends RefCounted
## Exercise Q through Player. Each encounter is staged at a real spawn, then advanced
## without spawning any other wildlife or moving the prey away from the player.
var t: Variant
var g: Game
var p: Player

func run(tests) -> void:
	t = tests
	g = Game.new()
	g.setup(7, 0, 1)
	g.world.patient = true
	g.wildlife.limit = 0
	p = g.player
	_escape()
	_dig()
	_lash()
	_coil("boa", "rat")
	_coil("anaconda", "paca")
	_fish("eel", "shocked")
	_fish("arapaima", "gulped")
	_fish("catfish", "felt")
	_fish("dolphin", "echoed")
	_sniff()
	_pounce()
	g.free()

func _start(role: String, quest := "") -> void:
	g.progress = g.practise(role)
	g.live_again()
	if quest != "":
		g.progress.quests = [{"id": quest, "count": 0.0, "seen": [], "done": false}]
	p.pitch = 0.0
	p.animal().energy = 0.35

func _put(species: String, distance: float) -> Wildlife.Actor:
	var a := g.eco().add_animal(species)
	a.age = g.web.species[species].lifespan_days * 0.4
	var n := Wildlife.Actor.new()
	g.eco().hold(a.id)
	g.wildlife.enter(n, g.eco(), a, p.pos, Wildlife.Life.GROUND)
	for i in 24:
		p.yaw = i * TAU / 24
		n.pos = p.pos + p.fwd() * distance
		n.pos.y = g.world.ground(n.pos)
		if n.pos.y > 0.0 and p.target(distance + 0.5) == n: break
	return n

func _escape() -> void:
	_start("rat")
	var cat := _put("ocelot", 4.0)
	cat.hunting = true
	cat.other = "player"
	p.swimming = true
	p.special()
	t.check(cat.hunting and p.rest_special == 0.0 and p.stamina.value == 1.0, "a rat cannot scurry while swimming")
	p.swimming = false
	p.special()
	t.check(p._kind == "scurry" and p._leap >= 0.0 and p.cover() > 0.9 and not cat.hunting, "the rat dashes out of pursuit")
	for i in 80: p.step(0.025)
	t.check(p._hidden <= 0.0 and p.rest_special > 0.0, "concealment ends before the next dash")
	_start("paca")
	p.swimming = true
	p.special()
	t.check(p._kind == "splash" and p._leap >= 0.0 and p.stamina.value < 1.0, "a paca can dash while swimming")

func _dig() -> void:
	_start("armadillo", "dug")
	for group: String in ["ants", "termites"]: g.eco().pools[group] = g.eco().capacity[group]
	p.animal().energy = 1.0
	p.special()
	t.check(p.rest_special == 0.0 and p._places.is_empty(), "digging while full leaves the colony intact")
	p.animal().energy = 0.35
	p.special()
	t.check(p.animal().energy > 0.35 and g.progress.quests[0].count == 1.0 and p._places.size() == 1, "digging finds insects and counts one meal")
	for i in 45: p.step(0.1)
	p.animal().energy = 0.35
	p.special()
	t.check(p.rest_special == 0.0 and g.progress.quests[0].count == 1.0, "the same patch cannot feed the armadillo twice")

func _lash() -> void:
	_start("tegu")
	var cat := _put("ocelot", 0.8)
	cat.hunting = true
	cat.other = "player"
	p.special()
	t.check(p._lash > 0.0 and not cat.hunting and cat.vel.length() > 0.0, "a tail swipe drives off the hunter")
	var remaining := p.stamina.value
	p.special()
	t.check(p.stamina.value == remaining and p.rest_special > 0.0, "a second swipe on cooldown costs nothing")

func _coil(role: String, prey: String) -> void:
	_start(role, "coiled")
	p.special()
	t.check(p.rest_special == 0.0 and p.stamina.value == 1.0, role + ": no charge for grasping empty air")
	var n := _put(prey, 0.8)
	p.special()
	t.check(n.pinned > 0.0 and p._kind == "coil" and p.rest_special > 0.0, role + ": the victim is pinned immediately")
	for i in 16: p.step(0.025)
	t.check(g.wildlife.carcasses.is_empty() and g.progress.quests[0].count == 0.0, role + ": holding prey is not yet a kill")
	for i in 26: p.step(0.025)
	t.check(g.wildlife.carcasses.size() == 1 and g.progress.quests[0].count == 1.0 and p.animal().energy <= 0.35, role + ": constriction leaves one carcass to eat")

func _fish(role: String, quest: String) -> void:
	_start(role, quest)
	var fish := {"p": p.pos + p.aim() * 0.55, "school": {"kind": g.eco()._pick_kind("smallfish"), "scare": 0.0}}
	g.shoals.all.append(fish)
	p.stamina.value = 0.01
	p.special()
	t.check(p.rest_special == 0.0 and p.scan == 0.0 and p._leap < 0.0 and not fish.has("stun"), role + ": no free skill or cooldown when tired")
	p.stamina.value = 1.0
	p.special()
	t.check(p.rest_special > 0.0 and p.stamina.value < 1.0 and g.progress.quests[0].count == 0.0, role + ": Q costs stamina and does not itself earn a meal")
	if role == "eel": t.check(fish.get("stun", 0.0) > 0.0, "the discharge stuns a real fish")
	if role in ["catfish", "dolphin"]: t.check(p.scan > 0.0, role + ": the scan lasts long enough to hunt")
	if role != "arapaima":
		g.rng.seed = 7
		p.attack()
	for i in 20: p.step(0.025)
	t.check(g.shoals.all.is_empty() and p.animal().energy > 0.35 and g.progress.quests[0].count == 1.0, role + ": a successful hunt removes one fish, feeds you and advances " + quest)

func _sniff() -> void:
	_start("tayra", "sniffed")
	p.special()
	var trail := p.fruit_trail()
	t.check(p.sniff > 0.0 and not trail.is_empty(), "a tayra can follow a scent to fallen fruit")
	if trail.is_empty(): return
	p.pos = trail.front().point
	p.pos.y = g.world.ground(p.pos)
	p.eat()
	t.check(p.animal().energy > 0.35 and g.progress.quests[0].count == 1.0, "a tayra eats fruit found by scent")

func _pounce() -> void:
	_start("margay")
	p.stamina.value = 0.01
	p.special()
	t.check(p._leap < 0.0 and p.rest_special == 0.0, "a tired margay cannot pounce and keeps Q available")
	p.stamina.value = 1.0
	p.special()
	t.check(p._kind == "pounce" and p._leap >= 0.0 and p.rest_special > 0.0 and p.stamina.value < 1.0, "a margay leaps from the ground")
