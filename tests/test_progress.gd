extends RefCounted
## Grow, complete the promised quests, then draw a new animal at random.
const RANKS := [[], ["frog", "piranha", "rat"], ["agouti", "armadillo", "paca", "tapeti"],
	["catfish", "margay", "tayra", "tegu"], ["caiman", "eel", "ocelot", "otter"],
	["arapaima", "boa", "dolphin"], ["anaconda", "blackcaiman", "jaguar", "puma"]]
const KINDS := {
	"rat": "proechimys_cuvieri", "agouti": "dasyprocta_leporina", "paca": "cuniculus_paca", "armadillo": "dasypus_novemcinctus",
	"tegu": "tupinambis_teguixin", "tayra": "eira_barbara", "margay": "leopardus_wiedii", "catfish": "phractocephalus_hemioliopterus",
	"otter": "pteronura_brasiliensis", "eel": "electrophorus_voltai", "boa": "boa_constrictor", "arapaima": "arapaima_gigas",
	"dolphin": "inia_geoffrensis", "puma": "puma_concolor", "blackcaiman": "melanosuchus_niger", "anaconda": "eunectes_murinus"}

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	t.check(Roles.MAX_RANK == RANKS.size() - 1 and Roles.ALL.size() == 22, "six ranks hold 22 playable animals")
	var ranked := web.species.keys().filter(func(r: String) -> bool: return web.species[r].get("rank", 0) > 0)
	t.check(ranked.size() == Roles.ALL.size() and ranked.all(func(r: String) -> bool: return Roles.ALL.has(r)), "all ranked animals have a playable role")
	_legacy(t)
	_weights(t)
	for r: String in Roles.ALL:
		var d: Dictionary = Roles.ALL[r]
		t.check(web.species.has(r) and web.kinds.has(d.kind) and web.kinds[d.kind].group == r, r + " is a real animal of the web")
		t.check(web.species[r].rank == d.rank, r + " has the rank the web gives it")
		t.check(not d.quests.is_empty() and (d.quests.size() > Progress.DRAWN or d.rank == Roles.MAX_RANK), r + " has a complete set of quests")
		var texts := {}
		for q: Dictionary in d.quests: texts[q.id] = true
		t.check(texts.size() == d.quests.size(), r + ": no quest twice")
	for rank in range(1, RANKS.size()):
		var group := Roles.of_rank(rank)
		group.sort()
		t.check(group == RANKS[rank], "rank %d contains exactly the playable animals assigned to it" % rank)
	for r: String in KINDS:
		t.check(Roles.ALL.has(r) and Roles.ALL[r].kind == KINDS[r], r + " uses the intended species")

	var p := Progress.new(3)
	p.begin("frog")
	t.check(p.stage() == "growing" and p.quests.is_empty(), "a young animal has no quests yet")
	# A preview is a promise, even over a save, but never awards early progress.
	for r: String in Roles.ALL:
		var young := Progress.new(9)
		young.begin(r)
		var plan := young.goals().duplicate(true)
		if young.rank() < Roles.MAX_RANK: t.check(plan.size() == 1, r + " previews exactly one randomly drawn quest")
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
	var repeated := Progress.new(3); repeated.begin("frog")
	var distinct := Progress.new(3); distinct.begin("frog")
	var leaf := {"group": "ants", "kind": "atta_cephalotes", "share": 0.15, "pref": 1.0, "class": "invertebrate"}
	repeated.ate(leaf)
	repeated.ate(leaf)
	distinct.ate(leaf)
	leaf.kind = "atta_sexdens"
	leaf.same = true
	distinct.ate(leaf)
	t.check(distinct.foods == ["atta_cephalotes", "atta_sexdens"] and distinct.growth > repeated.growth, "two differently named leafcutters count for growth even in one patch")
	# variety pays
	var same := Progress.new(3); same.begin("frog")
	for i in 8: same.ate({"group": "ants", "kind": "a", "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	for i in 8: p.ate({"group": ["ants", "mites", "beetles", "termites"][i % 4], "kind": ["atta_cephalotes", "scheloribates", "gyretes", "nasutitermes"][i % 4], "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	t.check(p.growth > same.growth * 1.3, "varied food grows you faster (%.2f against %.2f)" % [p.growth, same.growth])
	t.check(p.growth < 0.8, "eight bites are not enough")
	for i in 60: p.ate({"group": ["ants", "mites", "beetles", "termites"][i % 4], "kind": ["atta_cephalotes", "scheloribates", "gyretes", "nasutitermes"][i % 4], "share": 0.15, "pref": 1.0, "class": "invertebrate"})
	t.check(p.growth == 1.0 and p.stage() == "quests" and p.quests.size() == 1, "full growth opens just one quest")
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
	for i in 9: v.note("ate", {"group": "ants", "kind": "atta_cephalotes", "class": "invertebrate"})
	t.check(v.quests[0].count == 1.0, "nine ants are one kind of food")
	var old := v.to_dict()
	old.quests[0].seen = ["ants"]
	var restored := Progress.new(7)
	restored.load_dict(old)
	restored.resolve_meals(["atta_cephalotes"], FoodWeb.load_file("res://data/food_web.json"))
	for ant: String in ["atta_cephalotes", "paraponera_clavata", "paraponera_clavata"]:
		restored.note("ate", {"group": "ants", "kind": ant, "class": "invertebrate"})
	t.check(restored.quests[0].count == 2.0, "old saves keep the first point and distinguish a second ant species")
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
	t.check(p.stage() == "ready" and p.options() == Roles.of_rank(2), "then you may rise to rank 2")
	p.rise("jaguar")
	t.check(p.role == "frog", "no skipping ranks")
	p.rise("tapeti")
	t.check(p.role == "tapeti" and p.growth == 0.0 and p.stage() == "growing" and p.best == 2, "you are a young tapeti")
	p.growth = 0.7
	t.check(p.died() == RANKS[1], "death takes you back to the lowest animals")
	var f := Progress.new(1)
	t.check(f.choices() == RANKS[1], "a newcomer begins at rank 1")
	f.load_dict(p.to_dict())
	t.check(f.fallen and f.choices() == RANKS[1] and f.options().is_empty(), "closing the game does not undo a death")
	p.begin("piranha")
	t.check(p.died() == RANKS[1], "at rank 1 you start again there")
	for role: String in Roles.ALL:
		_draws(t, role)
		if Roles.ALL[role].rank == Roles.MAX_RANK: _legend(t, role)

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
		t.check((b.role == "" or Roles.ALL.has(b.role)) and b.growth >= 0.0 and b.growth <= 1.0 and b.legends >= 0 and b.best <= Roles.MAX_RANK, "damaged save is harmless: %s" % str(bad))
		b.note("ate", {"group": "ants", "class": "invertebrate"})
		if b.role != "": t.check(b.stage() != "", "and you can go on living")

func _weights(t) -> void:
	for role: String in Roles.ALL:
		t.check(Progress.BIRTH_WEIGHT.has(role) and Progress.BIRTH_WEIGHT[role] >= 0.8 and Progress.BIRTH_WEIGHT[role] <= 1.2, role + " has a moderate positive weight")
	var one := Progress.new(779)
	var two := Progress.new(779)
	var same := true
	var births := {}
	for i in 6000:
		var role := one.lot()
		if two.lot() != role: same = false
		births[role] = births.get(role, 0) + 1
	t.check(same, "identical seeds give the same sequence of animals")
	t.check(abs(births.get("frog", 0) - 2400) < 150 and abs(births.get("rat", 0) - 1900) < 150 and abs(births.get("piranha", 0) - 1700) < 150, "the first draw slightly favours frogs while giving each animal a chance: %s" % str(births))

## The old four-rank game recorded the animal name for a life, but only a number for a past high.
func _legacy(t) -> void:
	for pair: Array in [[1, 1], [2, 2], [3, 4], [4, 6]]:
		var p := Progress.new(7)
		p.load_dict({"role": "frog", "best": pair[0], "fallen": true, "legends": 2})
		t.check(p.best == pair[1] and p.fallen and p.legends == 2 and p.choices() == RANKS[1], "the previous best %d moves to %d without reviving the player" % pair)
		var back := Progress.new(3)
		back.load_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
		t.check(back.best == p.best, "the old high rank is converted only once")
	var preview := Progress.new(5)
	preview.load_dict({"role": "frog", "growth": 0.4, "upcoming": ["night", "far", "insects"]})
	t.check(preview.goals().size() == 1 and preview.goals()[0].id == "night" and not preview.active("night"), "an old preview keeps its first quest inactive until adulthood")
	var earned := Progress.new(5)
	earned.load_dict({"role": "frog", "growth": 1.0, "quests": [{"id": "far", "count": 110}, {"id": "night", "count": 1}, {"id": "insects", "count": 2}]})
	t.check(earned.quests.size() == 1 and earned.quests[0].id == "night" and earned.stage() == "ready", "one completed task in an old save immediately earns the rise")
	var closest := Progress.new(6)
	closest.load_dict({"role": "frog", "growth": 1.0, "quests": [{"id": "far", "count": 40}, {"id": "insects", "count": 3}, {"id": "night", "count": 0}]})
	t.check(closest.quests.size() == 1 and closest.active("insects"), "three of four takes priority over forty of 120")
	var hunter := Progress.new(5)
	hunter.load_dict({"role": "ocelot", "growth": 1.0, "best": 3,
		"quests": [{"id": "unseen", "count": 2}, {"id": "keep", "count": 0}, {"id": "prey", "count": 3, "seen": ["a", "b", "c"]}]})
	t.check(hunter.rank() == 4 and hunter.stage() == "quests" and hunter.quests.size() == 1 and hunter.active("prey"), "the old ocelot keeps its most advanced hunt")
	hunter.note("kill", {"kind": "a"})
	t.check(hunter.quests[0].count == 3.0, "prey already hunted stays in the record")
	hunter.note("kill", {"kind": "d"})
	t.check(hunter.stage() == "ready" and hunter.lot() in RANKS[5], "completing the former third-rank hunt now offers rank five")
	var top := Progress.new(1)
	top.load_dict({"role": "jaguar", "growth": 1.0, "best": 4, "hours": 12.0,
		"quests": [{"id": "species", "count": 5}, {"id": "days", "count": 6}]})
	top.tick(12.0, false)
	t.check(top.rank() == Roles.MAX_RANK and top.stage() == "legend", "a former top predator finishes the last half-day as a legend")

## Every living animal can draw any member of its next rank, including a
## fresh start after a legend. Practice never changes the real record.
func _draws(t, role: String) -> void:
	var next_rank: int = Roles.ALL[role].rank % Roles.MAX_RANK + 1
	var drawn := {}
	for i in 60:
		var c := Progress.new(i)
		c.begin(role)
		c.growth = 1.0
		c.open_quests()
		for q: Dictionary in c.quests: q.done = true
		var next := c.lot()
		if not drawn.has(next):
			c.rise(next)
			t.check(c.role == next and c.rank() == next_rank and c.growth == 0.0 and c.stage() == "growing", "%s starts a young %s after the draw" % [role, next])
		drawn[next] = true
	var all := drawn.keys()
	all.sort()
	t.check(all == RANKS[next_rank], "%s draws from all of rank %d: %s" % [role, next_rank, str(all)])
	var x := Progress.new(1)
	x.practice = true
	x.begin(role)
	x.open_quests()
	for q: Dictionary in x.quests: q.done = true
	t.check(x.growth == 1.0 and x.options().is_empty() and x.legends == 0 and x.best == 0 and x.choices() == Roles.ALL.keys(), role + " can be practised without winning a rank")
	var dead := Progress.new(1)
	dead.begin(role)
	dead.died()
	var again := Progress.new(2)
	again.load_dict(dead.to_dict())
	t.check(again.fallen and again.choices() == RANKS[1] and again.lot() in RANKS[1], role + " starts again at the bottom after death and reload")

func _legend(t, role: String) -> void:
	var j := Progress.new(1)
	j.begin(role)
	j.growth = 1.0
	j.open_quests()
	t.check(j.quests.size() == Roles.ALL[role].quests.size(), role + " must finish its whole legend path")
	for i in 5: j.note("kill", {"kind": "prey%d" % i, "move": Roles.ALL[role].special})
	j.tick(6.5 * 24.0, false)
	var back := Progress.new(2)
	back.load_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	t.check(back.stage() == "quests" and back.active("days") and back.lot().is_empty(), role + " cannot start again before seven days")
	back.tick(12.0, false)
	t.check(back.stage() == "legend" and back.options() == RANKS[1], role + " finishes the last half day after reloading")
	var saved := back.to_dict()
	var next := back.lot()
	back.rise(next)
	t.check(back.legends == 1 and back.role in RANKS[1] and back.growth == 0.0 and back.best == Roles.MAX_RANK, role + " keeps the legend and starts young")
	saved.quests.pop_back()
	back.load_dict(saved)
	t.check(back.stage() == "quests" and back.quests.size() == j.quests.size() and not back.quests[-1].done, role + " must still complete any missing legend goal")
	if j.quests.size() > 1: t.check(back.quests[0].done, role + " keeps its other completed legend goals")
