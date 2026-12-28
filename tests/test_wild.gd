extends RefCounted
## Animals near you: herds that keep together and warn each other, visits to the water, and no
## animal that comes out of nothing in front of your eyes.
var g: Game

func _start(t, role: String, seed_ := 3) -> void:
	if g != null: g.free()
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 1, seed_)
	g.progress = g.practise(role)
	g.begin()

func run(t) -> void:
	_herd(t)
	_drinks(t)
	_no_pop(t)
	g.free()

func _herd(t) -> void:
	_start(t, "ocelot")
	var w := g.wildlife
	w.leave_all()
	w.limit = 0
	var e := g.eco()
	while e.population("peccary") < 8: e.add_animal("peccary")
	var one: Dictionary = e.animals[e._by_species.peccary[0]]
	var first := w.bring(e, one, g.player.pos + g.player.fwd() * -24.0)
	var herd := w.actors.filter(func(n: Wildlife.Actor) -> bool: return n.a.species == "peccary")
	t.check(first != null and herd.size() >= 4, "peccaries come as a herd (%d)" % herd.size())
	var ids := {}
	for n: Wildlife.Actor in herd: ids[n.id] = true
	t.check(ids.size() == herd.size() and herd.all(func(n: Wildlife.Actor) -> bool: return e.animals.has(n.id) and e.animals[n.id].held), "each of them is a real animal of the forest")
	w.player.on = false
	for i in 400:
		w.step(0.1, g.player.pos, g.player.fwd())
		for n: Wildlife.Actor in w.actors: n.brain.alarm = 0.0; n.a.energy = 0.9
	var mid := Vector3.ZERO
	for n: Wildlife.Actor in herd: mid += n.pos / herd.size()
	var far := 0.0
	for n: Wildlife.Actor in herd: far += n.pos.distance_to(mid) / herd.size()
	t.check(far < 12.0, "after 40 seconds they are still together (%.1f m)" % far)
	for n: Wildlife.Actor in herd: n.brain.state = AnimalBrain.CALM; n.brain.alarm = 0.0
	herd[0].brain.alarm = 1.0
	herd[0].brain._start_flee(Vector2.RIGHT)
	for i in 12: w.step(0.1, g.player.pos, g.player.fwd())
	var warned := herd.filter(func(n: Wildlife.Actor) -> bool: return n.brain.state != AnimalBrain.CALM).size()
	t.check(warned >= herd.size() - 1, "one that runs warns the others (%d of %d)" % [warned, herd.size()])

func _drinks(t) -> void:
	_start(t, "ocelot")
	var w := g.wildlife
	var drank := 0
	var fed := 0
	for i in 1800:
		g.player.animal().energy = 0.7; g.player.animal().health = 1.0; g.player.water = 1.0
		g.step(0.1)
		for n: Wildlife.Actor in w.actors:
			if n.deed == "drink" and n.feeding > 0.0 and g.world.ground(n.pos + Vector3(-sin(n.yaw), 0, -cos(n.yaw)) * (n.body.length + 1.2)) < 0.1: drank += 1
			if n.deed == "fruit" and n.feeding > 0.0: fed += 1
	t.check(drank > 0, "somebody drinks at the river (%d)" % drank)
	t.check(fed > 0, "somebody eats below a tree (%d)" % fed)

func _no_pop(t) -> void:
	for role: String in ["piranha", "ocelot"]:
		_start(t, role, 5)
		var known := {}
		var bad := []
		for n: Wildlife.Actor in g.wildlife.actors: known[n.id] = true
		for i in 1500:
			var p := g.player
			p.animal().energy = 0.7; p.animal().health = 1.0; p.water = 1.0
			p.yaw += 0.012
			p.input = {"forward": 1.0}
			g.step(0.1)
			for n: Wildlife.Actor in g.wildlife.actors:
				if known.has(n.id): continue
				known[n.id] = true
				var to := n.pos - p.camera.position
				if i > 10 and to.length() < 4.0 + n.body.length * 24.0 and to.normalized().dot(p.aim()) > 0.6 and g.world.clear_view(p.camera.position, n.pos + Vector3(0, n.body.length * 0.2, 0)): bad.append("%s %.0f m" % [n.a.species, to.length()])
		t.check(bad.is_empty(), "%s: of %d animals none appeared in plain view %s" % [role, known.size(), bad.slice(0, 6)])
