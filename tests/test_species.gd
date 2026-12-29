extends RefCounted
## The 411 real species inside the 86 feeding groups.
func one(e: Ecosystem, group: String, kind: String) -> Dictionary:
	var a := e.add_animal(group)
	a.kind = kind
	a.age = e.web.species[group].lifespan_days * 0.5
	return a

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	t.check(web.kinds.size() >= 300, "more than 300 species: %d" % web.kinds.size())
	for g: String in web.species:
		if web.species[g].kind != "dead": t.check(not web.kinds_of(g).is_empty(), g + " holds real species")
	var texts := {}
	for k: Dictionary in web.kinds.values():
		t.check(web.species.has(k.group), k.id + " belongs to a group in the web")
		t.check(k.difference.length() > 10 and not texts.has(k.difference), k.name + " has its own difference")
		texts[k.difference] = true
	t.check(web.kinds_of("grass").size() >= 8, "grasses are many species")
	# animals carry a species, and young are the species of their parent
	var e := Ecosystem.new(web, 3)
	for a: Dictionary in e.animals.values():
		if web.kinds.get(a.get("kind", ""), {}).get("group", "") != a.species: t.check(false, "%s has a real species" % a.species); break
	var mum := one(e, "macaw", "ara_macao")
	for i in 12: t.check(e.add_animal("macaw", false, mum).kind == "ara_macao", "a young scarlet macaw is a scarlet macaw")
	# differences are real, not only names
	var big := one(e, "armadillo", "priodontes_maximus"); var small := one(e, "armadillo", "cabassous_unicinctus")
	t.check(e.mass(big) > e.mass(small) * 4.0, "a giant armadillo is far heavier than its relative")
	var hunter := e.add_animal("ocelot", true)
	var poison := one(e, "frog", "dendrobates_tinctorius"); var mild := one(e, "frog", "allobates_femoralis")
	t.check(e.is_toxic(poison) and not e.is_toxic(mild), "only some small frogs are poisonous")
	hunter.energy = 0.3
	e.eat_animal(hunter.id, mild.id)
	t.check(hunter.health == 1.0, "the harmless frog does no harm")
	t.check(e.is_awake(one(e, "coati", "potos_flavus"), 23.0) and not e.is_awake(one(e, "coati", "nasua_nasua"), 23.0), "kinkajous are awake when coatis sleep")
	var tiny := one(e, "margay", "leopardus_wiedii")
	t.check(not e.can_eat(tiny.id, one(e, "agouti", "dasyprocta_leporina").id) or web.link("margay", "agouti").size() > 0, "links still decide who eats whom")
	var o := e.add_animal("ocelot")
	if not web.link("ocelot", "armadillo").is_empty():
		t.check(e.can_eat(o.id, small.id) and not e.can_eat(o.id, big.id), "a giant armadillo is too big for an ocelot")
	# places differ, and one place is always the same
	var h := {"forest": 1.0, "canopy": 1.0, "water": 0.4, "flooded": 0.4, "clearing": 0.2}
	var a1 := Ecosystem.new(web, 11, h); var a2 := Ecosystem.new(web, 11, h); var b := Ecosystem.new(web, 12, h)
	t.check(str(a1.mix) == str(a2.mix), "the same place keeps its species")
	t.check(str(a1.mix.canopy) != str(b.mix.canopy), "another place has another mix of trees")
	t.check(a1.living_kinds().size() > 120, "one place holds many species at once: %d" % a1.living_kinds().size())
	t.check(a1.mix.has("grass") and a1.mix.grass.size() >= 3, "several grasses grow side by side")
	var all := {}
	for i in 12: for k: String in Ecosystem.new(web, 100 + i, h).living_kinds(): all[k] = true
	t.check(all.size() > 330, "twelve places together show almost every species: %d" % all.size())
