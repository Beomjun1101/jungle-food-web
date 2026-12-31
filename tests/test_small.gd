extends RefCounted
## Small life: schools of fish, and a body for every species that has no skeleton.
var g: Game
var _tree: SceneTree

func run(t) -> void:
	_tree = t
	_shoals(t)
	_small(t)
	_wings(t)
	_trail_models(t)
	_moss(t)
	_reactions(t)
	g.free()

func _start(role: String) -> void:
	if g == null:
		g = Game.new()
		_tree.root.add_child(g)
		g.set_process(false)
		g.headless_setup(7)
	g.progress = g.practise(role)
	g.begin()
	g.wildlife.leave_all()
	g.step(0.02)

func _shoals(t) -> void:
	_start("piranha")
	var p := g.player
	for i in 90: g.shoals.step(0.05)
	t.check(g.shoals.all.size() >= 9, "small fish swim near you (%d)" % g.shoals.all.size())
	var dry := g.shoals.all.filter(func(f: Dictionary) -> bool: return f.p.y > 0.0 or g.world.ground(f.p) > f.p.y + 0.02)
	t.check(dry.is_empty(), "all of them in the water (%d are not)" % dry.size())
	var most := 0.0
	for i in 60:
		var was := g.shoals.all.map(func(f: Dictionary) -> Vector3: return f.p)
		g.shoals.step(1.0 / 60.0)
		if was.size() == g.shoals.all.size(): for k in was.size(): most = maxf(most, was[k].distance_to(g.shoals.all[k].p))
	t.check(most < 0.08, "they swim without jumps (%.3f m in one picture)" % most)
	var got := 0
	var before: float = g.eco().pools.smallfish
	var fish: Dictionary = g.shoals.all[0]
	var luck := g.rng.state
	p.animal().energy = 1.0
	for i in 8: p._snatch(fish)
	t.check(fish in g.shoals.all and g.eco().pools.smallfish == before, "a full stomach leaves the fish alive")
	g.eco().pools.smallfish = 0.0
	p.animal().energy = 0.4
	for i in 8: p._snatch(fish)
	t.check(fish in g.shoals.all and p.animal().energy == 0.4, "a failed meal leaves the fish in its school")
	g.eco().pools.smallfish = before
	g.rng.state = luck
	for i in 30:
		if g.shoals.all.is_empty(): g.shoals.step(0.5)
		p.animal().energy = 0.4
		var n := g.shoals.all.size()
		p._snatch(g.shoals.all[0])
		if g.shoals.all.size() < n: got += 1
	t.check(got > 5, "you can catch them (%d of 30)" % got)
	t.check(g.eco().pools.smallfish < before, "and the river has fewer afterwards")

## Every species that the guide names has a body, and those that live here can be met.
func _small(t) -> void:
	var lib := PlantLibrary.of(g.web, 7)
	var none := []
	for k: Dictionary in g.web.kinds.values(): if not (AnimalBody.coats().has(k.id) or lib.looks.has(k.id) or TinyShapes.has(k.id)): none.append(k.id)
	t.check(none.is_empty(), "each of the %d species has a model %s" % [g.web.kinds.size(), none.slice(0, 5)])
	var bad := []
	for id: String in TinyShapes.KINDS:
		var box := TinyShapes.of(id, true).get_aabb()
		if not g.web.kinds.has(id) or box.size.length() < 0.5 or box.position.y < -0.12: bad.append(id)
	t.check(bad.is_empty(), "small animals are whole and stand on their feet %s" % [bad])
	var met := {}
	for role: String in ["tapeti", "piranha"]:
		_start(role)
		for i in 5:
			g.smalls._wait = 0.0
			g.smalls._census()
			g.smalls.step(0.05)
			for b: Dictionary in g.smalls.all:
				met[b.place] = met.get(b.place, 0) + 1
				var h := g.world.ground(b.p)
				if b.place == "soil" and absf(b.p.y - h) > 0.13 or b.place in ["bed", "drift"] and (b.p.y > 0.0 or b.p.y < h - 0.13): bad.append([b.kind, b.p.y, h])
			g.player.pos += Vector3(2.5, 0, 0)
			g.world.focus(g.player.pos, true)
	t.check(met.size() >= 5, "they live in every place %s" % [met])
	t.check(bad.is_empty(), "and none hangs or is buried %s" % [bad.slice(0, 4)])
	_start("piranha")
	var got := 0
	for i in 12:
		g.player.animal().energy = 0.4
		g.smalls._places.clear(); g.smalls._wait = 0.0; g.smalls.step(0.05)
		var b := g.smalls.within(g.player.pos, g.player.fwd(), 6.0, PI)
		if b.is_empty(): g.player.pos += Vector3(1.5, 0, 0); continue
		var pool: float = g.eco().pools[b.group]
		if g.player._swallow_small(b) and b not in g.smalls.all and g.eco().pools[b.group] < pool: got += 1
	t.check(got > 0, "a fish eats the very animal it bites, and the river has fewer (%d)" % got)
	g.journal.clear()
	g.meet_in_water()
	t.check(g.journal.size() == 1 and TinyShapes.place_of(g.journal.keys()[0]) == "lens", "the unseen life of the river is met with the water")

## A folded triangle would swap the markings on the two sides of the wing.
func _wings(t) -> void:
	var bad := []
	for id: String in TinyShapes.KINDS:
		if TinyShapes.KINDS[id][0] != "butterfly": continue
		var a := TinyShapes.of(id).surface_get_arrays(0)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var parts := {}
		for i in range(0, pos.size(), 3):
			parts[roundi(uv[i].x / 2.0)] = true
			if uv[i].x < 0.5: continue
			var face := (pos[i + 2] - pos[i]).cross(pos[i + 1] - pos[i])
			if face.dot(normals[i]) <= 0.0:
				bad.append(id)
				break
		if parts.size() != 3: bad.append(id)
	t.check(bad.is_empty(), "body and both pairs of wings are distinct, with consistent upper surfaces %s" % [bad])

func _moss(t) -> void:
	var close := CloseLife.new()
	close.setup(g)
	var tuft := close._moss.multimesh.mesh
	var box := tuft.get_aabb()
	t.check(box.position.y < 0.0 and box.end.y > 0.0, "the shoots start in the soil and rise above it")
	t.check(tuft.surface_get_array_len(0) <= 64 * 3, "folded shoots stay within the original triangle budget")
	var leaf := Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3.ONE * 0.04), Vector3(4.0, 0.4, -2.0))
	t.check(CloseLife._covers(leaf, leaf.origin + Vector3.RIGHT * 0.017, 0.0), "moss is kept out of the blade along its rotated length")
	t.check(not CloseLife._covers(leaf, leaf.origin + Vector3.BACK * 0.017, 0.0), "moss can grow beside the blade")
	t.check(not CloseLife._covers(leaf, leaf.origin + Vector3.UP * 0.03, 0.0), "a leaf below a log does not suppress moss on it")
	close.free()

## The frog used to find dry land must not set an ant's reach or pace.
func _reactions(t) -> void:
	_start("frog")
	var field := preload("res://actors/expedition.gd").new()
	g.add_child(field)
	field.setup(g)
	g.field_actor = field
	field._prepare("atta_cephalotes")
	field.start()
	var p := g.player
	var size := field.body.extent
	t.check(g.bugs.player_length() == size and g.bugs.player_walk() == field._stride(), "insects sense the current ant's size and pace")
	p.vel = Vector3.RIGHT * field._stride()
	g.smalls._wait = 1.0
	g.smalls.all.clear()
	for distance: float in [0.35, 0.35 + (size + p.body.length) * 0.5]:
		var at := p.pos + Vector3.RIGHT * distance
		g.smalls.all.append(g.smalls._new([1.0, "crabs", "fredius_denticulatus"], at, [], g.smalls._rng))
	g.smalls.step(0.02)
	t.check(g.smalls.all[0].run > 0 and g.smalls.all[1].run == 0, "only a crab within the walking ant's disturbance range flees")
	field.release()
	t.check(g.bugs.player_length() == p.body.length and g.bugs.player_walk() == p.r.walk, "normal reactions return after releasing the ant")

func _trail_models(t) -> void:
	for id: String in TinyShapes.KINDS:
		if TinyShapes.KINDS[id][0] not in ["ant","termite"]: continue
		var mesh := TinyShapes.worker(id,false)
		var a := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var hips: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var parts: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var feet := {}
		var feelers := {}
		for i in points.size():
			var code := roundi(absf(parts[i].y))
			if code == 1 and absf(points[i].y) < 0.0001:
				feet[Vector2(hips[i].x,parts[i].x)] = true
			if code == 2: feelers[hips[i].x] = true
		t.check(feet.size() == 6 and mesh.get_aabb().position.y > -0.002, id + " rests on all six feet")
		t.check(feelers.size() == 2, id + " has two independently hinged feelers")
		t.check(mesh.surface_get_array_index_len(0) > 0 and points.size() < 1600, id + " reuses shell vertices on the trail")
