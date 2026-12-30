extends RefCounted

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var f := Forest.new(web, Land.new(7), 7)
	var total := {}
	var species := {}
	var overlap := 0
	for x in range(-4, 4):
		for z in range(-4, 4):
			var e := f.region_at((Vector2(x,z) + Vector2.ONE * 0.5) * Forest.REGION)
			for a: Dictionary in e.animals.values():
				total[a.species] = total.get(a.species, 0) + 1
				species[a.kind] = true
			if e.population("puma") and e.population("jaguar"): overlap += 1
			if e.capacity.ants > 0:
				t.check(e.capacity.ants >= web.species.ants.capacity_kg * e._habitat.canopy * 1.7, "ant colonies have more forage capacity")
	t.check(species.size() == 190, "all individually tracked species remain in the sample")
	t.check(total.rat > 5500 and total.tapeti > 1800 and total.capybara > 1100, "small prey and herbivores are abundant")
	t.check(total.jaguar in range(28, 55) and total.puma in range(20, 48) and overlap < 18, "large cats have distinct territories")
	var started := {}
	for k: Vector2i in f.regions:
		var r: Ecosystem = f.regions[k]
		for id: int in r._by_species.jaguar: started[id] = k
	for i in 24: f._patrol()
	var moved := 0
	var count := 0
	for k: Vector2i in f.regions:
		for id: int in f.regions[k]._by_species.jaguar:
			count += 1
			if started.get(id) != k: moved += 1
	t.check(count == started.size() and moved > 0, "patrolling does not duplicate or lose wild cats")
	var restored := Forest.new(web, f.land, 7)
	restored.load_dict(f.to_dict())
	for k: Vector2i in f.regions:
		t.check(restored.regions[k]._by_species.jaguar == f.regions[k]._by_species.jaguar, "territories survive loading")
