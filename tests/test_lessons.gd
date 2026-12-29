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
		t.check(("drink" in ids) == (Roles.ALL[r].moves == "walk"), "%s: learns to drink only if it must" % r)
		t.check(l.steps.all(func(s: Dictionary) -> bool: return s.text.length() < 130 and s.text != ""), "%s: every lesson is short" % r)
		var needs_air := r in ["eel", "arapaima", "dolphin"]
		t.check(l.steps.any(func(row: Dictionary) -> bool: return row.text == "Swim up for air") == needs_air, r + ": surface lessons match breathing")
		var skill := Hud.skill(g)
		t.check(Icons.SHAPES.has(skill.icon) and skill.name == g.player.r.skill[0], r + ": Q has the right name and a drawable icon")
		if needs_air:
			g.player.air = 0.19
			t.check(Hud.effects(g).any(func(e: Dictionary) -> bool: return e.id == "air" and e.urgent and is_equal_approx(e.part, 0.19)), r + ": the low air warning shows the reserve")
			g.player.air = 1.0
		if r in ["agouti", "otter", "puma", "blackcaiman", "tayra", "rat", "paca", "catfish", "dolphin", "arapaima"]: _new_skill(t, l)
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

func _new_skill(t, l: Lessons) -> void:
	var p := g.player
	var who := p.role
	l.to("eat")
	t.check(l.current().key == ("Q" if who == "arapaima" else "E") and l.current().text == Lessons.EAT[who][0], "%s: the meal lesson uses the correct key and diet" % who)
	l.to("special")
	var s := Hud.skill(g)
	t.check(s.key == l.current().key and s.name == p.r.skill[0] and s.icon == p.r.special and Icons.SHAPES.has(s.icon), "%s: the lesson and skill icon agree" % who)
	if p.r.special in ["rush", "surge", "bound", "scurry"]:
		p.swimming = p.r.special in ["bound", "scurry"]
		t.check(Hud.skill(g).need != "", "%s: the HUD explains when the ground or water is wrong" % who)
		p.swimming = not p.swimming
		t.check(Hud.skill(g).need == "", "%s: the prompt clears in the right habitat" % who)
		p.cool = 0.2
		t.check(Hud.skill(g).busy, "%s: Q waits for the current strike to end" % who)
		p.cool = 0.0
	p.stamina.value = 1.0
	p.special()
	l.step(0.01)
	t.check(l.ticked() and Hud.skill(g).on and Hud.skill(g).ready < 0.01, "%s: Q completes the lesson and starts its cooldown" % who)
	if who in ["catfish", "dolphin"]:
		t.check(p.scan > 0.0 and Hud.skill(g).on, who + ": scan time appears during detection")
		p.scan = 0.0
		t.check(not Hud.skill(g).on and Hud.skill(g).ready < 1.0, who + ": scan ends before cooldown")
	if who in ["agouti", "tayra"]:
		var hud := Hud.new()
		hud.setup(g, load(Hud.FONT))
		var trail: Array = p.fruit_trail()
		hud._nearby.step(g, 0.01)
		var seen := hud._nearby.fruit
		t.check(seen.is_empty() == trail.is_empty() and seen.size() <= 4 and hud.map.fruit == seen, "the map and the screen point to the same fruit")
		for point: Vector3 in seen:
			t.check(trail.any(func(f: Dictionary) -> bool: return f.point == point), "each scent mark belongs to a real fruit")
		p.animal().energy = 1.0
		hud._nearby.step(g, 0.01)
		t.check(hud._nearby.food.is_empty() and hud._nearby.fruit.is_empty() == trail.is_empty(), who + ": can still smell fruit after a meal")
		p.sniff = 0.0
		hud._nearby.step(g, 0.01)
		t.check(hud.map.fruit.is_empty() and hud._nearby.fruit.is_empty(), "no fruit mark outlasts the skill")
		hud.free()
