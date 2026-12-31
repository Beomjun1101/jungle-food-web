extends RefCounted
## Nothing floats, nothing grows through something solid, and the forest stays as full as it was.
const ID := "trametes_versicolor"

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var land := Land.new(7)
	var w := World.new()
	w.setup(land, web, 1, Forest.new(web, land, 7))
	_shapes(t, w.library)
	var floating := 0; var brackets := 0; var hanging := 0; var climbers := 0; var worst := 0.0
	var clash := 0; var trees := 0; var inside := 0; var things := 0; var tilted := 0; var wood := 0
	var seen := {}; var twins := 0
	var runners := 0; var raised := 0
	var buried := 0; var wrong_host := 0; var crowded := 0
	var solid := []
	for x in range(-3, 3): for z in range(-3, 3):
		var k := Vector2i(x, z)
		var o := w.compute(k, true, true)
		var corner := Vector2(k) * World.CHUNK
		var stems := {}
		for s: Dictionary in o.solid: solid.append([corner + Vector2(s.at.x, s.at.z), s.foot, s.species])
		trees += o.solid.size()
		for it: Dictionary in o.items:
			var g: String = web.kinds[it.species].group if it.species != "" else "litter"
			for i in it.xf.size():
				var f: Transform3D = it.xf[i]
				things += 1
				var name := "%s %.4f %.4f %.4f" % [it.key, corner.x + f.origin.x, f.origin.y, corner.y + f.origin.z]
				if seen.has(name): twins += 1
				seen[name] = true
				var soil := w.soil_in(o, f.origin.x, f.origin.z)
				if it.on == "bark":
					if g == "leaves" and it.species not in World.CLIMBERS: wrong_host += 1
					# the foot of a thing on a tree must lie in the bark that is drawn
					var gap := _to_bark(w, o, f.origin)
					worst = maxf(worst, gap)
					if gap > 0.05: hanging += 1
					climbers += 1
					if it.species == ID: brackets += 1
				elif it.on == "log":
					if it.species == ID: brackets += 1
					var near_wood := INF
					# the side of a log is steep: look for the nearest wood in every direction
					for top: Dictionary in o.tops: for dx in range(-3, 4): for dz in range(-3, 4):
						var e := Vector2(dx, dz) * 0.02
						near_wood = minf(near_wood, Vector3(e.x, World.top_at(top, f.origin.x + e.x, f.origin.z + e.y) - f.origin.y, e.y).length())
					if near_wood > 0.06: floating += 1; print("      on wood: %s %.2f" % [name, near_wood])
				elif it.solid and it.on == "":
					var box: AABB = it.look.variants[it.vi][0][0].get_aabb()
					var bottom: Vector3 = f * Vector3(box.get_center().x, box.position.y, box.get_center().z)
					var deep := w.soil_in(o, bottom.x, bottom.z) - bottom.y      # its underside is in the soil, but it is not buried
					if deep < -0.02 or deep > 0.5 * box.size.y * f.basis.y.length() + 0.12: floating += 1; print("      floats: ", name, " soil ", soil)
				elif g != "waterplants" and absf(f.origin.y - soil) > 0.35 * maxf(it.size * f.basis.get_scale().y, 0.05) + 0.02: floating += 1; print("      floats: ", name, " ", f.origin.y - soil)
				if it.species in ["paspalum_repens", "paspalum_conjugatum", "axonopus_compressus"]:
					runners += 1
					if f.basis.y.normalized().dot(w.slope_in(o, f.origin.x, f.origin.z, 0.2)) < 0.999: raised += 1
				if it.on == "" and it.solid:
					wood += 1
					if f.basis.y.normalized().dot(w.slope_in(o, f.origin.x, f.origin.z, 1.2)) < 0.85: tilted += 1
				if it.on == "" and g in ["leaves", "flowers"]:
					var p := Vector2(f.origin.x, f.origin.z)
					# Catch neighbours just across a cell boundary as well.
					var key := Vector2i((p / 0.1).floor())
					for i2 in range(-1, 2): for j2 in range(-1, 2):
						var other: Variant = stems.get(key + Vector2i(i2, j2))
						if other != null and p.distance_to(other) < 0.10: crowded += 1
					stems[key] = p
					for tree: Dictionary in o.solid:
						if tree.palm or tree.small: continue
						var d := p - Vector2(tree.at.x, tree.at.z)
						if d.length() > tree.foot: continue
						var edge: Vector3 = w.bark_at(tree, d.angle(), maxf(0.0, f.origin.y - tree.at.y)).origin - tree.at
						if d.length() < Vector2(edge.x, edge.z).length(): buried += 1
				if it.on == "" and g in ["leaves", "flowers", "litter"]:
					for s: Dictionary in o.solid:
						if Vector2(f.origin.x - s.at.x, f.origin.z - s.at.z).length() < s.r * 0.8: inside += 1
	for i in solid.size(): for j in i:
		var d: float = (solid[i][0] as Vector2).distance_to(solid[j][0])
		if d < solid[i][1] + solid[j][1]: clash += 1
	t.check(floating == 0, "everything on the forest floor touches it: %d of %d float" % [floating, things])
	t.check(climbers > 30 and hanging == 0, "plants and fungi on trees touch the bark: %d of %d do not, worst %.2f m" % [hanging, climbers, worst])
	t.check(brackets > 0, "shelf fungi grow on trunks and logs: %d" % brackets)
	t.check(clash == 0, "no tree grows through another, also across borders: %d of %d" % [clash, trees])
	t.check(inside == 0, "no plant stands inside a trunk: %d" % inside)
	t.check(wrong_host == 0, "only climbing or nest forms attach to bark: %d misplaced" % wrong_host)
	t.check(buried == 0, "ground plants clear the buttresses at soil level: %d inside" % buried)
	t.check(crowded == 0, "leaf and flower stems keep separate bases: %d crowded" % crowded)
	t.check(wood > 40 and tilted == 0, "logs, roots and mounds lie along the ground: %d of %d do not" % [tilted, wood])
	t.check(twins == 0, "nothing is placed twice: %d" % twins)
	t.check(runners > 0 and raised == 0, "creeping grass follows the bank: %d of %d raised" % [raised, runners])
	t.check(trees >= 534 and things >= 26600, "the forest is as full as before (562 trees, 27256 things here): %d trees, %d things" % [trees, things])
	# a tree is the same tree near and far
	var near := w.compute(Vector2i(1, 1), true, true); var far := w.compute(Vector2i(1, 1), false, false)
	var same: bool = near.solid.size() == far.solid.size()
	if same: for i in near.solid.size(): if near.solid[i].at.distance_to(far.solid[i].at) > 0.01 or near.solid[i].species != far.solid[i].species: same = false
	t.check(same, "trees keep their place and kind when you come nearer")
	_floor_details(t, w)
	w.free()

func _floor_details(t, w: World) -> void:
	var g := Game.new()
	g.world = w
	g.add_child(g.trails)
	g.add_child(g.dangers)
	var close := CloseLife.new()
	close.setup(g)
	var leaf := close._leaves.multimesh.mesh.surface_get_arrays(0)
	var ends := 0.0
	var up := 1.0
	for i in leaf[Mesh.ARRAY_VERTEX].size():
		var v: Vector3 = leaf[Mesh.ARRAY_VERTEX][i]
		if absf(v.z) >= 0.499: ends = maxf(ends, absf(v.y))
		up = minf(up, leaf[Mesh.ARRAY_NORMAL][i].y)
	t.check(ends < 0.002 and up > 0.0, "both tips of a fallen leaf touch the soil without a vertical fold")
	var pebble := close._crumbs.multimesh.mesh
	var twig := close._twigs.multimesh.mesh
	t.check(pebble.get_aabb().position.y < 0.0 and pebble.get_aabb().end.y < 0.40, "grit sits low in the soil")
	t.check(leaf[Mesh.ARRAY_INDEX].size() <= 80 * 3 and twig.get_faces().size() <= 90 * 3 and pebble.get_faces().size() <= 56 * 3, "ground details fit their original triangle budgets")
	close.free()
	g.free()

func _to_bark(w: World, o: Dictionary, p: Vector3) -> float:
	var best := INF
	for s: Dictionary in o.solid:
		var h: float = p.y - s.at.y
		if s.palm: continue
		if Vector2(s.at.x - p.x, s.at.z - p.z).length() > 6.0: continue
		for fine: int in [48, 900]:      # look closely only where the first look finds a gap
			if fine == 900 and best < 0.03: break
			for up: float in [0.0] if fine == 48 else [-0.12, -0.06, 0.0, 0.06, 0.12]:      # trees lean a little
				for i in fine: best = minf(best, w.bark_at(s, TAU * i / fine, maxf(h + up, 0.0)).origin.distance_to(p))
	return best

## A shelf fungus is one body against the wood: every piece reaches back to it.
func _shapes(t, lib: PlantLibrary) -> void:
	for id: String in [ID, "pleurotus_djamor"]:
		var loose := 0
		for v: Array in lib.looks[id].variants:
			var a: Array = (v[0][0] as Mesh).surface_get_arrays(0)
			for piece: AABB in _pieces(a[Mesh.ARRAY_VERTEX]): if piece.position.z > 0.0005: loose += 1
		t.check(loose == 0, "%s has no part hanging free of the wood: %d" % [id, loose])
	for id: String in ["leucocoprinus_birnbaumii", "mycena_lacrimans", "ramaria_cyanocephala"]:
		var loose := 0
		for v: Array in lib.looks[id].variants:
			for piece: AABB in _pieces((v[0][0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]): if piece.position.y > -0.001: loose += 1
		t.check(loose == 0, "%s stands on stems that enter the ground: %d do not" % [id, loose])

	# the net of the veiled lady hangs from its cap, so there every piece must touch one that stands
	var free := 0
	for v: Array in lib.looks["phallus_indusiatus"].variants:
		var left := _pieces((v[0][0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		var held := left.filter(func(b: AABB) -> bool: return b.position.y < -0.001)
		left = left.filter(func(b: AABB) -> bool: return b.position.y >= -0.001)
		var more := true
		while more and not left.is_empty():
			more = false
			for b: AABB in left.duplicate():
				if held.any(func(h: AABB) -> bool: return h.grow(0.0006).intersects(b)): held.append(b); left.erase(b); more = true
		free += left.size()
	t.check(free == 0, "phallus_indusiatus hangs together from stem to net: %d parts loose" % free)

func _pieces(v: PackedVector3Array) -> Array:
	var parent := {}
	var root := func(k: Vector3i) -> Vector3i:
		while parent[k] != k: k = parent[k]
		return k
	for i in range(0, v.size(), 3):
		var first := Vector3i.ZERO
		for j in 3:
			var k := Vector3i((v[i + j] * 20000.0).round())
			if not parent.has(k): parent[k] = k
			if j == 0: first = root.call(k)
			else: parent[root.call(k)] = first
	var box := {}
	for p in v:
		var r: Vector3i = root.call(Vector3i((p * 20000.0).round()))
		box[r] = box[r].expand(p) if box.has(r) else AABB(p, Vector3.ZERO)
	return box.values()
