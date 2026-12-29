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
	_small_moves(t)

## Ears turn to a sound and lie flat in fear; side fins lie against a fast fish and open to brake.
func _small_moves(t) -> void:
	var a := {"coat": 0.4, "size": 1.0, "boldness": 0.5}
	var c := AnimalBody.make("mazama_americana", a)
	t.root.add_child(c)
	var turned := func(e: String) -> float: return c.skeleton.get_bone_pose_rotation(c._i[e]).get_euler().y
	c.hark = 1.2                 # something on its left
	for i in 40: c.animate(0.05)
	t.check(turned.call("ear_l") > 0.8 and turned.call("ear_r") > 0.2 and turned.call("ear_r") < 0.7, "both ears turn to a sound on the left, the left one further (%.2f, %.2f)" % [turned.call("ear_l"), turned.call("ear_r")])
	c.hark = -1.2
	for i in 40: c.animate(0.05)
	t.check(turned.call("ear_r") < -0.8, "and to the right")
	c.fear = 1.0
	for i in 40: c.animate(0.05)
	t.check(c._press > 0.99 and absf(turned.call("ear_r")) < 0.1, "fear presses them back")
	c.free()
	var f := AnimalBody.make("pygocentrus_nattereri", a)
	t.root.add_child(f)
	var back := func() -> float: return (f.skeleton.get_bone_pose_rotation(f._i.wr1) * Vector3.RIGHT).z      # how far the tip of the right fin points to the tail
	f.speed = f.length * 4.0
	for i in 40: f.animate(0.05)
	var fast: float = back.call()
	f.speed = 0.0
	for i in 3: f.animate(0.05)
	t.check(fast > 0.6 and back.call() < fast - 0.3, "side fins lie back at speed (%.2f) and open to stop (%.2f)" % [fast, back.call()])
	f.free()
	# a swimming otter lays its legs back and drives itself with its tail
	var o := AnimalBody.make("pteronura_brasiliensis", a)
	t.root.add_child(o)
	o.speed = 0.0
	o.animate(0.05)
	var stood: Vector3 = o.skeleton.get_bone_global_pose(o._i.hr4).origin
	o.afloat = 1.0; o.speed = 1.5
	var swing := 0.0
	for i in 60:
		o.animate(0.05)
		swing = maxf(swing, absf(o.skeleton.get_bone_global_pose(o._tail[-1]).origin.x))
	var foot: Vector3 = o.skeleton.get_bone_global_pose(o._i.hr4).origin
	t.check(foot.z > stood.z + 0.05 and foot.y > stood.y and swing > 0.03, "a swimming otter trails its legs (%.2f back) and swings its tail (%.2f)" % [foot.z - stood.z, swing])
	o.free()
