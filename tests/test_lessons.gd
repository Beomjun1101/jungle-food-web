extends RefCounted
## The first minutes: every lesson ends because you did it, not because time passed.
var g: Game

func run(t) -> void:
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	for r: String in Roles.ALL:
		g.progress = g.practise(r)
		g.begin()
		g.wildlife.limit = 0
		g.wildlife.leave_all()
		var l := Lessons.new()
		l.begin(g, [])
		var ids: Array = l.steps.map(func(s: Dictionary) -> String: return s.id)
		t.check(["look", "move", "run", "jump", "special", "eat", "web", "die"].all(func(x: String) -> bool: return x in ids), "%s: learns to look, move, run, jump, use its skill, eat, read the web, and what death costs %s" % [r, ids])
		t.check(("drink" in ids) == (r in ["tapeti", "ocelot", "jaguar"]) , "%s: learns to drink only if it must" % r)
		t.check(l.steps.all(func(s: Dictionary) -> bool: return s.text.length() < 130 and s.text != ""), "%s: every lesson is short" % r)
	# doing it
	g.progress = g.practise("ocelot")
	g.begin()
	var p := g.player
	var l := Lessons.new()
	l.begin(g, [])
	t.check(l.current().id == "look", "first you look around")
	for i in 100: l.step(0.1)
	t.check(l.current().id == "look", "waiting is not enough")
	for i in 30:
		p.yaw += 0.06
		l.step(0.05)
	for i in 30: l.step(0.05)
	t.check(l.current().id == "move", "looking is (%s)" % l.current().id)
	for i in 120:
		p.input = {"forward": 1.0}
		g.step(0.03)
		l.step(0.03)
	t.check(l.current().id == "run", "walking is (%s)" % l.current().id)
	g.live_again()
	g.wildlife.leave_all()
	p.input = {}
	g.step(0.03)
	l.to("strike")
	p.stamina.value = 1.0
	p.cool = 0.0
	p.attack()
	for i in 50: g.step(0.03); l.step(0.03)
	t.check(l.current().id != "strike", "a strike counts, hit or not (%s)" % l.current().id)
	l.to("eat")
	g.meet("oryzomys_megacephalus" if g.web.kinds.has("oryzomys_megacephalus") else g.web.kinds_of("rat")[0].id, true)
	for i in 40: l.step(0.05)
	t.check(l.current().id != "eat", "a meal counts")
	l.to("web")
	l.opened_web = true
	for i in 40: l.step(0.05)
	t.check(l.current().get("id", "") != "web", "opening the food web counts")
	for i in 900: l.step(0.1)
	t.check(l.current().is_empty() and l.over, "the last ones end by themselves")
	# danger is more important than school
	l = Lessons.new()
	l.begin(g, [])
	p.animal().health = 0.2
	l.step(0.1)
	t.check(l.quiet, "a lesson steps aside when you are in danger")
	p.animal().health = 1.0
	# skipping, and no repeats
	l.skip()
	t.check(l.over and l.current().is_empty(), "you can skip them")
	l = Lessons.new()
	l.begin(g, ["frog"])
	t.check(l.steps.all(func(s: Dictionary) -> bool: return s.id not in ["look", "move", "web", "die"]), "your second animal teaches only what is new")
	l.begin(g, ["frog", "ocelot"])
	t.check(l.over, "an animal you know teaches nothing")
	g.free()
