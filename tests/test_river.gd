extends RefCounted
## The river moves, carries things along, and holds a food web of its own.
func run(t) -> void:
	_drift_meal(t)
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
	_dangers(t, g)
	g.free()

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
