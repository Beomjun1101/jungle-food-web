class_name Player
extends Node3D
## You: one ocelot, seen through its own eyes. The body below you is the same body others see.

signal said(text: String, seconds: float)
signal caught(n: Wildlife.Actor)

const STALK := 0.9
const WALK := 2.2
const SPRINT := 9.5
const EYE := 0.42
const HUNGER := 0.8               ## part of a full stomach used in one day at rest; the ecosystem adds a little
const BITE := 0.15                ## a crab or a few insects, as part of a day's food

var game: Game
var id := 0
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var vel := Vector3.ZERO
var input: Dictionary = {}        ## forward, side, sprint, crouch
var stamina := Stamina.new()
var swimming := false
var cool := 0.0
var body: AnimalBody
var camera := Camera3D.new()
var crouched := 0.0
var _leap := -1.0                 ## seconds into a pounce, -1 when on the ground
var _leap_dir := Vector3.FORWARD
var _hit := false
var _feed := 0.0
var _bob := 0.0
var _body_yaw := 0.0
var _y := 0.0
var _hurt := 0.0
var _places: Array = []           ## where you searched for small food lately
var _clock := 0.0

func animal() -> Dictionary: return game.eco_of(id).animals.get(id, {"health": 0.0, "energy": 0.0, "quick": 1.0, "species": "ocelot", "size": 1.0})

func dress(a: Dictionary) -> void:
	if body != null: body.queue_free()
	id = a.id
	body = AnimalBody.make(a.kind, a)
	add_child(body)
	# your own head would block your eyes
	body.wear()
	if camera.get_parent() == null:
		add_child(camera)
		camera.fov = 64
		camera.near = 0.02
		camera.far = 420
		camera.current = true
	stamina = Stamina.new()
	_y = pos.y
	_body_yaw = yaw

func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

func pounce() -> void:
	if _leap >= 0.0 or cool > 0.0 or swimming: return
	if not stamina.spend(0.22):
		said.emit("Too tired to pounce. Rest a moment.", 2.0)
		return
	_leap = 0.0
	_hit = false
	_leap_dir = fwd()
	_feed = 0.0

func bite_or_eat() -> void:
	if _feed > 0.0 or _leap >= 0.0: return
	if swimming:
		said.emit("You cannot eat while you swim.", 2.0)
		return
	if animal().energy > 0.97:
		said.emit("You are full.", 2.0)
		return
	for c: Dictionary in game.wildlife.carcasses:
		if c.pos.distance_to(pos) < 1.6 + c.body.length * 0.3:
			_eat_carcass(c)
			return
	var close := game.wildlife.nearest(pos + fwd() * 0.5, 0.9, func(n: Wildlife.Actor) -> bool: return n.pos.y < pos.y + 1.0)
	if close != null and game.eco_of(id).can_eat(id, close.id):
		_strike(close)
		return
	var here := game.world.global_xz(pos)
	_places = _places.filter(func(x: Array) -> bool: return _clock - x[1] < 300.0)
	for x: Array in _places:
		if x[0].distance_to(here) < 7.0:
			said.emit("You have searched here. Move on.", 2.5)
			return
	var e := game.eco_of(id)
	for l: Dictionary in game.web.eats("ocelot"):
		if not e.pools.has(l.food) or l.food == "carrion" or e.biomass(l.food) < 0.05: continue
		var wet: bool = "water" in game.web.species[l.food].habitats
		if wet and not _by_water(): continue
		if e.eat_pool(id, l.food, BITE):
			_places.append([here, _clock])
			_feed = 2.5
			var k := e._pick_kind(l.food)
			game.meet(k, true)
			said.emit("You eat: %s" % game.web.kinds[k].name, 3.0)
			return
	said.emit("Nothing to eat here. Look for prey, remains, or crabs at the water.", 3.0)

func _by_water() -> bool:
	for k in 8: if game.world.ground(pos + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * 1.5) < 0.05: return true
	return false

func _eat_carcass(c: Dictionary) -> void:
	var a := animal()
	var full: float = game.eco_of(id).daily_need(a) * float(game.web.species.ocelot.reserve_days)
	var kg := minf(c.kg, full * (1.0 - a.energy))
	if kg <= 0.001:
		said.emit("You are full.", 2.0)
		return
	c.kg -= kg
	a.energy = minf(1.0, a.energy + kg / full)
	var e := game.eco_of(id)
	e.pools["carrion"] = maxf(0.0, e.pools["carrion"] - kg)
	e._add_flow("ocelot", c.species, kg)
	_feed = 3.5
	said.emit("You eat from the %s." % game.web.kinds[c.kind].name.to_lower(), 3.0)

func _strike(n: Wildlife.Actor) -> void:
	var e := game.eco_of(id)
	if not e.can_eat(id, n.id):
		var l := game.web.link("ocelot", n.a.species)
		said.emit("%s is not prey for an ocelot." % n.kind.name if l.is_empty() else "%s is too big or too strong for you." % n.kind.name, 3.0)
		n.brain.alarm = 1.0
		return
	if game.rng.randf() < e.attack_risk("ocelot", n.a.species):
		var hit := game.rng.randf_range(0.10, 0.28)
		e.hurt(id, hit, n.a.species)
		hurt()
		said.emit("The %s fights back!" % n.kind.name.to_lower(), 3.0)
	if game.rng.randf() < clampf(0.86 * animal().quick / n.a.quick, 0.3, 0.97):
		var before: float = animal().health
		if e != n.eco: n.eco.take_out(n.id); e.put_in(n.a); n.eco = e
		if e.eat_animal(id, n.id):
			game.wildlife.struck(n)
			_feed = 3.0
			caught.emit(n)
			if animal().health < before - 0.05:
				hurt()
				said.emit("Poison! The %s carries toxins in its skin." % n.kind.name.to_lower(), 5.0)
			else: said.emit("You caught: %s" % n.kind.name, 4.0)
	else:
		n.brain.alarm = 1.0
		n.vel = -fwd().rotated(Vector3.UP, game.rng.randf_range(-1, 1)) * n.fast * 0.7
		said.emit("It slipped away.", 2.0)

func hurt() -> void: _hurt = 1.0

func step(dt: float) -> void:
	_clock += dt
	cool = maxf(0.0, cool - dt)
	_hurt = maxf(0.0, _hurt - dt * 1.3)
	_feed = maxf(0.0, _feed - dt)
	var a := animal()
	var w := game.world
	var h := w.ground(pos)
	swimming = h < -0.32 and _leap < 0.0
	var f: float = input.get("forward", 0.0)
	var s: float = input.get("side", 0.0)
	var wish := (fwd() * f + Vector3(cos(yaw), 0, -sin(yaw)) * s).limit_length(1.0)
	var sprint: bool = input.get("sprint", false) and f > 0.1 and not stamina.exhausted and not swimming and _leap < 0.0
	var crouch: bool = input.get("crouch", false) and not sprint
	if _leap < 0.0 and cool <= 0.0: stamina.step(dt, sprint and wish.length() > 0.1)   # no rest while you land
	a.energy = maxf(0.0, a.energy - dt / DayCycle.DAY_SECONDS * HUNGER * (4.0 if sprint else (1.3 if wish.length() > 0.1 else 1.0)))
	if a.energy <= 0.0: game.eco_of(id).hurt(id, dt * 24.0 / DayCycle.DAY_SECONDS * 0.15, "hunger")   # weak within hours
	crouched = move_toward(crouched, 1.0 if crouch else 0.0, dt * 4.0)
	# a hungry or wounded cat is slower
	var fit := lerpf(0.72, 1.0, clampf(minf(a.energy * 4.0, a.health * 1.6), 0.0, 1.0)) * float(a.quick)
	var top := (SPRINT if sprint else (STALK if crouch else WALK)) * fit * (1.0 - 0.45 * maxf(0.0, -f)) * (0.5 if swimming else 1.0)
	if sprint: _feed = 0.0      # danger comes before dinner
	if _feed > 0.0: top = 0.0
	if _leap >= 0.0:
		_leap += dt
		var t := _leap / 0.62
		vel = _leap_dir * 8.4 * (1.0 if t < 1.0 else 0.0)
		if not _hit:
			# paws reach down to the ground as well as up to the height of the leap
			var paws := pos + _leap_dir * 0.45
			var n := game.wildlife.nearest(Vector3(paws.x, _y + 0.2, paws.z), 0.85)
			if n == null: n = game.wildlife.nearest(paws + Vector3(0, 0.2, 0), 0.85)
			if n != null:
				_hit = true
				_strike(n)
				_leap = maxf(_leap, 0.5)
		if t >= 1.0:
			_leap = -1.0
			cool = 0.9
	else: vel = vel.lerp(wish * top, minf(1.0, dt * (5.0 if sprint else 9.0)))
	var next := pos + vel * minf(dt, 0.2)
	next = w.push_out(next, 0.20)
	var nh := w.ground(next)
	if nh - h > 1.1 * maxf(0.12, Vector2(next.x - pos.x, next.z - pos.z).length()) and _leap < 0.0: next = pos.lerp(next, 0.3)  # steep banks slow you
	pos = next
	var arc := sin(clampf(_leap / 0.62, 0.0, 1.0) * PI) * 0.75 if _leap >= 0.0 else 0.0
	_y = lerpf(_y, maxf(w.ground(pos), -0.30), minf(1.0, dt * 14.0))
	pos.y = _y + arc
	_draw_body(dt, arc)

func _draw_body(dt: float, arc: float) -> void:
	var v := Vector2(vel.x, vel.z).length()
	var face := yaw if v < 0.1 or input.get("forward", 0.0) <= 0.0 else atan2(-vel.x, -vel.z)
	_body_yaw = lerp_angle(_body_yaw, face, minf(1.0, dt * (3.0 if v < 0.1 else 10.0)))
	_body_yaw = yaw - clampf(angle_difference(_body_yaw, yaw), -0.7, 0.7)   # shoulders follow the eyes
	body.speed = v
	body.crouch = crouched
	body.air = clampf(arc / 0.4, 0.0, 1.0)
	body.reach = clampf(arc / 0.3, 0.0, 1.0)
	body.feed = move_toward(body.feed, 1.0 if _feed > 0.0 else 0.0, dt * 3.0)
	body.turn = clampf(angle_difference(_body_yaw, yaw), -1.0, 1.0)
	body.animate(dt)
	var up := game.world.land.normal(game.world.gx(pos.x), game.world.gz(pos.z)).lerp(Vector3.UP, 0.5).normalized()
	var ahead := Vector3(-sin(_body_yaw), 0, -cos(_body_yaw))
	# the neck sits just behind your eyes
	body.position = pos - ahead * 0.36
	body.basis = Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up)
	_bob += dt * v * 3.4
	var shake := Vector3(sin(_hurt * 40.0), cos(_hurt * 33.0), 0) * _hurt * _hurt * 0.03
	var eye := EYE * lerpf(1.0, 0.66, crouched) - body.feed * 0.20
	camera.position = pos + Vector3(0, eye + sin(_bob) * 0.007 * minf(v, 5.0), 0) + shake
	camera.rotation = Vector3(pitch - body.feed * 0.5, yaw, sin(_bob * 0.5) * 0.0035 * minf(v, 5.0) + _hurt * 0.06)
	camera.fov = lerpf(camera.fov, 64.0 + (9.0 if v > 5.0 else 0.0), minf(1.0, dt * 5.0))

func cover() -> float:
	return clampf(crouched * 0.75 + (0.15 if game.world.land.clearing(game.world.gx(pos.x), game.world.gz(pos.z)) < 0.2 else 0.0), 0.0, 0.9)
