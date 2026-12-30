extends RefCounted
## Bugs found by reading the code with doubt. Each check failed once.
var g: Game
var _tree: SceneTree

func run(t) -> void:
	_tree = t
	_birth(t)
	_border(t)
	_climbers(t)
	_frog_lines(t)
	_waiting(t)
	_saved(t)
	_ants(t)
	_map(t)
	_verdict(t)
	_words(t)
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
	g.wildlife.limit = 0

func _birth(t) -> void:
	_start("frog")
	var p := g.player
	p._sink = 0.5            # the life before was just climbing something
	g.begin()
	var from := p._y - g.world.soil(p.pos)
	var most := 0.0
	for i in 20:
		p.step(1.0 / 60.0)
		most = maxf(most, p._y - g.world.soil(p.pos) - from)
	t.check(most < p.eye_in_body().y * 0.1, "a new life does not begin with a hop (%.0f%% of your eye height)" % (100.0 * most / p.eye_in_body().y))

## The middle of the world moves with you: everything that remembers a place must come along.
func _border(t) -> void:
	_start("ocelot")
	var p := g.player
	p.pos = Vector3(World.SHIFT * 0.5 + 1.0, 0, 3.0)
	g.world.focus(p.pos, true)
	p.pos.y = g.world.ground(p.pos)
	p._y = p.pos.y
	p._feed_at = p.pos + Vector3(1, 0, 0)
	p._feed = 1.5
	p.sensed = [{"pos": p.pos + Vector3(4, 0, 0), "power": 1.0, "kind": "scent"}]
	p._look = 9.0
	var fly := {"p": p.pos, "home": p.pos, "from": p.pos}
	g.bugs.all.append(fly)
	var m := Minimap.new()
	_tree.root.add_child(m)
	m.setup(g)
	m.step(0.05)
	var was := g.world.origin
	g.step(0.001)
	m.step(0.001)
	t.check(g.world.origin != was, "you crossed into the next part of the world")
	t.check(p._feed_at.distance_to(p.pos) < 3.0, "the water you drink from comes along (%.0f m away)" % p._feed_at.distance_to(p.pos))
	t.check(p.sensed.all(func(s: Dictionary) -> bool: return s.pos.distance_to(p.pos) < 6.0), "and what you smell")
	t.check(fly.from.distance_to(fly.p) < 3.0, "and a fly in the air")
	t.check(m._marks.size() == 1 and m._marks[0][0].distance_to(p.pos) < 6.0, "and the marks on the small map")
	m.free()
	# a drink where you stand does not lead you back to an old meal
	_start("ocelot")
	for i in 9000:
		var q := p.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 0.5
		if g.world.ground(q) < -0.03 and g.world.ground(q) > -0.15: p.pos = q; break
	t.check(g.world.ground(p.pos) < -0.02, "there is shallow water")
	p._feed = 0.0
	p._feed_at = p.pos + Vector3(8, 0, 0)
	p.water = 0.3
	p.eat()
	t.check(p._sip and p._feed_at == Vector3.INF, "you drink at your feet, not at the place of your last meal")

func _trunk() -> Dictionary:
	for r: float in [15.0, 40.0]:
		for tree: Dictionary in g.world.trees_near(g.player.pos, r):
			if tree.perches.is_empty(): continue
			for h in 40:
				var at := Vector3(tree.at.x + tree.r, g.world.ground(tree.at) + 0.5 + h * 0.3, tree.at.z)
				var free := true
				for o: Dictionary in g.world.trees_near(at, 9.0): for q: Vector3 in o.perches: if (o.off + q).distance_to(at) < 2.0: free = false
				if free: return {"at": at, "tree": tree}
	return {}

func _actor(sp: String, at: Vector3, life: Wildlife.Life) -> Wildlife.Actor:
	var a := g.eco().add_animal(sp)
	g.eco().hold(a.id)
	var n := Wildlife.Actor.new()
	g.wildlife.enter(n, g.eco(), a, at, life)
	return n

func _climbers(t) -> void:
	_start("ocelot")
	var spot := _trunk()
	t.check(not spot.is_empty(), "there is a bare piece of trunk")
	if spot.is_empty(): return
	var n := _actor("sloth", spot.at, Wildlife.Life.PERCH)
	t.check(not g.wildlife._way_up(n).is_empty(), "a sloth that a save left half way up a trunk goes on climbing")
	n.path = [spot.at + Vector3(0, 3, 0)]
	n.vel = Vector3(0, 0.1, 0)
	g.wildlife._place(n, 0.05)
	g.wildlife._fall(n)
	t.check(n.body.basis.y.y > 0.9, "and one that dies there does not lie on the ground as if it still climbed (%.2f)" % n.body.basis.y.y)
	# a monkey saved in the middle of a leap does not hang in the air
	var m := _actor("capuchin", spot.at + Vector3(1.5, 0, 0), Wildlife.Life.PERCH)
	m.brain.alarm = 0.0
	var d := g.state()
	g.wildlife.leave_all()
	LifeState._neighbours(g, d.wild)
	var back: Array = g.wildlife.actors.filter(func(o: Wildlife.Actor) -> bool: return o.id == m.id)
	t.check(back.size() == 1, "the monkey is back")
	if back.is_empty(): return
	for i in 10: g.wildlife._live(back[0], 0.05)
	t.check(back[0].goal != Vector3.INF or back[0].pos.distance_to(m.pos) > 0.3, "and leaps on to a branch at once")

func _frog_lines(t) -> void:
	_start("frog")
	var big := ""
	for id: String in TinyShapes.KINDS:
		if g.web.kinds[id].group in Bugs.KINDS and not Bugs.fits(id) and TinyShapes.place_of(id) == "soil": big = id
	g.step(0.02)
	var made := g.smalls._make(big)
	g.smalls._draw[big] = made
	made.visible = true
	var o := Outlines.new(g)
	o.step(1.0)
	t.check(made.material_overlay == null, "no line round %s, too big for a frog's mouth" % big)

func _waiting(t) -> void:
	_start("piranha")
	g.shoals._wait = 0.0
	g.shoals.step(0.05)
	var fish := g.shoals.all.size()
	g.shoals.forget()
	g.shoals.step(0.0)
	t.check(fish > 0 and g.shoals.all.size() > 0, "schools are there in the first picture of a life (%d, %d)" % [fish, g.shoals.all.size()])

func _saved(t) -> void:
	_start("tapeti")
	g.step(0.02)
	var key := [3, -2, 1, 0]
	g.smalls.gone = {key: g.player._clock - 20.0}
	g.bugs.gone = {Vector3i(3, -2, 1): g.player._clock - 20.0}
	g.bugs.tasted = {Vector2i(3, -2): true}
	var d: Dictionary = bytes_to_var(var_to_bytes(g.state()))
	d["progress"] = {"role": "tapeti", "growth": 0.5}
	t.check(g.resume(d), "a life goes on")
	t.check(g.smalls.gone.has(key) and absf(g.player._clock - g.smalls.gone[key] - 20.0) < 1.0, "small animals you ate stay eaten")
	t.check(g.bugs.tasted.has(Vector2i(3, -2)), "a place you ate from is no new food after loading")
	d.player["small"] = [[1], "x", [1, 2, 3, NAN], [[1, "a"], 3.0]]
	t.check(g.resume(d) and g.smalls.gone.is_empty(), "a damaged list is left out")

func _ants(t) -> void:
	_start("armadillo")
	var p := g.player
	var n := g.bugs.nearest_nest(p.pos, 6.0)
	t.check(not n.is_empty(), "a dry forest holds ant nests")
	if n.is_empty(): return
	var home: Vector3 = n.p
	var species: String = n.kind
	p.pos = home + n.road[5]
	p.pos.y = g.world.ground(p.pos)
	p._y = p.pos.y
	g.bugs.step(0.01)
	t.check(n.workers.size() >= 10 and g.eco().mix.ants.has(n.kind), "the colony belongs to a local ant species")
	if n.workers.is_empty(): return
	var incoming: bool = n.workers.any(func(b: Dictionary) -> bool: return b.back)
	var outgoing: bool = n.workers.any(func(b: Dictionary) -> bool: return not b.back)
	t.check(incoming and outgoing and TinyShapes.worker("atta_cephalotes", true).get_aabb().size.y > TinyShapes.worker("atta_cephalotes", false).get_aabb().size.y, "leafcutters have a load only on the way home")
	for m: Node in g.bugs.get_children():
		if m is MultiMeshInstance3D: t.check(m.custom_aabb.has_point(Vector3(900, 0, 900)), "the column of ants is drawn far from the middle of the world too")
	var worker: Dictionary = n.workers[0]
	var start: Vector3 = worker.p
	for i in 20: g.bugs.step(0.05)
	t.check(worker.p.distance_to(start) > 0.006 and n.workers.all(func(b: Dictionary) -> bool: return absf(b.p.y - g.world.ground(b.p)) < 0.0002), "both lanes stay on the dirt and workers move")
	var lip := home + Vector3.RIGHT * float(n.r) * 0.2
	var high := g.world.ground(lip)
	t.check(high > g.world.soil(lip) + 0.02, "feet meet the raised lip of the nest")
	g.bugs.take(worker)
	p.pos += Vector3.RIGHT * 22.0
	g.bugs.step(0.1)
	t.check(not g.world.ant_hills.has(n.cell), "distant colonies are unloaded")
	p.pos -= Vector3.RIGHT * 22.0
	n = g.bugs.nearest_nest(p.pos)
	t.check(not n.is_empty() and n.kind == species and n.p == home and n.workers.all(func(b: Dictionary) -> bool: return b.i != worker.i), "the same entrance returns without the worker eaten there")
	if n.is_empty(): return
	p.animal().energy = 0.35
	var pool: float = g.eco().pools.ants
	p.special()
	g.bugs.step(0.1)
	t.check(n.raided and n.workers.is_empty() and g.world.ground(lip) < high - 0.01, "digging flattens the opening and stops traffic")
	t.check(g.eco().pools.ants < pool and not g.meals.is_empty() and g.meals.back() == species, "the armadillo eats the ants that built the nest")
	p._clock += Bugs.BACK + 1.0
	g.bugs.step(0.8)
	t.check(not n.raided and not n.workers.is_empty() and is_equal_approx(high, g.world.ground(lip)), "the colony repairs the opening over time")

func _map(t) -> void:
	_start("ocelot")
	var m := Minimap.new()
	_tree.root.add_child(m)
	m.setup(g)
	for i in 40: m.step(0.05)
	var seen := m._img.get_data()
	g.world.set_tide(g.world.tide + 1.5)
	for i in 40: m.step(0.05)
	t.check(m._img.get_data() != seen, "the small map shows the river as high as it is now")
	g.world.set_tide(g.forest.sky.level())
	m.free()

class _Quiet extends "res://ui/self_check.gd":
	var code := -1
	func _init() -> void: folder = "user://"
	func _ready() -> void: pass
	func _leave(c: int) -> void: code = c

func _verdict(t) -> void:
	var q := _Quiet.new()
	q._end("the picture is empty")
	q._end("")
	t.check(q.code == 1 and "GOOD" not in q.lines, "a self check that failed cannot end well")
	q.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://report.txt"))

func _words(t) -> void:
	_start("tapeti")
	var said := []
	g.said.connect(func(x: String, _s: float) -> void: said.append(x))
	var n := _actor("ocelot", g.player.pos + Vector3(1, 0, 0), Wildlife.Life.GROUND)
	for language: String in ["en", "ko"]:
		Say.speak(language)
		g.dangers.clear()
		g._on_wild("attacked", {"by": n, "force": 0.01})
		var cue := g.dangers.warning()
		t.check(said.is_empty(), language + ": an attack shows no warning sentence")
		t.check(cue.get("level") == Dangers.ATTACKS and cue.get("at") == n.pos and not cue.has("words"), language + ": one icon points at the attacker")
	Say.speak("en")
