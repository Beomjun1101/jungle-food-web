extends RefCounted
## The forest around a saved life, practice beside it, and saves that make no sense.
const PATH := "user://test_forest.sav"
var _s: RefCounted = load("res://tests/test_saves.gd").new()

func run(t) -> void:
	_ecosystem(t)
	_practice(t)
	_nonsense(t)

func _ecosystem(t) -> void:
	var g: Game = _s._life("ocelot", 1)
	for i in 200: g.step(0.05)
	var eco := g.eco()
	eco.pools["ants"] *= 0.31
	# a hungry jaguar is on your heels, and you have a kill beside you
	var j := eco.add_animal("jaguar")
	j.energy = 0.2
	var n := g.wildlife.add(eco, j, g.player.pos + Vector3(5, 0, 0))
	n.hunting = true; n.other = "player"; n.brain.state = AnimalBrain.CHARGE
	var r := eco.add_animal("tapeti")
	g.wildlife.struck(g.wildlife.add(eco, r, g.player.pos + Vector3(-1, 0, 0)))
	eco.take_out(r.id)
	g.wildlife.carcasses[-1].own = true
	g.wildlife.carcasses[-1].age = 33.0
	var clock := Time.get_ticks_usec()
	var d := g.state()
	var ms := (Time.get_ticks_usec() - clock) / 1000.0
	SaveFile.write(PATH, d)
	var kb := FileAccess.get_file_as_bytes(PATH).size() / 1024.0
	t.check(ms < 60.0 and kb < 400.0, "a save is quick and small (%.0f ms, %.0f KB)" % [ms, kb])
	var h := Game.new()
	h.setup(7, 0, 50)
	h.resume(SaveFile.read(PATH).data)
	var same := true
	for k: Vector2i in g.forest.regions:
		var a: Ecosystem = g.forest.regions[k]
		var b: Ecosystem = h.forest.regions.get(k)
		if b == null: same = false; continue
		for sp: String in a._animal_species: if a.population(sp) != b.population(sp): same = false
		for f: String in a.pools: if absf(a.pools[f] - b.pools[f]) > 0.001 * a.capacity[f] + 0.0001: same = false
	t.check(same, "the same animals and the same food are left in the forest")
	var ids := {}; var twice := 0; var mine := 0
	for e: Ecosystem in h.forest.regions.values(): for id: int in e.animals:
		if ids.has(id): twice += 1
		ids[id] = true
		if e.animals[id].player: mine += 1
	t.check(twice == 0 and mine == 1, "nobody lives twice (%d), and you live once (%d)" % [twice, mine])
	var fresh: Dictionary = h.eco().add_animal("tapeti")
	t.check(not ids.has(fresh.id), "a newborn never takes the number of a living animal")
	var hunter: Array = h.wildlife.actors.filter(func(x: Wildlife.Actor) -> bool: return x.id == j.id)
	t.check(hunter.size() == 1 and hunter[0].pos.distance_to(h.player.pos) < 9.0 and hunter[0].brain.state == AnimalBrain.CHARGE, "loading does not shake off a hunter")
	var kill: Array = h.wildlife.carcasses.filter(func(c: Dictionary) -> bool: return c.get("own", false))
	t.check(kill.size() == 1 and kill[0].age >= 33.0 and kill[0].species == "tapeti", "your kill still lies there")
	for i in 40: h.step(0.05)
	t.check(true, "and the forest goes on")
	g.free()
	h.free()

func _practice(t) -> void:
	var g: Game = _s._life("tapeti", 1)
	_s._wound(g)
	var before := var_to_str(g.state())
	var mine := g.park()
	g.fresh()
	g.progress = g.practise("jaguar")
	g.begin()
	g.skip_to(3.0)
	for i in 120: g.step(0.05)
	g.meet("eunectes_murinus", true)
	g.eco().pools["ants"] = 0.0
	g.eco_of(g.player.id).kill(g.player.id, "blackcaiman")
	g.step(0.05)
	t.check(not g.alive and g.journal.has("eunectes_murinus"), "practice has its own life, its own death and its own notes")
	t.check(g.resume(mine), "your own life can go on after practice")
	var after := var_to_str(g.state())
	t.check(before == after, "after practice everything is exactly as you left it" + ("" if before == after else _where(before, after)))
	t.check(not g.journal.has("eunectes_murinus"), "nothing learned in practice counts")
	for i in 10: g.step(0.05)
	t.check(g.alive and not g.progress.practice, "and it is really your own life")
	g.free()

func _where(a: String, b: String) -> String:
	var x := a.split("\n"); var y := b.split("\n")
	for i in mini(x.size(), y.size()): if x[i] != y[i]: return ": %s | %s" % [x[i].left(90), y[i].left(90)]
	return ": %d and %d lines" % [x.size(), y.size()]

## A save changed by hand or by a fault must never crash the game or give an impossible life.
func _nonsense(t) -> void:
	var g: Game = _s._life("ocelot", 1)
	var good := g.state()
	var h := Game.new()
	h.setup(7, 0, 3)
	h.progress = h.practise("frog")
	h.begin()
	for bad: Dictionary in [{}, {"v": 999}, {"v": 1}, {"v": 1, "progress": 4, "player": []}]: t.check(not h.resume(bad), "not a life: %s" % str(bad).left(40))
	for change: Array in [["player", "x", NAN], ["player", "x", 1e30], ["player", "health", -5.0], ["player", "water", "wet"], ["player", "animal", 7], ["forest", "regions", 3], ["world", "hour", INF], ["wild", "actors", [1, {}, {"id": "x"}]], ["wild", "carcasses", [3, {"kind": "unicorn"}]]]:
		var d: Dictionary = good.duplicate(true)
		d[change[0]][change[1]] = change[2]
		var ok := h.resume(d)
		for i in 3: h.step(0.05)
		var p := h.player
		t.check(is_finite(p.pos.x) and is_finite(h.cycle.hour) and p.water >= 0.0 and p.water <= 1.0, "%s.%s = %s does no harm (%s)" % [change[0], change[1], str(change[2]).left(12), "used" if ok else "left out"])
	# you were saved inside a tree, or a fish on land
	var d: Dictionary = good.duplicate(true)
	d.player.x = 0.0; d.player.z = 0.0
	for i in 40:
		d.player.x = i * 7.0
		if g.land.height(d.player.x, 0.0) < -1.0: break
	t.check(h.resume(d) and h.player.pos.y > -2.0, "you never wake up inside the ground")
	g.free()
	h.free()
