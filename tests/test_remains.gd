extends RefCounted
## Who eats whom, where you can see it: remains draw scavengers, vultures come down from the sky,
## harpies hunt from the trees, and size decides how hard a catch is.
var g: Game

func _start(t, luck := 3) -> void:
	if g != null: g.free()
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 1, luck)
	g.progress = g.practise("ocelot")
	g.begin()
	g.wildlife.leave_all()
	g.wildlife.limit = 0
	g.wildlife.player.on = false

func run(t) -> void:
	_size(t)
	_ground(t)
	_vulture(t)
	_harpy(t)
	_border(t)
	_rot(t)
	_kill(t)
	g.free()

func _grown(e: Ecosystem, sp: String, energy := 0.4) -> Dictionary:
	var a := e.add_animal(sp)
	a.age = e.web.species[sp].lifespan_days * 0.3
	a.energy = energy
	a.kind = e.web.kinds_of(sp)[0].id
	a.size = 1.0
	return a

func _size(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var e := Ecosystem.new(web, 1)
	var ease := func(a: String, b: String) -> float: return e.size_ease(_grown(e, a), _grown(e, b))
	t.check(ease.call("ocelot", "rat") == 1.0, "a rat is no trouble for an ocelot")
	t.check(ease.call("otter", "anaconda") < 0.5, "an otter seldom masters an anaconda (%.2f)" % ease.call("otter", "anaconda"))
	t.check(ease.call("jaguar", "caiman") > 0.95, "a jaguar is built to kill a caiman")
	t.check(ease.call("jaguar", "tapir") < ease.call("jaguar", "peccary"), "a tapir is harder than a peccary")
	for x: Array in [["bees", "tayra"], ["hummingbird", "viper"], ["antbird", "margay"], ["hoatzin", "capuchin"]]:
		t.check(not web.link(x[1], x[0]).is_empty(), "%s: hunted by %s" % x)

## A flat dry place near you.
func _place(r: float) -> Vector3:
	for i in 200:
		var p := g.player.pos + Vector3(r, 0, 0).rotated(Vector3.UP, i * 0.7)
		p.y = g.world.ground(p)
		if p.y > 0.3 and g.world.push_out(p, 0.8).distance_to(p) < 0.01: return p
	return g.player.pos

func _dead(at: Vector3, kg := 12.0) -> Dictionary:
	g.wildlife.lay_dead({"species": "peccary", "kind": "pecari_tajacu", "kg": kg}, at, g.eco())
	return g.wildlife.carcasses[-1]

func _steps(seconds: float, until: Callable) -> bool:
	for i in int(seconds * 10.0):
		g.wildlife.hour = 12.0
		g.wildlife.step(0.1, g.player.pos, g.player.fwd())
		if until.call(): return true
	return false

func _ground(t) -> void:
	_start(t)
	var at := _place(14.0)
	var c := _dead(at)
	var e := g.eco()
	var n: Wildlife.Actor = g.wildlife.add(e, _grown(e, "tegu"), at + (g.player.pos - at).normalized() * 9.0)
	t.check(n != null, "a tegu stands near")
	if n == null: return
	var was: float = n.a.energy
	t.check(_steps(90.0, func() -> bool: return c.kg < 12.0), "a hungry tegu walks to remains and eats")
	t.check(n.a.energy > was and e.flow("tegu", "carrion") > 0.0, "it is fed, and the food web shows it")

func _vulture(t) -> void:
	_start(t)
	var at := _place(30.0)
	var c := _dead(at)
	var e := g.eco()
	var n: Wildlife.Actor = g.wildlife.add(e, _grown(e, "vulture"), at)
	t.check(n.pos.y > 20.0, "a vulture circles high")
	t.check(_steps(90.0, func() -> bool: return c.kg < 12.0), "it comes down to the remains and eats")
	t.check(n.pos.distance_to(c.pos) < 3.0 and not n.body.flying, "standing beside them (%.1f m)" % n.pos.distance_to(c.pos))
	g.wildlife.carcasses.clear()
	c.body.queue_free()
	t.check(_steps(60.0, func() -> bool: return n.pos.y > g.world.ground(n.pos) + 20.0 and n.body.flying), "then it rises again")
	# a big hunter at its kill is left alone
	_start(t)
	at = _place(30.0)
	c = _dead(at)
	e = g.eco()
	n = g.wildlife.add(e, _grown(e, "vulture"), at)
	g.wildlife.player.merge({"on": true, "pos": at, "mass": 60.0, "species": "jaguar"}, true)
	t.check(not _steps(40.0, func() -> bool: return n.pos.distance_to(at) < 5.0), "it waits while a jaguar guards the kill")

func _harpy(t) -> void:
	var caught := 0
	for k in 6:
		if caught > 0: break         # not every hunt succeeds, so each try begins somewhere else
		_start(t, 3 + k)
		var e := g.eco()
		var h: Wildlife.Actor = null
		var m: Wildlife.Actor = null
		for i in 30:
			var p := _place(12.0 + i * 2.0)
			if h == null: h = g.wildlife.add(e, _grown(e, "harpy", 0.2), p)
			if h != null and m == null: m = g.wildlife.add(e, _grown(e, "sloth"), h.pos)
			if m != null: break
		if h == null or m == null: continue
		if _steps(120.0, func() -> bool: return not e.animals.has(m.id)): caught += 1
	t.check(caught > 0, "a hungry harpy takes a sloth from the trees")

func _border(t) -> void:
	_start(t)
	var here := g.eco()
	var there: Ecosystem = null
	for r: Ecosystem in g.forest.regions.values(): if r != here: there = r; break
	var at := _place(14.0)
	var hunter: Wildlife.Actor = g.wildlife.add(here, _grown(here, "ocelot", 0.2), at)
	var prey: Wildlife.Actor = g.wildlife.add(there, _grown(there, "rat"), at + Vector3(0.3, 0, 0))
	for i in 40:
		if prey not in g.wildlife.actors: break
		hunter.other = prey
		hunter.a.health = 1.0
		g.wildlife._try_catch(hunter, 0.2)
	t.check(prey not in g.wildlife.actors and not there.animals.has(prey.id), "a hunter can catch across a region border")

## The forest cleans itself: a body is taken apart, bones stay a while, and nothing is lost.
func _rot(t) -> void:
	_start(t)
	var at := _place(14.0)
	var e := g.eco()
	e.pools["carrion"] += 12.0
	var c := _dead(at)
	var soil: float = e.soil
	var looks := {}
	_steps(20.0, func() -> bool: return false)
	t.check(c.decay != null and c.decay.flies.visible, "flies are there first")
	for i in 1500:
		_steps(0.5, func() -> bool: return c not in g.wildlife.carcasses)
		if c not in g.wildlife.carcasses: break
		if c.decay.crawl.visible: looks["beetles"] = true
		if c.decay.fungi.visible: looks["fungi"] = true
		if c.decay.bones.visible: looks["bones"] = true
		if not Wildlife.meat(c): looks["clean"] = c.age if not looks.has("clean") else looks.clean
	t.check(looks.has("beetles") and looks.has("fungi") and looks.has("bones"), "beetles, fungi and bones follow %s" % str(looks))
	t.check(looks.get("clean", 0.0) > 60.0 and looks.get("clean", 9999.0) < 600.0, "in minutes the flesh is gone (%.0f s)" % looks.get("clean", 0.0))
	t.check(c not in g.wildlife.carcasses, "and at last the bones too")
	t.check(e.soil > soil or is_equal_approx(e.soil, 1.6), "the soil is richer for it (%.4f to %.4f)" % [soil, e.soil])
	for id: String in ["flies", "beetles", "ants", "fungi"]: t.check(e.flow(id, "carrion") > 0.0, "the food web shows that %s ate of it" % id)

## An animal that kills leaves a body too, and comes back to it.
func _kill(t) -> void:
	_start(t)
	var e := g.eco()
	var at := _place(14.0)
	var cat: Wildlife.Actor = g.wildlife.add(e, _grown(e, "ocelot", 0.2), at)
	var prey: Wildlife.Actor = g.wildlife.add(e, _grown(e, "agouti"), at + Vector3(0.3, 0, 0))
	for i in 60:
		if prey not in g.wildlife.actors: break
		cat.other = prey
		cat.a.health = 1.0
		cat.feeding = 0.0
		g.wildlife._try_catch(cat, 0.2)
	t.check(prey not in g.wildlife.actors and g.wildlife.carcasses.size() == 1, "an ocelot kills an agouti, and the body lies there")
	if g.wildlife.carcasses.is_empty(): return
	t.check(cat.a.energy > 0.2 and e.flow("ocelot", "agouti") > 0.0, "it eats from it (%.2f), and the web shows what it ate" % cat.a.energy)
	t.check(g.wildlife.carcasses[0].kg > 0.0, "and something is left for others")
