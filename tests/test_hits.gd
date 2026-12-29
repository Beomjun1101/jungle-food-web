extends RefCounted
## One bite, one animal, one record: what you can hit, and what is written down when you eat.
var g: Game
var said := []
var _tree_test := false       ## put it there even behind a trunk
var _free := true             ## the player may turn to find an open place

func run(t) -> void:
	g = Game.new()
	g.headless_setup(7)
	g.said.connect(func(x: String, _s: float) -> void: said.append(x))
	var p := g.player
	# --- one kill is one record
	var kills := []
	var fed := []
	g.progress = _Spy.new(kills, fed)
	g.progress.practice = true
	g.progress.begin("ocelot")
	var n := _prey("tapeti", 2.2)
	_pounce()
	t.check(n.eco == null or not g.eco().animals.has(n.id), "the rabbit is caught")
	t.check(kills.size() == 1 and fed.is_empty() and p.animal().energy < 0.41, "it is dead, and nothing is eaten yet")
	# --- eating is a matter of holding E, for some seconds
	var c: Dictionary = g.wildlife.carcasses[-1]
	p.cool = 0.0; p._leap = -1.0; p._feed = 0.0
	p.pos = c.pos + Vector3(0.3, 0, 0)
	t.check(p.near_body() == c, "you stand over the body")
	p.input = {"eat": true}
	for i in 30: g.step(0.03)
	t.check(p.meal_part > 0.2 and p.meal_part < 0.8 and fed.is_empty(), "the ring fills while you hold E (%.2f)" % p.meal_part)
	# A second carcass moves nearer (e.g. drifting down a stream).
	# The meal already started on the first must not silently change.
	var other: Dictionary = c.duplicate()
	other.pos = p.pos
	g.wildlife.carcasses.append(other)
	p._hold_meal(0.01, false)
	t.check(p._feed_at == c.pos, "holding E keeps the same body when another comes closer")
	g.wildlife.carcasses.erase(c)
	p._hold_meal(0.01, false)
	t.check(p.meal_part < 0.01, "a different carcass cannot inherit time spent at the old one")
	g.wildlife.carcasses.erase(other)
	g.wildlife.carcasses.append(c)
	p.input = {}
	g.step(0.03)
	t.check(p.meal_part == 0.0 and fed.is_empty(), "letting go too soon gives nothing")
	_hold()
	t.check(fed.size() == 1 and p.animal().energy > 0.45, "held to the end it feeds you (%.2f)" % p.animal().energy)
	t.check(g.journal.get(n.kind.id, {}).get("eaten", 0) == 1, "one caught animal is one record in the field guide (%s)" % str(g.journal.get(n.kind.id)))
	t.check(g.meals.size() == 1, "one meal")
	t.check(c in g.wildlife.carcasses and c.kg > 0.0, "and the rest of the body stays")
	# --- eating on from the same body is a meal, but not another animal
	_wait_(); p.animal().energy = 0.3
	p.pos = c.pos + Vector3(0.3, 0, 0)
	_hold()
	t.check(fed.size() == 2, "eating from the body feeds you again")
	t.check(g.meals.size() == 1 and g.journal[n.kind.id].eaten == 1, "but it is still the same animal")
	t.check(kills.size() == 1, "and no second kill")
	# --- a miss writes nothing
	_fresh()
	var before := [g.meals.size(), kills.size(), fed.size(), g.journal.values().reduce(func(n: int, x: Dictionary) -> int: return n + int(x.eaten), 0)]
	_pounce()
	t.check(before == [g.meals.size(), kills.size(), fed.size(), g.journal.values().reduce(func(n: int, x: Dictionary) -> int: return n + int(x.eaten), 0)], "a miss writes nothing down")
	t.check(said.any(func(x: String) -> bool: return "miss" in x.to_lower()), "and you are told it was a miss")
	# --- nothing behind you
	_fresh()
	var back := _prey("tapeti", 1.2, PI)
	_pounce()
	t.check(g.eco().animals.has(back.id), "an animal behind you is not hit")
	# --- nothing through a trunk
	_fresh()
	var found := false
	_tree_test = true
	for tree: Dictionary in g.world.trees_near(p.pos, 60.0):
		if tree.r < 0.3 or g.world.ground(tree.at) < 0.3: continue
		var at: Vector3 = tree.at + Vector3(tree.r + 0.45, 0, 0)
		p.pos = Vector3(at.x, g.world.ground(at), at.z)
		p.yaw = PI / 2          # looking along -x, at the trunk
		var hid := _prey("tapeti", tree.r * 2.0 + 0.9)
		if g.world.clear_view(p.pos + Vector3(0, 0.3, 0), hid.pos + Vector3(0, 0.15, 0)): continue
		found = true
		t.check(p.target(3.0) == null, "you cannot reach through a trunk")
		break
	t.check(found, "a trunk was tried")
	_tree_test = false
	# --- of two animals, the one you look at
	_fresh()
	p.pos = _spot(func(h: float) -> bool: return h > 0.8)
	var mid := _prey("tapeti", 1.5)
	_free = false; _tree_test = true
	var side := _prey("tapeti", 1.2, 0.8)
	_tree_test = false; _free = true
	t.check(p.target(3.0) == mid, "the animal in the middle of your view is chosen, not the nearest")
	side.a.health = 1.0
	# --- the attack is generous, and the aiming cross tells the truth about it
	_fresh()
	t.check(not p.in_reach(), "the cross stays pale while nothing is there")
	var caught := 0
	for k in 12:
		_fresh()
		var x := _prey("tapeti", 1.3, [0.0, 0.45, -0.45][k % 3])
		if x == null: continue
		x.think = 99.0
		if not p.in_reach(): continue
		var had := [x.a.health, x.brain.alarm, kills.size()]
		p.rest_special = 0.0
		p.attack()
		for i in 30: g.step(0.03)
		if kills.size() > had[2] or x.brain.alarm > had[1]: caught += 1
	t.check(caught >= 10, "a strike a little beside your prey still touches it (%d of 12)" % caught)
	# --- a bite with no gain is no meal
	_fresh()
	p.animal().energy = 1.0
	var many := fed.size()
	p._nip(_prey("tapeti", 1.0))
	t.check(fed.size() == many, "a bite that gives no food is no meal")
	# --- the death roll needs something to hold that you can eat
	g.progress = g.practise("caiman"); g.begin()
	g.wildlife.leave_all()
	p = g.player
	# The caiman can start in the shallows. A jaguar needs firm ground to appear.
	p.pos = _spot(func(h: float) -> bool: return h > 0.5)
	var jag := _prey("jaguar", 0.8)
	t.check(jag != null and p.target(p.body.length * 1.05 * Player.WIDE) == jag, "a jaguar stands within reach of the jaws")
	if jag != null:
		p.stamina.value = 1.0; p.rest_special = 0.0
		var hp: float = jag.a.health
		p.special()
		t.check(p._roll <= 0.0 and p.rest_special <= 0.0 and jag.a.health == hp, "no death roll with an animal you could never hold")
	# --- the caiman's stretch of water is water
	var held := []
	g.progress = _Spy.new([], [], held)
	g.progress.practice = true
	g.progress.begin("caiman")
	var dry := _spot(func(h: float) -> bool: return h > 1.2)
	p.pos = dry; g._home = Vector2.INF
	p.swimming = false
	for i in 5: g._deeds(0.25, 0.1)
	t.check(held.is_empty(), "standing on dry land holds no water")
	p.pos = _spot(func(h: float) -> bool: return h < -0.8)
	g._home = Vector2.INF
	for i in 5: g._deeds(0.25, 0.1)
	t.check(held.size() == 5, "lying in the river does (%d)" % held.size())
	g.free()

func _wait_() -> void:
	g.player.input = {}
	for i in 20: g.step(0.03)

func _hold() -> void:
	var p := g.player
	var n: int = int(p.meal_time() / 0.03) + 3
	p.input = {"eat": true}
	for i in n:
		if p.animal().energy > 0.97: break
		g.step(0.03)
	p.input = {}

func _fresh() -> void:
	g.wildlife.leave_all()
	said.clear()
	var p := g.player
	p.cool = 0.0; p._leap = -1.0; p._feed = 0.0; p.stamina.value = 1.0
	p.animal().energy = 0.4; p.animal().health = 1.0

## An animal standing still, d metres away, at an angle from where you look.
func _prey(species: String, d: float, turn := 0.0) -> Wildlife.Actor:
	var a := g.eco().add_animal(species)
	a.age = g.web.species[species].lifespan_days * 0.3
	var p := g.player
	var at := p.pos
	for i in 24:            # keep the way you look, unless a tree or the river stands there
		at = p.pos + p.fwd().rotated(Vector3.UP, turn) * d
		if _tree_test or (g.world.ground(at) > 0.1 and g.world.push_out(at, 0.35) == at and g.world.push_out((at + p.pos) * 0.5, 0.35) == (at + p.pos) * 0.5): break
		if turn == 0.0 and _free: p.yaw += TAU / 24
	var n := g.wildlife.add(g.eco(), a, at)
	if n != null:
		n.pos = Vector3(at.x, g.world.ground(at), at.z)
		n.brain.alarm = 0.0
	return n

func _pounce() -> void:
	var p := g.player
	p.cool = 0.0; p._feed = 0.0; p.stamina.value = 1.0; p.animal().energy = 0.4
	g.rng.seed = 3
	p.rest_special = 0.0
	p.special()
	for i in 40: g.step(0.03)

func _spot(good: Callable) -> Vector3:
	for i in 4000:
		var a := i * 2.4; var q := Vector3(cos(a), 0, sin(a)) * sqrt(i) * 3.0 + g.player.pos
		var h := g.world.ground(q)
		if good.call(h): return Vector3(q.x, h, q.z)
	return g.player.pos

class _Spy extends Progress:
	var k: Array; var f: Array; var h: Array
	func _init(kills: Array, fed: Array, held := []) -> void: k = kills; f = fed; h = held; super(1)
	func note(event: String, data: Dictionary) -> void:
		if event == "kill": k.append(data)
		if event == "held": h.append(data)
		super(event, data)
	func ate(data: Dictionary) -> void:
		f.append(data)
		super(data)
