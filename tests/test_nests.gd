extends RefCounted
## Nest placement, care by a live bird, departure and the next breeding cycle.
const Nests := preload("res://world/bird_nests.gd")

func run(t) -> void:
	var g := Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.setup(7, 0, 7)
	g.progress = g.practise("ocelot")
	g.begin()
	g.wildlife.leave_all()
	g.wildlife.limit = 0
	g.wildlife.player.on = false
	g.wildlife.hour = 10.0
	var garden := g.world.nests
	var active := {}
	for site in garden.sites:
		if site.stage != "empty" and not active.has(site.style): active[site.style] = site
	t.check(active.has("cup") and active.has("hollow") and active.has("moss"), "the forest has both tangled cups and tree holes")
	if active.has("cup"):
		var site: Nests.Site = active.cup
		var here := site.centre()
		var anchored := false
		for tree: Dictionary in g.world.trees_near(here, 6.0):
			for q: Vector3 in tree.perches:
				if here.distance_to(tree.off + q) < 0.001: anchored = true
		t.check(anchored, "the nest rests on a real branch")
		t.check(not site.accepts("bat", "artibeus_jamaicensis") and not site.accepts("kingfisher", "megaceryle_torquata"), "neither bats nor riverbank nesters occupy a songbird's cup")
		var first_day := 9 - site.offset
		garden.advance(first_day * 24.0)
		t.check(site.stage == "eggs" and site.clutch.visible, "a new clutch")
		var eggs := site.clutch.mesh
		garden.advance((first_day + 3) * 24.0)
		t.check(site.stage == "chicks" and site.clutch.mesh != eggs, "the eggs give way to nestlings")
		_watch(t, g, site, "antbird", "myrmothera_campanisona")
		garden.advance((first_day + 7) * 24.0)
		t.check(site.stage == "empty" and not site.clutch.visible and site.shell.visible, "after fledging the empty cup stays in place")
		var tide := g.world.tide
		var moved := g.world.set_tide(tide + 0.2)
		t.check(site.centre().is_equal_approx(here - Vector3.UP * moved), "a rising river moves the tree and nest together")
		g.world.set_tide(tide)
		garden.advance(g.forest.hour)
	if active.has("hollow"):
		var site: Nests.Site = active.hollow
		t.check(site.clutch == null and not site.accepts("owl", "nyctibius_grandis"), "a hollow hides the brood and excludes the potoo")
		_watch(t, g, site, "toucan", "pteroglossus_inscriptus")
	if active.has("platform"):
		var site: Nests.Site = active.platform
		t.check(site.accepts("hoatzin", "opisthocomus_hoazin") == site.low_water, "a hoatzin needs branches close to water")
	if active.has("moss"):
		var site: Nests.Site = active.moss
		var before := garden.sites.size()
		var key := Vector2i.ZERO
		for k: Vector2i in g.world._chunks:
			if site in g.world._chunks[k].get("nests", []): key = k; break
		var chunk: Dictionary = g.world._chunks[key]
		var position := site.centre()
		garden.remove(chunk)
		t.check(not site.attached and site not in garden.sites, "a discarded tree cannot attract a bird")
		garden.grow(g.world, chunk, g.world._dice({"k": key}, "nests"))
		t.check(garden.sites.size() == before and chunk.nests.any(func(s: Nests.Site) -> bool: return s.style == "moss" and s.centre() == position), "the same nest is there when you come back")
	g.free()

func _watch(t, g: Game, site: Nests.Site, group: String, kind: String) -> void:
	var w := g.wildlife
	var e := g.eco()
	var a := e.add_animal(group)
	a.kind = kind
	a.energy = 0.96
	a.age = e.web.species[group].lifespan_days * 0.3
	e.hold(a.id)
	var bird := Wildlife.Actor.new()
	var p := site.rim()
	w.enter(bird, e, a, p + site.shell.basis.z.normalized() * 2.0, Wildlife.Life.PERCH)
	bird.nap = 120.0
	bird.rest = 0.0
	var visits := 0
	var away := 0.0
	var cared := false
	var raised := false
	for i in 1100:
		var was := bird.deed
		w.step(0.05, p, Vector3.RIGHT)
		if bird.deed == "brood":
			if was != bird.deed:
				visits += 1
				t.check(bird.pos.distance_to(p) < 0.001 and bird.nest == site and site.owner == a.id, group + " lands on the rim of its own nest")
			if bird.body.feed > 0.3: cared = true
			if site.clutch != null and site.clutch.scale.y > site.scale * 1.1: raised = true
		elif visits > 0: away = maxf(away, bird.pos.distance_to(p))
		if visits == 2: break
	t.check(cared and visits == 2 and away > 1.2, group + " tends the nest, leaves and comes back")
	if site.stage == "chicks": t.check(raised, "chicks reach towards the visiting adult")
	w.leave_all()
	t.check(site.owner == 0 and site.attached, "the nest remains when its visitor departs")
