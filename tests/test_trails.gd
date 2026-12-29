extends RefCounted
## Scent trails for the jaguar, and steps you can hear.
var g: Game

func run(t) -> void:
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	g.progress = g.practise("jaguar")
	g.begin()
	g.wildlife.limit = 0
	g.wildlife.leave_all()
	# the deer needs dry ground: ahead for its walk, and behind for where it came from
	for i in 400:
		var p := g.player.pos + Vector3(i * 0.5, 0, 0).rotated(Vector3.UP, i * 0.7)
		var dry := true
		for x in range(-28, 34, 3): for z in range(-28, 29, 4): if g.world.ground(p + Vector3(x, 0, z)) < 0.1: dry = false
		if dry:
			g.player.pos = Vector3(p.x, g.world.ground(p), p.z)
			break
	var tr: Trails = g.trails
	tr.forget()
	var n := _put("deer", 9.0)
	var from := n.pos
	for i in 200:
		n.pos += Vector3(0.05, 0, 0)
		n.pos.y = g.world.ground(n.pos)
		n.vel = Vector3(1.6, 0, 0)
		tr.step(0.03)
	t.check(tr.marks.size() >= 8 and tr.marks.size() < 40, "a walking deer leaves a trail (%d marks in 10 m)" % tr.marks.size())
	var m: Dictionary = tr.marks[-1]
	t.check(m.species == "deer" and absf(angle_difference(m.yaw, atan2(-1.0, 0.0))) < 0.2, "the trail tells who walked, and which way")
	t.check(tr.strength(m) > tr.strength(tr.marks[0]), "fresh marks smell stronger than old ones")
	n.bleed = 5.0
	for i in 60:
		n.pos += Vector3(0.05, 0, 0)
		tr.step(0.03)
	t.check(tr.marks[-1].blood, "a wounded animal leaves blood")
	var near := tr.near(from, 3.0)
	t.check(not near.is_empty() and near.species == "deer", "you can read the trail at your feet")
	t.check(tr.words(near).to_lower().contains(n.kind.name.to_lower()), "and say whose it is: %s" % tr.words(near))
	var before: int = tr.marks.size()
	for i in 40: tr.step(5.0)
	t.check(tr.marks.is_empty() or tr.marks.size() < before, "old trails fade away")
	# an animal that arrives has come from somewhere
	tr.forget()
	g.wildlife.leave_all()
	n = _put("peccary", 12.0)
	tr.step(0.03)
	t.check(tr.marks.size() >= 6, "an animal you have not seen yet already has a trail behind it (%d)" % tr.marks.size())
	var smell: Array = tr.marks.map(func(x: Dictionary) -> float: return tr.strength(x))
	t.check(smell.max() - smell.min() > 0.15, "older at its beginning")
	# only the cat that smells sees them
	tr.show_for(g.player)
	t.check(tr.visible, "a jaguar sees trails")
	g.progress = g.practise("ocelot"); g.begin()
	tr.show_for(g.player)
	t.check(not tr.visible, "an ocelot does not")
	# many animals, no endless list
	for i in 3000: tr.leave("deer", Vector3(i * 0.01, 0, 0), 0.0, false, 0.0)
	t.check(tr.marks.size() <= Trails.MOST, "the list has an end")
	# steps
	g.wildlife.leave_all()
	n = _put("jaguar", 8.0)
	n.vel = Vector3(4, 0, 0)
	var loud := Soundscape.step_level(n, g.player)
	n.vel = Vector3(0.4, 0, 0)
	t.check(loud > Soundscape.step_level(n, g.player) and loud > -40.0, "a running hunter is louder than a stalking one")
	n.pos += Vector3(60, 0, 0)
	n.vel = Vector3(4, 0, 0)
	t.check(Soundscape.step_level(n, g.player) <= -60.0, "steps far away are not heard")
	# bites, misses and meals are heard
	var s := Soundscape.new()
	g.add_child(s)
	s.setup(g)
	n = g.wildlife.actors[0]
	g.player.struck.emit("miss", null)
	t.check(s.heard == "snap", "teeth that close on air are heard (%s)" % s.heard)
	g.player.struck.emit("hit", n)
	t.check(s.heard == "bite", "a bite is heard (%s)" % s.heard)
	s.heard = ""
	g.wildlife.happened.emit("attacked", {"by": n, "force": 0.0})
	t.check(s.heard == "bitten", "you hear it when you are bitten (%s)" % s.heard)
	g.player._feed = 2.0
	g.player._sip = false
	s.step(0.05)
	t.check(s.heard == "eat", "eating is heard (%s)" % s.heard)
	g.player._feed = 0.0
	s.step(0.05)
	g.player._feed = 1.8
	g.player._sip = true
	s.step(0.05)
	t.check(s.heard == "drink", "drinking is heard (%s)" % s.heard)
	g.free()

func _put(sp: String, d: float) -> Wildlife.Actor:
	var a := g.eco().add_animal(sp)
	a.age = g.web.species[sp].lifespan_days * 0.4
	var n := Wildlife.Actor.new()
	var at := g.player.pos + g.player.fwd() * d
	g.eco().hold(a.id)
	g.wildlife.enter(n, g.eco(), a, Vector3(at.x, g.world.ground(at), at.z), Wildlife.Life.GROUND)
	return n
