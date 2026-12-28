extends RefCounted
## Who eats whom, where you can see it: remains draw scavengers, vultures come down from the sky,
## harpies hunt from the trees, and size decides how hard a catch is.
var g: Game

func _start(t) -> void:
	if g != null: g.free()
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 1, 3)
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
		if caught > 0: break         # not every hunt succeeds
		_start(t)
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
