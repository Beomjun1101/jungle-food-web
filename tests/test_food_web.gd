extends RefCounted
func ids(links: Array) -> Array: return links.map(func(l): return l.food)

func run(t) -> void:
	var w := FoodWeb.load_file("res://data/food_web.json")
	t.check(w.errors().is_empty(), "data is valid: %s" % [w.errors()])
	t.check(w.species.size() >= 75, "a crowded web")
	var frog := ids(w.eats("frog"))
	t.check("ants" in frog and "mites" in frog, "dart frog eats ants and mites")
	for id in frog: t.check(w.species[id].kind == "invertebrate", "dart frog eats only invertebrates, not " + id)
	for id in ids(w.eats("tapeti")): t.check(w.species[id].kind == "producer", "tapeti eats only plants, not " + id)
	for hunter in ["ocelot", "caiman", "jaguar", "boa"]:
		for id in ids(w.eats(hunter)): t.check(w.species[id].kind != "producer", "%s does not eat %s" % [hunter, id])
	var pir := ids(w.eats("piranha"))
	t.check("waterplants" in pir and "smallfish" in pir, "piranha is an omnivore")
	var both := 0
	for id in w.species:
		if w.species[id].kind == "animal" and not w.eaten_by(id).is_empty():
			if ids(w.eats(id)).any(func(f): return w.species[f].kind in ["animal", "invertebrate", "fish"]): both += 1
	t.check(both >= 20, "many animals are both hunter and hunted (%d)" % both)
	t.check("piranha" in ids(w.eats("caiman")) and "caiman" in pir, "caiman and piranha eat each other: a web, not a chain")
	t.check(w.trophic_level("grass") == 1.0, "plants are level 1")
	t.check(w.trophic_level("tapeti") == 2.0, "tapeti is level 2")
	t.check(w.trophic_level("jaguar") > w.trophic_level("tapeti") + 0.8, "jaguar is above tapeti")
	var fishing := w.link("bat", "smallfish")
	t.check(w.takes("noctilio_leporinus", fishing) and not w.takes("artibeus_jamaicensis", fishing), "the bulldog bat fishes, a fruit bat does not")
	var e := Ecosystem.new(w, 1)
	var bat := e.add_animal("bat")
	bat.energy = 0.3
	bat.kind = "artibeus_jamaicensis"
	t.check(not e.eat_pool(bat.id, "smallfish"), "and the rules of the forest agree")
	bat.kind = "noctilio_leporinus"
	t.check(e.eat_pool(bat.id, "smallfish"), "for both of them")
	var bad := FoodWeb.new()
	bad.species = {"x": {"id": "x", "kind": "animal", "eats": [{"food": "ghost", "pref": 1.0}]}}
	t.check(not bad.errors().is_empty(), "a missing food is reported")
