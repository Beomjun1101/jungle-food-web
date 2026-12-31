extends RefCounted
## The streamed forest shows the same species the ecosystem holds.
func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var land := Land.new(7)
	var forest := Forest.new(web, land, 7)
	var w := World.new()
	w.setup(land, web, 1, forest)
	var lib := w.library
	for g: String in ["grass", "leaves", "canopy", "treefruit", "fruit", "flowers", "waterplants", "fungi"]:
		for k: Dictionary in web.kinds_of(g): t.check(lib.looks.has(k.id), "%s has its own look" % k.name)
	_stem_links(t, lib)
	_basal_leaves(t, lib)
	var shapes := {}
	for k: Dictionary in web.kinds_of("grass"):
		var box: AABB = lib.looks[k.id].variants[0][0][0].get_aabb()
		shapes[str(box.size.snapped(Vector3.ONE * 0.001))] = true
	t.check(shapes.size() == web.kinds_of("grass").size(), "every grass species has its own shape")
	# one square of forest, twice
	var k := Vector2i(-2, 2)
	var a := w.compute(k, true, true)
	var b := w.compute(k, true, true)
	var species := {}
	var places := {}
	var total := 0
	for i in a.items.size():
		var it: Dictionary = a.items[i]
		if it.species != "": species[it.species] = true
		t.check(str(it.xf[0]) == str(b.items[i].xf[0]), "a place grows back the same: " + it.species) if i < 5 else null
		for x: Transform3D in it.xf:
			total += 1
			places[str(x)] = places.get(str(x), 0) + 1
	t.check(total > 500, "the forest floor is full of life: %d things" % total)
	t.check(species.size() >= 20, "many plant species in one small square: %d" % species.size())
	var twins := 0
	for p: String in places: if places[p] > 2: twins += 1  # trunk and crown share a place
	t.check(twins == 0, "nothing is an exact copy")
	var here: Dictionary = forest.region_at(Vector2(k) * World.CHUNK).living_kinds()
	for q in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(-1, 1)]: here.merge(forest.region_at(Vector2(k) * World.CHUNK + Vector2(q) * 200.0).living_kinds())
	for s: String in species: t.check(here.has(s), s + " really lives in this place")
	# floating rosettes follow the tide, rooted water plants meet the river bed
	var floating := 0
	for x in range(-8, 8): for z in range(-8, 8):
		if floating > 0: break
		var c := w.compute(Vector2i(x, z), true, true)
		for it: Dictionary in c.items:
			if it.species != "" and web.kinds[it.species].group == "waterplants":
				for f: Transform3D in it.xf:
					if it.species in ["cabomba_aquatica", "echinodorus_grisebachii"]:
						t.check(not it.has("floats") and is_equal_approx(f.origin.y, w.soil_in(c, f.origin.x, f.origin.z)), "the plant is rooted in the bed")
					else:
						floating += 1
						t.check(it.has("floats") and absf(f.origin.y) < 0.1, "water plants float")
	t.check(floating > 0, "there are water plants")
	# streaming
	w.focus(Vector3.ZERO, true)
	t.check(w.ready_around(Vector3.ZERO), "there is ground where the player starts")
	var n := w.chunk_count()
	w.focus(Vector3(900, 0, 0), true)
	t.check(w.chunk_count() <= n + 20, "land behind you is let go")
	var far := Vector3(5000, 0, -9000)
	var h := w.ground(far)
	var move := w.recentre(far)
	t.check(absf(w.ground(far + move) - h) < 0.01 and (far + move).length() < World.SHIFT, "very far away the ground is still the same place")
	w.free()

# Distant plants use fewer leaves but keep their links to the trunk. Check
# indexed triangles, since an unused vertex alone cannot hold up a leaf.
func _stem_links(t, library: PlantLibrary) -> void:
	for id: String in ["pachira_aquatica", "anthurium_clavigerum", "piper_aduncum", "duroia_hirsuta", "heliconia_bihai", "brugmansia_suaveolens"]:
		var look: Dictionary = library.looks[id]
		for i in look.far.size():
			var original := _stems(look.far[i][0][0])
			t.check(not original.is_empty(), id + " has supporting stalks")
			for tier: String in ["mid", "sparse"]:
				t.check(_stems(look[tier][i][0][0]) == original, "%s %d keeps its stalks in %s" % [id, i, tier])

func _stems(a: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in a[Mesh.ARRAY_INDEX]:
		if uv[i].x == TreeFactory.SUPPORT_U: result.append(vertices[i])
	return result

# Tiny animals see the bottom of every stalk. A leaf touching the ground only
# at the edge of its blade should still have a buried point of attachment.
func _basal_leaves(t, library: PlantLibrary) -> void:
	for id: String in ["goeppertia_lutea", "scleria_secans", "renealmia_alpinia", "adiantum_latifolium", "anthurium_ernestii"]:
		for variant: Array in library.looks[id].variants:
			var mesh: Mesh = variant[0][0]
			var a := mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var roots := {}
			for i in vertices.size():
				if vertices[i].y >= -0.001: continue
				if id == "anthurium_ernestii":
					# Every leaf midrib should reach soil at the common crown.
					if uv[i] == Vector2(20, 0) and Vector2(vertices[i].x, vertices[i].z).length() < 0.001: roots[vertices[i]] = true
				elif uv[i].x >= 17.0 and uv[i].x <= 18.0: roots[vertices[i]] = true
			t.check(roots.size() >= (13 if id == "anthurium_ernestii" else 1), id + " has a buried base at close range")
