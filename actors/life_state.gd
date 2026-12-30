class_name LifeState
extends RefCounted
## One life as plain data, and back. Everything that could be a trick is in here: wounds, hunger,
## tired legs, skills that rest, hunters on your heels, places already emptied. Whatever is
## missing or impossible in a save is replaced by something sensible, never by an advantage.

const VERSION := 1

static func num(d: Variant, key: String, normal: float, low := -INF, high := INF) -> float:
	var v: Variant = d.get(key) if d is Dictionary else null
	if not (v is float or v is int) or not is_finite(float(v)): return normal
	return clampf(float(v), low, high)

static func part(d: Dictionary, key: String) -> Dictionary: return d[key] if d.get(key) is Dictionary else {}
static func list(d: Dictionary, key: String) -> Array: return d[key] if d.get(key) is Array else []

static func take(g: Game, with_forest := true) -> Dictionary:
	var p := g.player
	var w := g.world
	var a := p.animal()
	var out := {"v": VERSION, "seed": g.land.seed_value, "progress": g.progress.to_dict(), "journal": g.journal.duplicate(true)}
	out["player"] = {"role": p.role, "x": w.gx(p.pos.x), "y": p.pos.y, "z": w.gz(p.pos.z), "yaw": p.yaw, "pitch": p.pitch, "health": a.health, "energy": a.energy,
		"animal": {} if not a.has("id") else {"id": a.id, "kind": a.kind, "size": a.size, "quick": a.quick, "boldness": a.boldness, "coat": a.coat, "female": a.female},
		"water": p.water, "body_heat": p.body_heat, "stamina": p.stamina.value, "exhausted": p.stamina.exhausted, "cool": p.cool, "rest": p.rest_special, "rest_full": p.rest_full, "sniff": p.sniff, "scan": p.scan, "air": p.air, "surfacing": p._surfacing, "hidden": p._hidden, "frenzy": p.frenzy, "crouched": p.crouched,
		"bleeding": p.bleeding, "poison": p.poison, "tasted": p._tasted.keys(), "insects": g.bugs.gone.keys().map(func(k: Vector3i) -> Array: return [k.x, k.y, k.z, p._clock - g.bugs.gone[k]]), "small": g.smalls.gone.keys().filter(func(k: Array) -> bool: return p._clock - g.smalls.gone[k] < SmallAnimals.BACK).map(func(k: Array) -> Array: return [k, p._clock - g.smalls.gone[k]]), "places": p._places.map(func(x: Array) -> Array: return [x[0].x, x[0].y, p._clock - x[1]])}
	var tastes := {}
	for cell: Vector2i in g.bugs.tasted:
		if g.bugs.tasted[cell] is Dictionary: tastes[cell] = g.bugs.tasted[cell].keys()
	if not tastes.is_empty(): out.player.tastes = tastes
	out["world"] = {"origin": w.origin, "hour": g.cycle.hour, "lived": g.lived, "meals": g.meals.duplicate(), "unseen": g._unseen, "home": g._home, "escapes": g._escapes.duplicate(),
		"attacker": g.last_attacker.duplicate(), "luck": g.rng.state, "errand": {} if g.errand.is_empty() else {"stage": g.errand.stage, "x": w.gx(g.errand.pos.x), "z": w.gz(g.errand.pos.z)}}
	var actors := []
	for n: Wildlife.Actor in g.wildlife.actors:
		if n.eco.animals.has(n.id): actors.append({"id": n.id, "x": w.gx(n.pos.x), "y": n.pos.y, "z": w.gz(n.pos.z), "yaw": n.yaw, "life": n.life, "state": n.brain.state, "alarm": n.brain.alarm, "breath": n.brain._breath,
			"hunting": n.hunting, "you": n.other is String, "cool": n.cool, "bleed": n.bleed, "feeding": n.feeding})
	var dead := []
	for c: Dictionary in g.wildlife.carcasses: dead.append({"species": c.species, "kind": c.kind, "kg": c.kg, "full": c.full, "bones": c.bones, "x": w.gx(c.pos.x), "y": c.pos.y, "z": w.gz(c.pos.z), "yaw": c.body.rotation.y, "age": c.age, "own": c.get("own", false), "counted": c.get("counted", false), "coat": c.get("coat", 0.5)})
	out["wild"] = {"actors": actors, "carcasses": dead}
	if g.using_field_body and g.field_actor != null:
		out["field"] = g.field_actor.snapshot()
		out.player.health = g.field_actor.run.health
		out.player.energy = g.field_actor.run.energy
	if with_forest: out["forest"] = g.forest.to_dict()
	return out

## Lets a saved life go on. kept: the forest itself, when it never left memory. Returns false, and changes nothing, if this is no life.
static func give(g: Game, d: Dictionary, kept: Forest = null) -> bool:
	if num(d, "v", 0) != VERSION or num(d, "seed", g.land.seed_value) != g.land.seed_value: return false
	var mine := Progress.new()
	mine.load_dict(part(d, "progress"))
	var s := part(d, "player")
	if mine.role == "" or mine.fallen or s.get("role") != mine.role: return false
	var field := part(d, "field")
	if mine.field_kind != "":
		if g.field_actor == null or field.get("kind") != mine.field_kind: return false
		var run: Variant = g.field_actor.run
		if not run.playable(g.web, mine.field_kind) or run.ranks[g.web.kinds[mine.field_kind].group] != mine.rank(): return false
	elif not field.is_empty(): return false
	var role: Dictionary = Roles.ALL[mine.role]
	var x := num(s, "x", NAN); var z := num(s, "z", NAN)
	var lost := is_nan(x) or is_nan(z) or absf(x) > 1e8 or absf(z) > 1e8
	if g.using_field_body and g.field_actor != null: g.field_actor.release()
	g._clear()
	g.progress = mine
	g.journal = {}
	var notes := part(d, "journal")
	for k: Variant in notes: if k is String and g.web.kinds.has(k) and notes[k] is Dictionary: g.journal[k] = _note(notes[k])
	var wd := part(d, "world")
	g.cycle.hour = fposmod(num(wd, "hour", 6.5), 24.0)
	if kept != null: g.use_forest(kept)
	else:
		var f := Forest.new(g.web, g.land, g.land.seed_value)
		f.load_dict(part(d, "forest"))
		g.use_forest(f)
	if wd.get("luck") is int: g.rng.state = wd.luck
	if lost: g._find_home(role)
	else:
		var o: Variant = wd.get("origin")
		var at := Vector2i(roundi(x / World.SHIFT), roundi(z / World.SHIFT))
		if o is Vector2i and (o - at).length() < 2.0: at = o
		g.world.recentre(Vector3((at.x - g.world.origin.x) * World.SHIFT, 0, (at.y - g.world.origin.y) * World.SHIFT))
		g.player.pos = Vector3(x - at.x * World.SHIFT, num(s, "y", 0.0, -20.0, 60.0), z - at.y * World.SHIFT)
		g.world.focus(g.player.pos, true)
	var surface := g.player.pos
	if mine.field_kind == "": _stand(g, role, lost)
	# the body, with the wounds it had
	var eco := g.eco()
	var dice := [eco.rng.state, eco._kind_rng.state]      # taking up a life again changes no fate
	var a := eco.add_animal(mine.role, true)
	eco.rng.state = dice[0]
	eco._kind_rng.state = dice[1]
	var b := part(s, "animal")
	if num(b, "id", 0, 0) > 0 and not g.forest.has_animal(int(b.id)):
		eco.take_out(a.id)
		a.id = int(b.id)
		eco.put_in(a)
	a.kind = role.kind
	for k: String in ["size", "quick"]: a[k] = num(b, k, a[k], 0.75, 1.3)
	a.boldness = num(b, "boldness", a.boldness, 0.02, 0.98)
	a.coat = num(b, "coat", a.coat, 0.0, 1.0)
	if b.get("female") is bool: a.female = b.female
	a.health = num(s, "health", 0.5, 0.02, 1.0)
	a.energy = num(s, "energy", 0.4, 0.0, 1.0)
	var p := g.player
	p.yaw = num(s, "yaw", 0.0)
	p.dress(a)
	if role.moves != "fish":      # on its feet, or swimming with its eyes above the water
		var floor_ := maxf(g.world.ground(p.pos), -p.eye_in_body().y * 0.72)
		p.pos.y = clampf(p.pos.y, floor_, floor_ + 1.2)
		p._y = p.pos.y
	p.pitch = num(s, "pitch", 0.0, -1.25, 1.2)
	p.water = num(s, "water", 0.5, 0.0, 1.0)
	p.body_heat = num(s, "body_heat", 0.5, 0.0, 1.0)
	p.stamina.value = num(s, "stamina", 0.5, 0.0, 1.0)
	p.stamina.exhausted = s.get("exhausted") is bool and s.exhausted
	p.cool = num(s, "cool", 0.0, 0.0, 5.0)
	p.rest_special = num(s, "rest", 0.0, 0.0, 60.0)
	p.rest_full = num(s, "rest_full", maxf(1.0, p.rest_special), 0.001, 60.0)
	if p.takes_air():
		p.air = num(s, "air", 1.0, 0.0, 1.0)
		p._surfacing = s.get("surfacing") is bool and s.surfacing
	if p.role in ["rat", "paca"]: p._hidden = num(s, "hidden", 0.0, 0.0, 2.0)
	if p.role in ["catfish", "dolphin"]: p.scan = num(s, "scan", 0.0, 0.0, 6.0)
	if p.r.special == "sniff": p.sniff = num(s, "sniff", 0.0, 0.0, 12.0)
	p.frenzy = num(s, "frenzy", 0.0, 0.0, 12.0)
	p.crouched = num(s, "crouched", 0.0, 0.0, 1.0)
	p.bleeding = num(s, "bleeding", 0.0, 0.0, 1.0)
	p.poison = num(s, "poison", 0.0, 0.0, 1.0)
	for q: Variant in list(s, "places"):
		if q is Array and q.size() == 3 and q.all(func(v: Variant) -> bool: return v is float and is_finite(v)): p._places.append([Vector2(q[0], q[1]), p._clock - q[2]])
	p._tasted.clear()
	for q: Variant in list(s, "insects"):
		if q is Array and q.size() == 4 and q[0] is int and q[1] is int and q[2] is int and q[3] is float and is_finite(q[3]):
			g.bugs.gone[Vector3i(q[0], q[1], q[2])] = p._clock - q[3]
			g.bugs.tasted[Vector2i(q[0], q[1])] = true
	var tastes := part(s, "tastes")
	for cell: Variant in tastes:
		if not cell is Vector2i or not tastes[cell] is Array: continue
		var kinds := {}
		for id: Variant in tastes[cell]:
			if id is String and g.web.kinds.has(id): kinds[id] = true
		g.bugs.tasted[cell] = kinds
	for q: Variant in list(s, "small"):
		if q is Array and q.size() == 2 and q[0] is Array and q[0].size() in [4, 5] and q[0].all(func(v: Variant) -> bool: return v is int) and q[1] is float and is_finite(q[1]): g.smalls.gone[q[0]] = p._clock - q[1]
	for q: Variant in list(s, "tasted"): if q is int: p._tasted[q] = true
	g._start(role)
	g.lived = num(wd, "lived", 0.0, 0.0)
	g.meals = list(wd, "meals").filter(func(k: Variant) -> bool: return k is String and g.web.kinds.has(k))
	g.progress.resolve_meals(g.meals, g.web)
	g._unseen = num(wd, "unseen", 0.0, -20.0, 3.0)
	if wd.get("home") is Vector2: g._home = wd.home
	var gone := part(wd, "escapes")
	for k: Variant in gone: if k is int: g._escapes[k] = num(gone, "", 0.0) if not gone[k] is float else gone[k]
	var by := part(wd, "attacker")
	if by.get("group") is String and by.get("name") is String: g.last_attacker = {"group": by.group, "name": by.name}
	var job := part(wd, "errand")
	if not job.is_empty() and mine.active("tadpole"): g._errand_at(int(num(job, "stage", 0, 0, 1)), _spot(g, job))
	if mine.field_kind != "":
		# The base rig must never lift a tiny animal or drop a flying one.
		p.pos = surface
		p._y = surface.y
		if not g.field_actor.restore(field): return false
	_neighbours(g, part(d, "wild"))
	return true

## Only the forest, the hour and the place of a life that ended.
static func after_death(g: Game, d: Dictionary) -> void:
	if num(d, "v", 0) != VERSION or num(d, "seed", -1) != g.land.seed_value: return
	var f := Forest.new(g.web, g.land, g.land.seed_value)
	f.load_dict(part(d, "forest"))
	g.use_forest(f)
	g.cycle.hour = fposmod(num(part(d, "world"), "hour", 6.5), 24.0)
	var s := part(d, "player")
	g.player.pos = Vector3(num(s, "x", 0.0, -1e8, 1e8), 0, num(s, "z", 0.0, -1e8, 1e8))
	g.player.pos += g.world.recentre(g.player.pos)

static func _note(n: Dictionary) -> Dictionary:
	var out := {"eaten": int(num(n, "eaten", 0, 0, 1e9))}
	if n.has("seen"): out["seen"] = int(num(n, "seen", 1, 0, 1e9))
	return out

static func _spot(g: Game, d: Dictionary) -> Vector3:
	var at := Vector3(num(d, "x", INF) - g.world.origin.x * World.SHIFT, 0, num(d, "z", INF) - g.world.origin.y * World.SHIFT)
	if not at.is_finite() or at.distance_to(g.player.pos) > 200.0: at = g.player.pos
	at.y = num(d, "y", g.world.ground(at), -20.0, 80.0)
	return at

## A place to stand in the world as it is now: not in a trunk, not under the ground, a fish in deep water.
static func _stand(g: Game, role: Dictionary, lost: bool) -> void:
	var p := g.player
	var w := g.world
	if role.moves == "fish":
		if w.ground(p.pos) > -0.3:
			for i in 400:
				var q := p.pos + Vector3(0.6 + i * 0.25, 0, 0).rotated(Vector3.UP, i * 2.4)
				if w.ground(q) < -0.6: p.pos = q; break
			if w.ground(p.pos) > -0.3: g._find_home(role)
			w.focus(p.pos, true)
			lost = true
		p.pos.y = clampf(p.pos.y if not lost else w.ground(p.pos) * 0.5, w.ground(p.pos) + 0.07, -0.07)
		return
	var free := w.push_out(p.pos, 0.02)
	if free.distance_to(p.pos) > 0.001: p.pos = w.push_out(p.pos, 0.4)
	if lost: p.pos.y = w.ground(p.pos)

static func _neighbours(g: Game, wild: Dictionary) -> void:
	for d: Variant in list(wild, "actors"):
		if not (d is Dictionary and d.get("id") is int): continue
		var eco := g.forest.home_of(d.id)
		if eco == null or eco.animals[d.id].player or eco.animals[d.id].held: continue
		var at := _spot(g, d)
		if at.distance_to(g.player.pos) > Wildlife.LEAVE * 2.0: continue
		eco.hold(d.id)
		var n := Wildlife.Actor.new()
		g.wildlife.enter(n, eco, eco.animals[d.id], at, int(num(d, "life", 0, 0, 3)) as Wildlife.Life)
		n.yaw = num(d, "yaw", 0.0)
		n.brain.state = int(num(d, "state", 0, 0, 4))
		n.brain.alarm = num(d, "alarm", 0.0, 0.0, 1.0)
		n.brain._breath = num(d, "breath", 1.0, 0.0, 1.0)
		n.hunting = d.get("hunting") is bool and d.hunting
		n.other = "player" if d.get("you") is bool and d.you else null
		n.cool = num(d, "cool", 0.0, 0.0, 20.0)
		n.bleed = num(d, "bleed", 0.0, 0.0, 60.0)
		n.feeding = num(d, "feeding", 0.0, 0.0, 20.0)
		g.wildlife.land(n)
	for d: Variant in list(wild, "carcasses"):
		if d is Dictionary and g.web.kinds.has(d.get("kind", "")) and g.web.species.has(d.get("species", "")): g.wildlife.lay_dead(d, _spot(g, d), g.eco())
