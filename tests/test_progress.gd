extends RefCounted
## Rising in status: grow on varied food, finish three quests, choose the next animal.
func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	for r: String in Roles.ALL:
		var d: Dictionary = Roles.ALL[r]
		t.check(web.species.has(r) and web.kinds.has(d.kind) and web.kinds[d.kind].group == r, r + " is a real animal of the web")
		t.check(web.species[r].rank == d.rank, r + " has the rank the web gives it")
		t.check(d.quests.size() >= 3 or d.rank == 4, r + " has at least three quests to draw from")
		var texts := {}
		for q: Dictionary in d.quests: texts[q.id] = true
		t.check(texts.size() == d.quests.size(), r + ": no quest twice")
	t.check(Roles.of_rank(1) == ["frog", "piranha"] and Roles.of_rank(3) == ["ocelot", "caiman"], "ranks hold the animals of the design")

	var p := Progress.new(3)
	p.begin("frog")
	t.check(p.stage() == "growing" and p.quests.is_empty(), "a young animal has no quests yet")
	# A preview is a promise, even over a save, but never awards early progress.
	for r: String in Roles.ALL:
		var young := Progress.new(9)
		young.begin(r)
		var plan := young.goals().duplicate(true)
		var adult := Progress.new(11)
		adult.load_dict(JSON.parse_string(JSON.stringify(young.to_dict())))
		t.check(plan == adult.goals() and not adult.active(plan[0].id) and adult.quests.is_empty(), r + " keeps the inactive goals it saw at birth")
		var first := adult.food_left()
		adult.ate({"group": "a", "share": 0.16, "pref": 1.0})
		t.check(is_equal_approx(first - adult.food_left(), 0.16), r + " shows the ration left after a meal")
		adult.ate({"group": "a", "share": 0.16, "pref": 1.0})
		t.check(first - adult.food_left() < 0.32, r + " repeated meals count for less")
		adult.growth = 1.0
		adult.open_quests()
		t.check(adult.food_left() == 0.0 and adult.quests == plan and adult.upcoming.is_empty(), r + " opens exactly the goals it showed")
		young.load_dict({"role": r, "growth": 0.1, "upcoming": ["bad", "bad", "bad"]})
		t.check(young.goals().size() == plan.size() and not young.quest(young.goals()[0].id).is_empty(), r + " repairs old or broken plans")
	var luck := p._rng.state
	t.check(p.lot().is_empty() and p._rng.state == luck, "a second birth request leaves the next draw alone")
	# variety pays
	var same := Progress.new(3); same.begin("frog")
	for i in 8: same.ate({"group": "ants", "kind": "a", "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	for i in 8: p.ate({"group": ["ants", "mites", "beetles", "termites"][i % 4], "kind": "a", "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	t.check(p.growth > same.growth * 1.3, "varied food grows you faster (%.2f against %.2f)" % [p.growth, same.growth])
	t.check(p.growth < 0.8, "eight bites are not enough")
	for i in 60: p.ate({"group": ["ants", "mites", "beetles", "termites"][i % 4], "kind": "a", "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	t.check(p.growth == 1.0 and p.stage() == "quests" and p.quests.size() == 3, "full growth opens three quests")
	t.check(p.options().is_empty() and p.lot().is_empty(), "you cannot rise before the quests are done")

	# a big hunter does not grow up on snails
	var snack := Progress.new(1); snack.begin("caiman")
	var hunt := Progress.new(1); hunt.begin("caiman")
	snack.ate({"group": "snails", "kind": "a", "share": 0.15, "pref": 0.5, "class": "invertebrate", "small": true})
	hunt.ate({"group": "tapeti", "kind": "a", "share": 0.6, "pref": 0.5, "class": "mammal"})
	t.check(hunt.growth > snack.growth * 9.0, "one real catch is worth many snails (%.3f, %.3f)" % [hunt.growth, snack.growth])
	var small := Progress.new(1); small.begin("frog")
	small.ate({"group": "ants", "kind": "a", "share": 0.15, "pref": 1.0, "class": "invertebrate", "small": true})
	t.check(small.growth > 0.08, "but a frog lives on tiny things")

	# every quest of every animal can be finished, and only by its own deed
	for r: String in Roles.ALL:
		for q: Dictionary in Roles.ALL[r].quests:
			var x := Progress.new(1)
			x.begin(r)
			x.growth = 1.0
			x.quests = [{"id": q.id, "count": 0.0, "seen": [], "done": false}]
			x.note("nonsense", {})
			t.check(not x.quests[0].done, "%s/%s is not finished by nothing" % [r, q.id])
			for i in int(q.goal) + 1:
				var data: Dictionary = q.get("need", {}).duplicate()
				data["amount"] = 1.0
				if q.has("distinct"): data[q.distinct] = "x%d" % i
				x.note(q.on, data)
			t.check(x.quests[0].done, "%s/%s can be finished" % [r, q.id])
			t.check(q.text != "" and x.line(x.quests[0]) != "", "%s/%s has words" % [r, q.id])
	# the same food twice counts once
	var v := Progress.new(1); v.begin("frog"); v.growth = 1.0
	v.quests = [{"id": "insects", "count": 0.0, "seen": [], "done": false}]
	for i in 9: v.note("ate", {"group": "ants", "class": "invertebrate"})
	t.check(v.quests[0].count == 1.0, "nine ants are one kind of food")
	# a kill at the water in the dark counts for whichever of the two you still need
	var k := Progress.new(1); k.begin("ocelot"); k.growth = 1.0
	k.quests = [{"id": "places", "count": 0.0, "seen": [], "done": false}]
	k.note("kill", {"place": ["dark", "water"]}); k.note("kill", {"place": ["dark"]})
	t.check(k.quests[0].count == 1.0, "the same place twice counts once")
	k.note("kill", {"place": ["dark", "water"]})
	t.check(k.quests[0].seen == ["dark", "water"], "a second one at the water counts as the water")
	k.note("kill", {"place": ["land"]})
	t.check(k.quests[0].done, "and one on land by day finishes it")
	# a bite breaks a clean run of escapes
	var e := Progress.new(1); e.begin("tapeti"); e.growth = 1.0
	e.quests = [{"id": "chases", "count": 0.0, "seen": [], "done": false}]
	e.note("escaped", {}); e.note("escaped", {}); e.note("bitten", {}); e.note("escaped", {})
	t.check(e.quests[0].count == 1.0, "a bite breaks the run of escapes")

	# nights and days are counted only while you live them
	var n := Progress.new(1); n.begin("tapeti"); n.growth = 1.0
	n.quests = [{"id": "night", "count": 0.0, "seen": [], "done": false}]
	for i in 40: n.tick(0.2, true)
	n.tick(0.1, false)
	t.check(not n.quests[0].done, "part of a night is not a night")
	for i in 60: n.tick(0.2, true)
	t.check(n.quests[0].done, "a whole night counts")

	# rising and falling
	for q: Dictionary in p.quests: q.done = true
	t.check(p.stage() == "ready" and p.options() == ["tapeti"], "then you may rise to rank 2")
	p.rise("jaguar")
	t.check(p.role == "frog", "no skipping ranks")
	p.rise("tapeti")
	t.check(p.role == "tapeti" and p.growth == 0.0 and p.stage() == "growing" and p.best == 2, "you are a young tapeti")
	p.growth = 0.7
	t.check(p.died() == ["frog", "piranha"], "death takes you back to the lowest animals")
	var f := Progress.new(1)
	t.check(f.choices() == ["frog", "piranha"], "a newcomer begins at rank 1")
	f.load_dict(p.to_dict())
	t.check(f.fallen and f.choices() == ["frog", "piranha"] and f.options().is_empty(), "closing the game does not undo a death")
	p.begin("piranha")
	t.check(p.died() == ["frog", "piranha"], "at rank 1 you start again there")
	# legend
	var j := Progress.new(1); j.begin("jaguar"); j.growth = 1.0; j.open_quests()
	t.check(j.quests.size() == Roles.ALL.jaguar.quests.size(), "the jaguar must finish the whole legend path")
	for q: Dictionary in j.quests: q.done = true
	t.check(j.stage() == "legend" and j.options() == ["frog", "piranha"], "a legend may start again")
	j.rise("frog")
	t.check(j.legends == 1 and j.role == "frog", "the legend stays on your record")

	# chance decides what you rise to, among all of the next rank and nothing else
	for step: Array in [["frog", 2], ["tapeti", 3], ["ocelot", 4], ["caiman", 4]]:
		var drawn := {}
		for i in 60:
			var c := Progress.new(i); c.begin(step[0]); c.growth = 1.0; c.open_quests()
			for q: Dictionary in c.quests: q.done = true
			drawn[c.lot()] = true
		var all := drawn.keys(); all.sort()
		var want := Roles.of_rank(step[1]); want.sort()
		t.check(all == want, "%s rises by chance to any of rank %d: %s" % [step[0], step[1], str(all)])

	# practice wins and loses nothing
	var x := Progress.new(1); x.practice = true; x.begin("jaguar"); x.open_quests()
	for q: Dictionary in x.quests: q.done = true
	t.check(x.growth == 1.0 and x.options().is_empty() and x.legends == 0 and x.best == 0 and x.choices().size() == 6, "practice is only practice")

	# draws differ
	var draws := {}
	for i in 12:
		var d := Progress.new(i); d.begin("frog"); d.growth = 1.0; d.open_quests()
		draws[str(d.quests.map(func(q: Dictionary) -> String: return q.id))] = true
	t.check(draws.size() > 3, "different lives draw different quests")

	# saving
	p.begin("ocelot"); p.growth = 1.0; p.open_quests(); p.quests[0].count = 1.0
	var copy := Progress.new(9)
	copy.load_dict(p.to_dict())
	t.check(copy.role == "ocelot" and copy.growth == 1.0 and str(copy.quests) == str(p.quests), "your life is saved exactly")
	for bad: Variant in [{}, {"role": "dragon"}, {"role": 5}, {"role": "frog", "growth": NAN, "quests": 7}, {"role": "frog", "growth": 1.0, "quests": [{"id": "fly to the moon"}, 3]}, {"role": "tapeti", "growth": "x", "legends": -4, "best": 99}]:
		var b := Progress.new(1)
		b.load_dict(bad)
		t.check((b.role == "" or Roles.ALL.has(b.role)) and b.growth >= 0.0 and b.growth <= 1.0 and b.legends >= 0 and b.best <= 4, "damaged save is harmless: %s" % str(bad))
		b.note("ate", {"group": "ants", "class": "invertebrate"})
		if b.role != "": t.check(b.stage() != "", "and you can go on living")
