extends RefCounted
## Every larger species has a body that moves without breaking.
func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var coats := AnimalBody.coats()
	var looks := {}
	for k: Dictionary in web.kinds.values():
		if web.species[k.group].kind == "animal":
			t.check(coats.has(k.id), k.name + " has a body and coat")
			var c: Dictionary = coats.get(k.id, {}).duplicate()
			t.check(not looks.has(str(c)), k.name + " looks like no other species")
			looks[str(c)] = true
	var done := {}
	for id: String in coats:
		if done.has(coats[id].shape): continue
		done[coats[id].shape] = true
		var b := AnimalBody.make(id, {"size": 1.0, "coat": 0.3, "boldness": 0.5})
		t.root.add_child(b)
		for mood: Dictionary in [{}, {"speed": b.length}, {"speed": b.length * 7.0, "turn": 1.0}, {"flying": true, "speed": 5.0}, {"crouch": 1.0, "feed": 1.0}, {"reach": 1.0, "air": 1.0}, {"dead": 0.1}]:
			for key: String in mood: b.set(key, mood[key])
			for i in 9: b.animate(0.07)
			var fine := true
			var far := 0.0
			for i in b.skeleton.get_bone_count():
				var x := b.skeleton.get_bone_global_pose(i)
				fine = fine and x.is_finite()
				far = maxf(far, x.origin.length())
			t.check(fine and far < AnimalBody._shapes[b.shape].length * 2.2, "%s keeps its shape when %s" % [b.shape, mood])
			for key: String in mood: b.set(key, {"flying": false}.get(key, 0.0))
		b.free()
	# feet really stand on the ground
	var cat := AnimalBody.make("leopardus_pardalis", {"coat": 0.1})
	t.root.add_child(cat)
	cat.speed = 0.9
	var lowest := INF
	for i in 60:
		cat.animate(0.03)
		for n: String in ["fr4", "fl4", "hr4", "hl4"]: lowest = minf(lowest, cat.skeleton.get_bone_global_pose(cat._i[n]).origin.y)
	t.check(lowest > 0.0 and lowest < 0.05, "a walking cat's paws touch the ground, not below it (%.3f)" % lowest)
	t.check(cat.length > 0.9 and cat.length < 1.4, "an ocelot is about a metre long with its tail (%.2f)" % cat.length)
	cat.free()
