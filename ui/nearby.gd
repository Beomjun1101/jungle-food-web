extends RefCounted
## Food directions are hints about things close enough to approach. The cross and the E
## prompt still decide whether you can actually reach them from here.

var food: Array[Vector3] = []
var _wait := 0.0
var _meals := 0
var _origin := Vector2i.ZERO
var _sectors := {}

func clear() -> void:
	food.clear()
	_wait = 0.0

func step(g: Game, dt: float) -> void:
	var p := g.player
	var a := p.animal()
	if not a.has("kind") or a.energy > 0.97:
		clear()
		return
	_wait -= dt
	if _wait > 0.0 and _meals == g.meals.size() and _origin == g.world.origin: return
	_wait = 0.075 if p.role == "frog" else 0.16
	_meals = g.meals.size()
	_origin = g.world.origin
	food.clear()
	_sectors.clear()
	var eco := g.eco()
	var edible := {}
	for link: Dictionary in g.web.eats(p.role):
		if g.web.takes(a.kind, link) and eco.pools.get(link.food, 0.0) > 0.0:
			edible[link.food] = true
	var reach: float = {"frog": 0.8, "tapeti": 4.0, "piranha": 6.0}.get(p.role, p.r.near * 0.7)
	if p.role == "frog":
		for b: Dictionary in g.bugs.all:
			if b.state == "" and edible.has(b.group) and Bugs.fits(b.kind):
				_offer(p, b.p, reach)
	else:
		for n: Wildlife.Actor in g.wildlife.actors:
			if n.a.health <= 0.0 or n.pos.distance_squared_to(p.pos) > reach * reach or not p._can_eat(n): continue
			if n.life in [Wildlife.Life.PERCH, Wildlife.Life.SOAR] and n.pos.y - p.pos.y > p.strike_reach() + p.r.jump[3]: continue
			if g.dangers.around.any(func(d: Dictionary) -> bool: return d.id == n.id): continue
			_offer(p, n.pos, reach, n.body.length * 0.15)
		for c: Dictionary in g.wildlife.carcasses:
			if Wildlife.meat(c) and p._likes_dead(c): _offer(p, c.pos, reach, 0.06)
		for b: Dictionary in g.smalls.all:
			if edible.has(b.group): _offer(p, b.p, reach)
		if edible.has("smallfish"):
			for fish: Dictionary in g.shoals.all: _offer(p, fish.p, reach)
		if p.role in ["tapeti", "piranha"]:
			for group: String in edible.keys():
				if group not in PlantLibrary.GROUND or eco.biomass(group) < 0.05: edible.erase(group)
			_plants(g, edible, reach)
	# Check sight only for the closest in each direction, never for every blade or ant.
	var choices := _sectors.values()
	choices.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.d2 < y.d2)
	var eye := p.pos if p.is_fish() else p.mouth_eye()
	for q: Dictionary in choices:
		var target: Vector3 = q.at + Vector3.UP * q.lift
		if not g.world.clear_way(eye, target): continue
		food.append(q.at)
		if food.size() == 6: break

func _offer(p: Player, at: Vector3, reach: float, lift := 0.004) -> void:
	var to := at - p.pos
	var d2 := to.length_squared()
	if d2 > reach * reach or to.x * to.x + to.z * to.z < 0.000001: return
	if p.is_fish() and at.y > 0.1: return
	var side := posmod(roundi(atan2(to.z, to.x) * 12.0 / TAU), 12)
	if not _sectors.has(side) or d2 < _sectors[side].d2:
		_sectors[side] = {"at": at, "d2": d2, "lift": lift}

## Read the same four-metre cells as World._come_close. They hold real local plants,
## even where a chunk crosses the origin. Searching a patch empties it for seven minutes.
func _plants(g: Game, edible: Dictionary, reach: float) -> void:
	if edible.is_empty(): return
	var w := g.world
	var p := g.player
	var here := w.global_xz(p.pos)
	var used := p._places.filter(func(x: Array) -> bool: return p._clock - x[1] < 420.0 and x[0].distance_to(here) < reach + p.r.search)
	for x in range(floori((here.x - reach) / World.CHUNK), floori((here.x + reach) / World.CHUNK) + 1): for z in range(floori((here.y - reach) / World.CHUNK), floori((here.y + reach) / World.CHUNK) + 1):
		var chunk: Variant = w._chunks.get(Vector2i(x, z))
		if chunk == null or not chunk.near: continue
		var base: Vector3 = chunk.node.position
		var q := p.pos - base
		for i in range(floori((q.x - reach) / 4.0), floori((q.x + reach) / 4.0) + 1): for j in range(floori((q.z - reach) / 4.0), floori((q.z + reach) / 4.0) + 1):
			for pair: Array in chunk.cells.get(Vector2i(i, j), []):
				var it: Dictionary = pair[0]
				if it.species == "" or not edible.has(g.web.kinds[it.species].group): continue
				var at: Vector3 = base + it.xf[pair[1]].origin
				if it.has("floats"): at.y = 0.0
				if at.distance_squared_to(p.pos) > reach * reach or at.y < -0.1: continue
				if not used.is_empty() and used.any(func(u: Array) -> bool: return u[0].distance_to(w.global_xz(at)) < p.r.search): continue
				_offer(p, at, reach, 0.06)
