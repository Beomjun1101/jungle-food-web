extends RefCounted
## The river moves, carries things along, and holds a food web of its own.
func run(t) -> void:
	_drift_meal(t)
	_tides(t)
	var g := Game.new()
	g.headless_setup(7)
	var land := g.land
	# the current follows the river: never against a bank, quick in the middle, still on land
	var wrong := 0
	var seen := 0
	var mid := Vector3.INF
	var best := 0.0
	for i in 6000:
		var x := cos(i * 2.4) * sqrt(i) * 5.0
		var z := sin(i * 2.4) * sqrt(i) * 5.0
		var f := land.flow(x, z)
		var h := land.height(x, z)
		if h > 0.4: t.check(f.length() < 0.3, "no river runs over dry land") if f.length() >= 0.3 else null
		if h > -0.4: continue
		seen += 1
		if f.length() > best: best = f.length(); mid = Vector3(x, h, z)
		# after some metres downstream you are still in the river
		var p := Vector2(x, z)
		for k in 20: p += land.flow(p.x, p.y).normalized() * 0.8
		if land.height(p.x, p.y) > 0.3: wrong += 1
	t.check(seen > 100 and wrong < seen * 0.03, "the current stays in its bed (%d of %d places led ashore)" % [wrong, seen])
	t.check(best > 0.5 and best < 1.3, "the middle runs at a walking pace (%.2f m/s)" % best)
	# it carries a swimmer, leaves and the dead
	var p := g.player
	mid = Vector3(mid.x - g.world.origin.x * World.SHIFT, 0, mid.z - g.world.origin.y * World.SHIFT)
	p.pos = mid
	g.world.focus(p.pos, true)
	for i in 10: g.step(0.03)
	t.check(p.swimming, "in the river you swim")
	var from := p.pos
	var way := g.world.river.at(p.pos)
	for i in 60: g.step(0.03)
	var went := Vector2(p.pos.x - from.x, p.pos.z - from.z)
	t.check(went.length() > 0.4 and went.normalized().dot(way.normalized()) > 0.7, "the current takes you along (%.1f m)" % went.length())
	t.check(g.world.river._all.filter(func(l: Dictionary) -> bool: return l.p != Vector3.INF).size() > 10, "leaves float on it")
	g.wildlife.lay_dead({"species": "piranha", "kind": "pygocentrus_nattereri", "kg": 0.8}, Vector3(p.pos.x, -0.05, p.pos.z), g.eco())
	var c: Dictionary = g.wildlife.carcasses[-1]
	from = c.pos
	for i in 60: g.step(0.05)
	t.check(c.pos.distance_to(from) > 0.4, "a dead fish floats away (%.1f m)" % c.pos.distance_to(from))
	var calm: float = g.world.river.force
	g.world.river.step(0.03, p.pos, {"wet": 1.0, "rain": 1.0})
	t.check(g.world.river.force > calm * 1.3, "rain makes it faster")
	# its own web
	var web := g.web
	for id: String in ["algae", "riverbed", "rivermicrobes", "plankton", "prawns", "aquatic", "snails", "smallfish"]:
		t.check(web.species.has(id) and not web.eaten_by(id).is_empty(), id + " is food for someone in the river")
	for id: String in ["piranha", "tambaqui", "catfish", "arapaima", "eel", "stingray", "turtle", "caiman", "otter", "dolphin", "kingfisher"]:
		var base := {}
		var todo := [id]
		while not todo.is_empty():
			var x: String = todo.pop_back()
			for l: Dictionary in web.eats(x): if not base.has(l.food): base[l.food] = true; todo.append(l.food)
		t.check(base.has("algae") and base.has("riverbed"), id + " lives, in the end, from algae and sunken leaves")
	var e := Ecosystem.new(web, 5)
	e.step_hours(24 * 20)
	for id: String in ["algae", "riverbed", "rivermicrobes", "plankton", "prawns", "smallfish"]:
		t.check(e.biomass(id) > 0.08 and e.biomass(id) < 1.2, "%s keeps going for 20 days (%.0f%%)" % [id, e.biomass(id) * 100.0])
	t.check(e.flow("prawns", "riverbed") > 0.0 and e.flow("smallfish", "algae") > 0.0, "and is eaten")
	_shoals(t, g)
	_dangers(t, g)
	g.free()

func _shoals(t, g: Game) -> void:
	var mix: Dictionary = g.eco().mix.smallfish
	for k: Dictionary in g.web.kinds_of("smallfish"):
		g.eco().mix.smallfish = {k.id: 1.0}
		g.shoals.forget()
		g.shoals.step(0.0)
		var length := AnimalBody.size_of(k.id)
		var correct := not g.shoals.all.is_empty()
		var nearest := INF
		for i in g.shoals.all.size():
			var f: Dictionary = g.shoals.all[i]
			if f.school.kind != k.id or absf(f.big / length - 1.0) > 0.101: correct = false
			for j in i:
				var other: Dictionary = g.shoals.all[j]
				if is_same(f.school, other.school):
					nearest = minf(nearest, f.p.distance_to(other.p))
		t.check(correct, "%s swims at the same scale as its playable body" % k.id)
		t.check(nearest > length * 0.6, "%s school leaves room for each body" % k.id)
	g.eco().mix.smallfish = mix
	g.shoals.forget()

func _dangers(t, g: Game) -> void:
	g.live_again()
	g.wildlife.leave_all()
	g.wildlife.limit = 0
	var p := g.player
	var hp: float = p.animal().health
	g.dangers.drop(p.pos)
	for i in 20: g.step(0.03)
	t.check(p.animal().health == hp, "a breaking branch cracks first")
	for i in 120: g.step(0.03)
	t.check(p.animal().health < hp - 0.1, "whoever stays under it is hit")
	p.animal().health = 1.0
	g.dangers.drop(p.pos)
	p.pos += Vector3(6, 0, 0)
	for i in 120: g.step(0.03)
	t.check(p.animal().health > 0.99, "whoever runs is not")
	var a := g.eco().add_animal("viper")
	a.age = 40.0
	g.eco().hold(a.id)
	var n := Wildlife.Actor.new()
	g.wildlife.enter(n, g.eco(), a, p.pos + Vector3(0.3, 0, 0), Wildlife.Life.GROUND)
	n.asleep = false; n.nap = 99.0
	for i in 12: n.asleep = false; g.step(0.03)
	t.check(p.animal().health < 0.95 and p.poison > 0.0, "a viper bites whoever steps on it (%.2f)" % p.animal().health)

## A hungry piranha holds on to a body that the river carries, and can finish its bite.
func _drift_meal(t) -> void:
	var g := Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 0, 3)
	g.progress = g.practise("piranha")
	g.begin()
	g.wildlife.leave_all()
	g.wildlife.limit = 0
	var p := g.player
	p.stamina.value = 1.0
	p.animal().energy = 0.3
	var best := p.pos
	for i in 600:
		var q := p.pos + Vector3(i * 0.3, 0, 0).rotated(Vector3.UP, i * 0.7)
		if g.world.ground(q) < -1.4 and g.world.river.at(q).length() > g.world.river.at(best).length(): best = q
	p.pos = Vector3(best.x, -0.3, best.z)
	var at := p.pos + p.fwd() * 0.5
	g.wildlife.lay_dead({"species": "catfish", "kind": g.web.kinds_of("catfish")[0].id, "kg": 2.0}, Vector3(at.x, 0.0, at.z), g.eco())
	var c: Dictionary = g.wildlife.carcasses[-1]
	p.input = {"eat": true}
	for i in 200: g.step(0.05)
	t.check(c.kg < 1.99 and p.animal().energy > 0.3, "a piranha eats a body that drifts in fast water (%.2f kg left, water %.2f m/s)" % [c.kg, g.world.river.at(p.pos).length()])
	g.free()

## The water rises and falls with the seasons and the rain, and everything on land keeps its place.
func _tides(t) -> void:
	var sky := Weather.new(3)
	var low := INF
	var high := -INF
	var quick := 0.0
	for i in 12 * 24 * 10:
		var was := sky.level()
		sky.step(0.1, fposmod(i * 0.1, 24.0))
		quick = maxf(quick, absf(sky.level() - was))
		low = minf(low, sky.level()); high = maxf(high, sky.level())
	t.check(low < -0.35 and high > 0.42 and high < 0.7 and quick < 0.01, "in a year the river falls to %.2f m and rises to %.2f m, never in a jump" % [low, high])
	var again := Weather.new(9)
	again.load_dict(sky.to_dict())
	t.check(is_equal_approx(again.level(), sky.level()), "a saved forest keeps its water")
	var g := Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 0, 3)
	g.progress = g.practise("ocelot")
	g.begin()
	g.forest.sky.day = 9.0; g.forest.sky.swell = 0.0
	g.step(0.02)
	var p := g.player
	var gap := p.pos.y - g.world.ground(p.pos)
	var dry := g.world.ground(p.pos)
	var perched := g.wildlife.actors.filter(func(n: Wildlife.Actor) -> bool: return n.life == Wildlife.Life.PERCH and n.goal == Vector3.INF)
	var seats := perched.map(func(n: Wildlife.Actor) -> float: return n.pos.y - g.world.ground(n.pos))
	g.forest.sky.day = 3.0
	g._water_moves()
	t.check(absf(g.world.ground(p.pos) - (dry - 0.84)) < 0.01 and absf(p.pos.y - g.world.ground(p.pos) - gap) < 0.01, "the water comes 84 cm nearer, and you still stand on the ground")
	var off := 0.0
	for i in perched.size(): off = maxf(off, absf(perched[i].pos.y - g.world.ground(perched[i].pos) - seats[i]))
	t.check(off < 0.01, "birds stay on their branches (%d of them)" % perched.size())
	for c: Dictionary in g.world._chunks.values():
		if c.near and c.float != null: t.check(absf(c.node.position.y + c.float.position.y) < 0.001, "water lilies float") if absf(c.node.position.y + c.float.position.y) >= 0.001 else null
	# the ecosystem feels it
	var e := g.eco()
	if e._habitat.water > 0.1:
		e.water_stands(0.6)
		var full: float = e.capacity["smallfish"]
		e.water_stands(-0.4)
		t.check(e.capacity["smallfish"] < full, "high water gives fish more room (%.0f and %.0f kg)" % [full, e.capacity["smallfish"]])
	# a fish in a drying creek is warned, and suffers when only a puddle is left
	g.progress = g.practise("piranha")
	g.live_again()
	p = g.player
	g.dangers.clear()
	g.forest.sky.day = 6.0
	p._shallow(0.1, -0.35)
	t.check(not g.dangers.warning().is_empty(), "when the water falls, a fish sees the danger icon in time")
	var well: float = p.animal().health
	p._shallow(1.0, -0.35)
	var still_well: float = p.animal().health
	p._shallow(1.0, -0.05)
	t.check(still_well == well and p.animal().health < well, "only a puddle harms it")
	# whoever swims at the top parts the water
	var otter := AnimalBody.make("pteronura_brasiliensis", {"size": 1.0, "coat": 0.2, "boldness": 0.5})
	var wet := p.pos
	for i in 900:
		var q := p.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 1.5
		if g.world.ground(q) < g.world.ground(wet): wet = q
	wet.y = -0.1
	var swift := g.world.river.at(wet) + Vector2(0, -2.0)
	t.check(not River.wake(g.world, wet, 0.0, swift, otter).is_empty(), "a swimming otter leaves a wake")
	t.check(River.wake(g.world, wet, 0.0, g.world.river.at(wet), otter).is_empty(), "one that drifts leaves none")
	t.check(River.wake(g.world, wet - Vector3(0, 2, 0), 0.0, swift, otter).is_empty(), "nor does one deep below")
	otter.free()
	g.free()
