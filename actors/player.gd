class_name Player
extends Node3D
## You, seen through the eyes of the animal you are. The body below you is the same body others
## see. What each animal can do stands in Roles; how it feels to move stands here.

signal said(text: String, seconds: float)
signal struck(what: String, n: Wildlife.Actor)      ## "miss", "hit" or "kill"; n is null for a miss
signal wounded

const HUNGER := 0.8               ## part of a full stomach used in one day at rest; the ecosystem adds a little
const FRONT := 0.95                ## how far from the middle of your view you can still strike, in radians
const BITE := 0.15                ## a crab or a few insects, as part of a day's food

var game: Game
var role := "ocelot"
var r: Dictionary = Roles.ALL.ocelot
var id := 0
var pos := Vector3.ZERO           ## your feet; for a fish, your eyes
var yaw := 0.0
var pitch := 0.0
var vel := Vector3.ZERO
var input: Dictionary = {}        ## forward, side, sprint, crouch
var stamina := Stamina.new()
var water := 1.0                  ## thirst; for a frog, how wet its skin is
var swimming := false
var cool := 0.0
var rest_special := 0.0           ## seconds until skill 2 is ready again
var frenzy := 0.0
var frozen := false
var bleeding := 0.0               ## health you will still lose from open wounds
var poison := 0.0                 ## and from poison in your body
var sensed: Array = []            ## what your special sense shows: {pos, power, kind}
var body: AnimalBody
var camera := Camera3D.new()
var crouched := 0.0
var _leap := -1.0                 ## seconds into a leap or bite, -1 when not
var _leap_dir := Vector3.FORWARD
var _hit := false
var _want: Wildlife.Actor         ## the animal you leapt at
var _tasted := {}                 ## animals already in your field guide that you bit without killing
var _feed := 0.0
var _bob := 0.0
var _body_yaw := 0.0
var _y := 0.0
var _up := Vector3.UP
var _hurt := 0.0
var _roll := 0.0
var _roar := 0.0
var _still := 0.0
var _look := 0.0
var _grown := -1.0
var _places: Array = []           ## where you searched for small food lately
var _clock := 0.0

func animal() -> Dictionary: return game.eco_of(id).animals.get(id, {"health": 0.0, "energy": 0.0, "quick": 1.0, "species": role, "size": 1.0})
func is_fish() -> bool: return r.moves == "fish"
func growth() -> float: return game.progress.growth
func power() -> float: return lerpf(0.55, 1.0, growth())
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aim() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

## Where your eyes sit in your body.
func eye_in_body() -> Vector3:
	var h: Vector3 = body._rest[body._i.head] * body.size
	return Vector3(0, h.y * 0.955, h.z * 1.05)

## The least room your eyes keep above the ground or the water, however low you bend.
func room() -> float: return maxf(eye_in_body().y * 0.36, camera.near * 2.0)

## Bends and shakes may bring the eyes low, but never through what you stand on or swim in.
func _keep_clear(p: Vector3) -> Vector3:
	var h := game.world.ground(p)
	if is_fish(): p.y = clampf(p.y, h + 0.04, -0.03)
	else: p.y = maxf(p.y, maxf(h, 0.0) + room())
	return p

func dress(a: Dictionary) -> void:
	if body != null: body.queue_free()
	id = a.id
	role = a.species
	r = Roles.ALL[role]
	body = AnimalBody.make(a.kind, a)
	add_child(body)
	body.wear()
	if camera.get_parent() == null:
		add_child(camera)
		camera.far = 420
		camera.current = true
	camera.fov = r.fov
	camera.near = clampf(body.length * 0.02, 0.001, 0.02)
	RenderingServer.global_shader_parameter_set("clear_near", clampf(eye_in_body().y * 0.4, 0.004, 0.14) if not is_fish() else 0.03)
	stamina = Stamina.new()
	water = 0.9
	_places = []
	_tasted = {}
	_want = null
	sensed = []
	cool = 0.0
	rest_special = 0.0
	frenzy = 0.0
	bleeding = 0.0
	poison = 0.0
	crouched = 0.0
	vel = Vector3.ZERO
	_feed = 0.0
	_roll = 0.0
	_roar = 0.0
	_hurt = 0.0
	_still = 0.0
	_leap = -1.0
	_grown = -1.0
	_grow(a)
	_y = pos.y
	_body_yaw = yaw
	pitch = 0.0
	_draw_body(0.0, 0.0)

func _grow(a: Dictionary) -> void:
	a.age = float(game.web.species[role].lifespan_days) * 0.15 * 0.5 * growth()   # half the adult weight when young
	if absf(growth() - _grown) < 0.004: return
	_grown = growth()
	body.grow(lerpf(0.62, 1.0, _grown))

# ------------------------------------------------------------------ skills

## The animal you would hit: in front of you, within reach, and with nothing solid between.
## The middle of your view counts for more than being near.
func target(reach: float, filter := Callable()) -> Wildlife.Actor:
	var eye := pos + Vector3(0, 0.0 if is_fish() else eye_in_body().y, 0)
	var look := aim() if is_fish() else fwd()
	var best: Wildlife.Actor = null
	var least := INF
	for n: Wildlife.Actor in game.wildlife.actors:
		var mid := n.pos + Vector3(0, n.body.length * 0.15, 0)
		var to := mid - eye
		var far := maxf(0.0, to.length() - n.body.length * 0.4)
		if far > reach: continue
		if not is_fish():
			if absf(to.y) > reach + n.body.length * 0.4: continue
			to.y = 0.0
		# a big animal fills more of your view
		var off := maxf(0.0, look.angle_to(to) - atan2(n.body.length * 0.4, maxf(to.length(), 0.05))) if to.length() > 0.01 else 0.0
		if off > FRONT or look.dot(to) <= 0.0: continue
		if filter.is_valid() and not filter.call(n): continue
		var cost := off * 2.0 + far / reach
		if cost < least and game.world.clear_way(eye, mid):
			least = cost
			best = n
	return best

## Skill 1, on the mouse button.
func attack() -> void:
	if _leap >= 0.0 or cool > 0.0: return
	if swimming and r.attack in ["pounce", "zigzag"] and r.swim < 1.5: return   # jaguars do hunt in water
	if not stamina.spend(r.leap_cost):
		said.emit("Too tired. Rest a moment.", 2.0)
		return
	_leap = 0.0
	_hit = r.attack in ["leap", "zigzag"]     # these are for getting away, not for catching
	_feed = 0.0
	_leap_dir = aim() if is_fish() else fwd()
	_want = null
	if not _hit:
		_want = target(r.leap * r.leap_time + body.length)
		if _want != null:      # paws find what the eyes hold, but only a little
			var to := (_want.pos - pos) * (Vector3.ONE if is_fish() else Vector3(1, 0, 1))
			if to.length() > 0.05: _leap_dir = _leap_dir.slerp(to.normalized(), minf(1.0, 0.2 / maxf(_leap_dir.angle_to(to), 0.001))).normalized() if _leap_dir.angle_to(to) < 3.0 else _leap_dir
	if r.attack == "zigzag":
		var side: float = input.get("side", 0.0)
		if side == 0.0: side = 1.0 if game.rng.randf() < 0.5 else -1.0
		_leap_dir = fwd().rotated(Vector3.UP, -signf(side) * 1.15)
		for n: Wildlife.Actor in game.wildlife.actors:
			if n.other is String and n.brain.state == AnimalBrain.CHARGE and n.pos.distance_to(pos) < 14.0 and game.rng.randf() < lerpf(0.35, 0.75, growth()): _shake_off(n)

func _shake_off(n: Wildlife.Actor) -> void:
	n.brain.state = AnimalBrain.ALERT
	n.brain._timer = 4.0
	n.hunting = false
	n.other = null
	n.sig = 0.0
	n.think = 4.0

## Skill 2, on Q.
func special() -> void:
	match r.special:
		"": said.emit("%s: %s" % [r.skill2[0], r.skill2[1]], 4.0)
		"roar":
			if not _ready_for(0.15, 25.0): return
			_roar = lerpf(4.0, 9.0, growth())
			game.made_sound.emit("jaguar")
			for n: Wildlife.Actor in game.wildlife.actors:
				if n.pos.distance_to(pos) < lerpf(28.0, 50.0, growth()): n.brain.alarm = 1.0
			_sense()
		"frenzy":
			var blood := not _blood(26.0).is_empty()
			if not blood:
				said.emit("There is no blood in the water.", 2.0)
				return
			if not _ready_for(0.1, 30.0): return
			frenzy = lerpf(5.0, 10.0, growth())
			said.emit("Frenzy!", 1.5)
		"roll":
			var n := target(body.length * 1.05)
			if n == null:
				said.emit("Nothing close enough to hold.", 2.0)
				return
			if game.web.link(role, n.a.species).is_empty() or n.kind.relative > 3.0 * game.web.kinds[animal().kind].relative:
				said.emit("You cannot hold a %s." % n.kind.name.to_lower(), 2.5)
				n.brain.alarm = 1.0
				return
			if not _ready_for(0.3, 5.0): return
			_roll = 1.2
			n.eco.hurt(n.id, game.rng.randf_range(0.35, 0.6) * power(), role)
			n.brain.alarm = 1.0
			if not n.eco.animals.has(n.id):
				game.wildlife.struck(n)
				game.wildlife.carcasses[-1]["own"] = true
				_killed(n, false)
				game.meet(n.a.kind)
				struck.emit("kill", n)
				said.emit("You drowned: %s. Eat with E." % n.kind.name, 4.0)
			elif n.a.health < 0.55 and game.eco_of(id).can_eat(id, n.id): _strike(n, true)
			else:
				struck.emit("hit", n)
				said.emit("The %s is still fighting." % n.kind.name.to_lower(), 2.0)

func _ready_for(cost: float, wait: float) -> bool:
	if rest_special > 0.0:
		said.emit("Not yet. %d seconds more." % ceili(rest_special), 1.5)
		return false
	if not stamina.spend(cost):
		said.emit("Too tired. Rest a moment.", 2.0)
		return false
	rest_special = wait
	return true

func _strike(n: Wildlife.Actor, held := false) -> void:
	var e := game.eco_of(id)
	if e != n.eco and n.eco.animals.has(n.id):      # it stands across a region border
		n.eco.take_out(n.id)
		e.put_in(n.a)
		n.eco = e
	if not e.can_eat(id, n.id):
		if is_fish() and n.life == Wildlife.Life.SWIM or is_fish() and n.kind.kg > e.mass(animal()): _nip(n)
		else:
			said.emit("%s is not your prey." % n.kind.name if game.web.link(role, n.a.species).is_empty() else "%s is too big or too strong for you." % n.kind.name, 3.0)
			n.brain.alarm = 1.0
		return
	var unseen := n.brain.state in [AnimalBrain.CALM, AnimalBrain.STALK] and n.brain.alarm < 0.35
	if game.rng.randf() < e.attack_risk(role, n.a.species):
		e.hurt(id, game.rng.randf_range(0.10, 0.28), n.a.species)
		hurt()
		said.emit("The %s fights back!" % n.kind.name.to_lower(), 3.0)
		if not e.animals.has(id): return
	var chance: float = 0.9 * power() * animal().quick / n.a.quick + (0.25 if unseen else 0.0) + (0.2 if frenzy > 0.0 else 0.0)
	if r.attack == "lunge" and not swimming: chance *= 0.6
	if held or game.rng.randf() < clampf(chance, 0.15, 0.97):
		var before: float = animal().health
		var had: float = animal().energy
		if e.eat_animal(id, n.id):
			game.wildlife.struck(n)
			game.wildlife.carcasses[-1]["own"] = true
			_feed = 3.0
			game.wildlife.carcasses[-1]["counted"] = true
			_killed(n, unseen)
			struck.emit("kill", n)
			_meal(n.a.species, n.a.kind, had)
			poison += float(animal().get("dose", 0.0))
			animal().erase("dose")
			if animal().health < before - 0.05:
				hurt()
				said.emit("Poison! The %s carries toxins in its skin." % n.kind.name.to_lower(), 5.0)
			else: said.emit("You caught: %s" % n.kind.name, 4.0)
	else:
		n.brain.alarm = 1.0
		struck.emit("miss", n)
		n.vel = -fwd().rotated(Vector3.UP, game.rng.randf_range(-1, 1)) * n.fast * 0.7
		said.emit("It slipped away.", 2.0)

## Piranhas really do live partly on fins, scales and small bites from fish much larger than they are.
func _nip(n: Wildlife.Actor) -> void:
	var a := animal()
	var had: float = a.energy
	var full: float = game.eco_of(id).daily_need(a) * float(game.web.species[role].reserve_days)
	var kg: float = minf(full * 0.022 * power() * (1.6 if frenzy > 0.0 else 1.0), full * (1.0 - a.energy))
	a.energy = minf(1.0, a.energy + kg / full)
	n.bleed = 10.0
	n.brain.alarm = 1.0
	n.eco.hurt(n.id, 0.05 * power(), role)
	_feed = 0.5
	var first := not _tasted.has(n.id)
	_tasted[n.id] = true
	_meal(n.a.species, n.a.kind, had, {"larger": n.kind.kg > game.web.kinds[a.kind].kg}, first)
	struck.emit("hit", n)
	if not n.eco.animals.has(n.id):
		game.wildlife.struck(n)
		_killed(n, false)
	said.emit("You bite a piece from: %s" % n.kind.name, 2.5)

func _killed(n: Wildlife.Actor, unseen: bool) -> void:
	var wet := _water_near(n.pos, 3.0)
	var dark := game.cycle.darkness() > 0.4
	game.progress.note("kill", {"kind": n.a.kind, "group": n.a.species, "unseen": unseen, "place": "dark" if dark else ("water" if wet else "land"),
		"shore": wet and game.web.species[n.a.species].group in ["mammal", "bird", "reptile"] and n.life != Wildlife.Life.SWIM})

## Tells your growth and quests what you just ate. had: how full you were before.
## first: this animal or plant is not in your records yet. More bites of it feed you, but it stays one.
func _meal(group: String, kind: String, had: float, more: Dictionary = {}, first := true) -> void:
	if animal().energy <= had: return          # nothing went down
	var l := game.web.link(role, group)
	var data := {"group": group, "kind": kind, "class": game.web.species[group].group, "pref": l.get("pref", 0.6),
		"share": maxf(0.0, animal().energy - had) * float(game.web.species[role].reserve_days), "frenzy": frenzy > 0.0}
	data.merge(more, true)
	game.meet(kind, first)
	game.progress.ate(data)

# ------------------------------------------------------------------ eating and drinking

func _water_near(p: Vector3, d: float) -> bool:
	if game.world.ground(p) < 0.0: return true
	for k in 8: if game.world.ground(p + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * d) < 0.05: return true
	return false

## E: drink, eat remains, take what is close, or search the ground for small food.
func eat() -> void:
	if _feed > 0.0 or _leap >= 0.0: return
	if swimming and r.moves in ["walk", "hop"]:
		said.emit("You cannot eat while you swim.", 2.0)
		return
	if r.moves == "walk" and water < 0.75 and _water_near(pos, 1.0 + body.length):
		water = minf(1.0, water + 0.4)
		_feed = 1.8
		said.emit("You drink.", 1.5)
		return
	if animal().energy > 0.97:
		said.emit("You are full. Hunger comes back as you move.", 2.0)
		return
	for c: Dictionary in game.wildlife.carcasses:
		if c.pos.distance_to(pos) < 0.6 + body.length + c.body.length * 0.3 and _likes_dead(c):
			_eat_carcass(c)
			return
	var close := target(body.length * 1.1, func(n: Wildlife.Actor) -> bool: return n.pos.y < pos.y + body.length and _can_eat(n))
	if close != null:
		_strike(close)
		return
	_search()

## The same rule as in the ecosystem, also for an animal on the other side of a region border.
func _can_eat(n: Wildlife.Actor) -> bool:
	var l := game.web.link(role, n.a.species)
	return not l.is_empty() and n.kind.relative <= 3.0 * game.web.kinds[animal().kind].relative and (l.type != "wounded_only" or n.a.health < 0.5)

func _likes_dead(c: Dictionary) -> bool:
	return not game.web.link(role, "carrion").is_empty() or not game.web.link(role, c.species).is_empty()

## Every patch of ground holds its own small food, and it takes time to fill again.
func _search() -> void:
	var here := game.world.global_xz(pos)
	_places = _places.filter(func(x: Array) -> bool: return _clock - x[1] < 420.0)
	for x: Array in _places:
		if x[0].distance_to(here) < r.search:
			said.emit("You have searched here. Move on.", 2.5)
			return
	var e := game.eco_of(id)
	var able := []
	var total := 0.0
	for l: Dictionary in game.web.eats(role):
		if not e.pools.has(l.food) or l.food == "carrion" or e.biomass(l.food) < 0.05: continue
		var wet: bool = game.web.species[l.food].habitats == ["water"]
		if not is_fish() and wet and not _water_near(pos, 0.9 + body.length * 0.6): continue
		var w: float = (0.15 + l.pref) * (0.3 + e.biomass(l.food))
		total += w
		able.append([w, l.food])
	if able.is_empty():
		said.emit("Nothing to eat here.", 2.5)
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([floori(here.x / r.search / 1.5), floori(here.y / r.search / 1.5), int(_clock / 420.0), role])
	var pick := dice.randf() * total
	var food: String = able[-1][1]
	for o: Array in able:
		pick -= o[0]
		if pick <= 0.0:
			food = o[1]
			break
	var had: float = animal().energy
	if e.eat_pool(id, food, BITE):
		_places.append([here, _clock])
		_feed = 1.1 if r.rank < 3 else 2.5
		var k := e._pick_kind(food)
		_meal(food, k, had, {"small": true})
		said.emit("You eat: %s" % game.web.kinds[k].name, 2.5)

func _eat_carcass(c: Dictionary) -> void:
	var a := animal()
	var had: float = a.energy
	var full: float = game.eco_of(id).daily_need(a) * float(game.web.species[role].reserve_days)
	var kg := minf(minf(c.kg, full * (1.0 - a.energy)), full * 0.35)
	if kg <= 0.0: return
	c.kg -= kg
	a.energy = minf(1.0, a.energy + kg / full)
	var e := game.eco_of(id)
	e.pools["carrion"] = maxf(0.0, e.pools["carrion"] - kg)
	e._add_flow(role, "carrion", kg)
	_feed = 3.0
	_meal(c.species, c.kind, had, {"larger": game.web.kinds[c.kind].kg > game.web.kinds[a.kind].kg, "own": c.get("own", false) and c.age > 60.0}, not c.get("counted", false))
	c["counted"] = true
	said.emit("You eat from the %s." % game.web.kinds[c.kind].name.to_lower(), 3.0)

func hurt() -> void:
	_hurt = 1.0
	wounded.emit()

# ------------------------------------------------------------------ living, moment by moment

func step(dt: float) -> void:
	_clock += dt
	cool = maxf(0.0, cool - dt)
	rest_special = maxf(0.0, rest_special - dt)
	frenzy = maxf(0.0, frenzy - dt)
	_roar = maxf(0.0, _roar - dt)
	_roll = maxf(0.0, _roll - dt)
	_hurt = maxf(0.0, _hurt - dt * 1.3)
	_feed = maxf(0.0, _feed - dt)
	var a := animal()
	_grow(a)
	var eye := eye_in_body()
	var h := game.world.ground(pos)
	swimming = is_fish() or (h < -eye.y * 0.76 and _leap < 0.0)
	var f: float = input.get("forward", 0.0)
	var s: float = input.get("side", 0.0)
	var ahead := aim() if is_fish() else fwd()
	var wish := (ahead * f + Vector3(cos(yaw), 0, -sin(yaw)) * s).limit_length(1.0)
	var sprint: bool = input.get("sprint", false) and f > 0.1 and not stamina.exhausted and _leap < 0.0
	var crouch: bool = input.get("crouch", false) and not sprint
	if _leap < 0.0 and cool <= 0.0: stamina.step(dt, sprint and wish.length() > 0.1)   # no rest while you land
	_needs(dt, a, sprint, wish.length() > 0.1)
	if not game.eco_of(id).animals.has(id): return
	crouched = move_toward(crouched, 1.0 if crouch else 0.0, dt * 4.0)
	_still = _still + dt if vel.length() < 0.05 and _leap < 0.0 else 0.0
	frozen = role == "tapeti" and crouched > 0.9 and _still > lerpf(2.5, 1.0, growth())
	# a hungry, thirsty or wounded animal is slower; a young one has shorter legs
	var fit := lerpf(0.72, 1.0, clampf(minf(minf(a.energy * 4.0, a.health * 1.6), water * 5.0), 0.0, 1.0)) * float(a.quick) * lerpf(0.8, 1.0, growth())
	var top: float = r.run if sprint else (r.stalk if crouch else r.walk)
	if swimming and not is_fish(): top = r.swim * (1.6 if sprint else (0.35 if crouch else 1.0))
	top *= fit * (1.0 - 0.45 * maxf(0.0, -f)) * (1.5 if frenzy > 0.0 else 1.0)
	if sprint: _feed = 0.0      # danger comes before dinner
	if _feed > 0.0 or _roll > 0.0: top = 0.0
	if _leap >= 0.0: _in_leap(dt)
	else: vel = vel.lerp(wish * top, minf(1.0, dt * (5.0 if sprint else 9.0)))
	var arc := 0.0
	if is_fish(): _swim(dt)
	else:
		var next := game.world.walk(pos, pos + vel * minf(dt, 0.2), body.length * 0.2, eye.y * 0.5 if _leap < 0.0 else maxf(eye.y * 0.5, r.leap_up))
		var nh := game.world.ground(next)
		if nh - h > 1.1 * maxf(0.12, Vector2(next.x - pos.x, next.z - pos.z).length()) and _leap < 0.0: next = pos.lerp(next, 0.3)  # steep banks slow you
		pos = next
		if _leap >= 0.0: arc = sin(clampf(_leap / r.leap_time, 0.0, 1.0) * PI) * r.leap_up
		elif r.moves == "hop" and vel.length() > 0.04: arc = maxf(0.0, sin(body._phase * TAU)) * 0.02
		var floor_ := maxf(game.world.ground(pos), -eye.y * 0.72)
		_y = clampf(lerpf(_y, floor_, minf(1.0, dt * 14.0)), floor_ - eye.y * 0.12, floor_ + maxf(eye.y * 0.8, 0.05))
		pos.y = _y + arc
	_draw_body(dt, arc)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_sense()

func _needs(dt: float, a: Dictionary, sprint: bool, moving: bool) -> void:
	var day := dt / DayCycle.DAY_SECONDS
	a.energy = maxf(0.0, a.energy - day * HUNGER * (4.0 if sprint else (1.3 if moving else 1.0)))
	match r.moves:
		"fish": water = 1.0
		"both": water = minf(1.0, water + dt * 0.1) if swimming else maxf(0.0, water - day * 1.5)
		"hop":
			# a frog drinks through its skin, and dries out in sun and wind
			var sun: float = (1.0 - game.cycle.darkness()) * (0.45 + 0.9 * game.world.land.clearing(game.world.gx(pos.x), game.world.gz(pos.z))) * (1.0 - game.forest.weather.rain * 0.8)
			if _water_near(pos, 0.12): water = minf(1.0, water + dt * 0.12)
			else: water = clampf(water - day * (4.0 * sun - 0.8 * game.cycle.darkness()), 0.0, 1.0)
		_: water = maxf(0.0, water - day * (2.4 if sprint else 0.9))
	var e := game.eco_of(id)
	# wounds close, and poison is used up, but not at once
	if bleeding > 0.0:
		var x := minf(bleeding, dt * (0.010 if sprint else 0.006))
		bleeding = maxf(0.0, bleeding - x)
		e.hurt(id, x, "blood loss")
	if poison > 0.0 and e.animals.has(id):
		var x := minf(poison, dt * 0.012)
		poison = maxf(0.0, poison - x)
		e.hurt(id, x, "poison")
	if a.energy <= 0.0: e.hurt(id, day * 24.0 * 0.15, "hunger")
	if water <= 0.0: e.hurt(id, day * 24.0 * 0.4, "thirst")

func _in_leap(dt: float) -> void:
	_leap += dt
	var t: float = _leap / r.leap_time
	vel = _leap_dir * r.leap * lerpf(0.8, 1.0, growth()) * (1.0 if t < 1.0 else 0.0)
	if not _hit:
		# paws reach down to the ground as well as up to the height of the leap
		var L := body.length
		var front := pos + _leap_dir * L * 0.45
		var eye := pos + Vector3(0, 0.0 if is_fish() else eye_in_body().y, 0)
		var touch := func(n: Wildlife.Actor) -> bool: return (n.pos - pos).dot(_leap_dir) > 0.0 and game.world.clear_way(eye, n.pos + Vector3(0, n.body.length * 0.15, 0))
		var held := func(n: Wildlife.Actor) -> bool: return n == _want and touch.call(n)
		var high := Vector3(front.x, (pos.y if is_fish() else _y) + L * 0.2, front.z)
		var low := front + Vector3(0, L * 0.2, 0)
		var n: Wildlife.Actor = null
		for tries: Array in [[high, held], [low, held], [high, touch], [low, touch]]:
			if n == null: n = game.wildlife.nearest(tries[0], L * 0.85, tries[1])
		if n != null:
			_hit = true
			_strike(n)
			_leap = maxf(_leap, r.leap_time * 0.8)
	if t >= 1.0:
		if not _hit:
			struck.emit("miss", null)
			said.emit("You missed.", 1.2)
		_leap = -1.0
		_want = null
		cool = 0.35 if r.attack in ["bite", "leap", "zigzag"] else 0.9

## A fish moves where it looks, and the river holds it on every side.
func _swim(dt: float) -> void:
	var w := game.world
	var next := pos + vel * minf(dt, 0.2)
	if w.ground(next) > -0.3:
		var along_x := Vector3(next.x, next.y, pos.z)
		var along_z := Vector3(pos.x, next.y, next.z)
		if w.ground(along_x) <= -0.3: next = along_x
		elif w.ground(along_z) <= -0.3: next = along_z
		else: next = Vector3(pos.x, next.y, pos.z)
	next.y = clampf(next.y, w.ground(next) + 0.07, -0.07)
	pos = next
	_y = pos.y

func _draw_body(dt: float, arc: float) -> void:
	var v := vel.length() if is_fish() else Vector2(vel.x, vel.z).length()
	var face := yaw if v < 0.1 * body.length or input.get("forward", 0.0) <= 0.0 else atan2(-vel.x, -vel.z)
	_body_yaw = lerp_angle(_body_yaw, face, minf(1.0, dt * (3.0 if v < 0.1 else 10.0)))
	var swing := 0.25 if is_fish() else 0.7
	_body_yaw = yaw - clampf(angle_difference(_body_yaw, yaw), -swing, swing)   # shoulders follow the eyes
	var high := clampf(arc / maxf(0.01, r.leap_up) * 1.6, 0.0, 1.0) if _leap >= 0.0 else 0.0
	body.speed = v
	body.crouch = crouched
	body.air = high
	body.reach = high if r.attack == "pounce" else (0.6 if _leap >= 0.0 else 0.0)
	body.feed = move_toward(body.feed, 1.0 if _feed > 0.0 else 0.0, dt * 3.0)
	body.turn = clampf(angle_difference(_body_yaw, yaw), -1.0, 1.0)
	body.animate(dt)
	var eye := eye_in_body()
	var ahead := Vector3(-sin(_body_yaw), 0, -cos(_body_yaw))
	var tall := eye.y / 0.42
	_bob += dt * v * 3.4 / maxf(0.2, tall)
	var shake := Vector3(sin(_hurt * 40.0), cos(_hurt * 33.0), 0) * _hurt * _hurt * 0.03 * minf(1.0, body.length)
	var spin := sin(_roll / 1.2 * PI) * 2.2
	if is_fish():
		var tilt := Basis(Vector3.UP, _body_yaw) * Basis(Vector3.RIGHT, clampf(pitch, -0.9, 0.9))
		body.basis = tilt
		body.position = pos - tilt * Vector3(0, eye.y, eye.z)
		camera.position = _keep_clear(pos + shake)
		camera.rotation = Vector3(pitch, yaw, sin(_bob * 0.4) * 0.01 + _hurt * 0.06)
	else:
		_up = _up.lerp(Vector3.UP if swimming else game.world.slope(pos, clampf(body.length * 0.5, 0.03, 0.4)).lerp(Vector3.UP, 0.5), minf(1.0, dt * 12.0) if dt > 0.0 else 1.0).normalized()
		var up := _up
		body.position = pos + ahead * eye.z   # your chest sits just behind your eyes
		body.basis = Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up)
		camera.position = _keep_clear(pos + Vector3(0, eye.y * lerpf(1.0, 0.66, crouched) - body.feed * eye.y * 0.45 + sin(_bob) * 0.007 * tall * minf(v, 5.0), 0) + shake)
		camera.rotation = Vector3(pitch - body.feed * 0.5, yaw, sin(_bob * 0.5) * 0.0035 * minf(v, 5.0) + _hurt * 0.06 + spin)
	var fast: bool = v > r.run * 0.55
	camera.fov = lerpf(camera.fov, r.fov + (9.0 if fast or frenzy > 0.0 else 0.0), minf(1.0, dt * 5.0))

func cover() -> float:
	if frozen: return lerpf(0.92, 0.99, growth())
	if is_fish(): return 0.3 + crouched * 0.3
	if role == "caiman" and swimming: return clampf(0.9 - vel.length() * 0.25, 0.1, 0.9)   # only your eyes are above water
	var closed := 0.15 if game.world.land.clearing(game.world.gx(pos.x), game.world.gz(pos.z)) < 0.2 else 0.0
	return clampf(crouched * 0.75 + closed + (0.3 if role == "frog" else 0.0), 0.0, 0.9)

## How much of your sound others hear.
func loudness() -> float:
	if role == "ocelot" and crouched > 0.5: return lerpf(0.25, 0.05, growth())
	return 0.35 if crouched > 0.5 or is_fish() else 1.0

# ------------------------------------------------------------------ special senses

func _blood(reach: float) -> Array:
	var out := []
	for c: Dictionary in game.wildlife.carcasses:
		if c.pos.distance_to(pos) < reach and game.world.ground(c.pos) < 0.0: out.append(c.pos)
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.pos.distance_to(pos) < reach and (n.a.health < 0.85 or n.bleed > 0.0) and game.world.ground(n.pos) < 0.0: out.append(n.pos)
	return out

func _sense() -> void:
	sensed = []
	var reach: float = {"frog": 6.0, "piranha": 45.0, "tapeti": 36.0, "ocelot": 0.0, "caiman": 30.0, "jaguar": 48.0}[role] * lerpf(0.6, 1.0, growth())
	if role == "piranha":
		for p: Vector3 in _blood(reach): sensed.append({"pos": p, "power": 1.0 - p.distance_to(pos) / reach, "kind": "blood"})
		return
	var wind: Vector2 = game.forest.weather.wind
	for n: Wildlife.Actor in game.wildlife.actors:
		var d := n.pos.distance_to(pos)
		if _roar > 0.0 and d < 50.0:
			sensed.append({"pos": n.pos, "power": 1.0, "kind": "fear"})
			continue
		if d > reach: continue
		var v := n.vel.length()
		var near := 1.0 - d / reach
		match role:
			"frog": if v > 0.05: sensed.append({"pos": n.pos, "power": near, "kind": "move"})
			"tapeti": if v > 0.15 or n.body.feed > 0.5: sensed.append({"pos": n.pos, "power": near, "kind": "sound"})
			"caiman": if v > 0.05 and _water_near(n.pos, 1.0): sensed.append({"pos": n.pos, "power": near, "kind": "ripple"})
			"jaguar":
				var blow := wind.normalized().dot(Vector2(pos.x - n.pos.x, pos.z - n.pos.z).normalized())
				if blow > 0.2: sensed.append({"pos": n.pos, "power": near * blow, "kind": "scent"})
