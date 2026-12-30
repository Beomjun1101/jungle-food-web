class_name Game
extends Node3D
## Holds the running world together: land, ecosystem, animals, sky and you.

signal died(why: String)
signal said(text: String, seconds: float)
signal news(text: String)
signal made_sound(name: String)
signal met(kind: String, first: bool)

var web: FoodWeb
var land: Land
var forest: Forest
var world: World
var wildlife: Wildlife
var bugs: Bugs
var shoals: Shoals
var smalls: SmallAnimals
var atmosphere: Atmosphere
var player: Player
var cycle := DayCycle.new(7.0)
var trails := Trails.new()
var journal: Dictionary = {}      ## species you have met: id -> {"eaten": n}
var rng := RandomNumberGenerator.new()
var _chance := false               ## every new forest gets a weather of its own
var quality := 1
var progress: Progress:
	set(p):
		progress = p
		if not p.news.is_connected(_tell): p.news.connect(_tell)
var errand: Dictionary = {}       ## something to carry: {stage, pos, node}
var dangers := Dangers.new()
## Small, flying and other non-standard bodies in the same saved life.
var field_actor: Variant
var using_field_body := false
var alive := false
var lived := 0.0                  ## game hours of this life
var meals: Array = []
var _chasers: Dictionary = {}     ## hunters that run after you now
var _escapes: Dictionary = {}     ## hunters you got away from, and when
var _unseen := 0.0
var _home := Vector2.INF          ## middle of the water you hold
var last_attacker := {"group": "", "name": ""}

func _tell(t: String) -> void: news.emit(t)

## luck: leave it out for a different life each time; tests give a number to repeat one.
func setup(world_seed: int, q: int, luck := -1) -> void:
	quality = q
	if luck >= 0: rng.seed = luck
	else: rng.randomize()
	web = FoodWeb.load_file("res://data/food_web.json")
	land = Land.new(world_seed)
	forest = Forest.new(web, land, world_seed)
	_chance = luck < 0
	if _chance: forest.new_sky(randi())
	forest.hour = cycle.hour
	world = World.new()
	add_child(world)
	world.setup(land, web, q, forest)
	wildlife = Wildlife.new()
	add_child(wildlife)
	wildlife.setup(world, forest, rng.randi())
	wildlife.limit = [18, 30, 44][q]
	wildlife.happened.connect(_on_wild)
	bugs = Bugs.new()
	add_child(bugs)
	bugs.setup(self)
	shoals = Shoals.new()
	add_child(shoals)
	shoals.setup(self)
	smalls = SmallAnimals.new()
	add_child(smalls)
	smalls.setup(self)
	player = Player.new()
	player.game = self
	add_child(player)
	trails.setup(self)
	add_child(trails)
	dangers.setup(self)
	add_child(dangers)
	player.said.connect(func(t: String, s: float) -> void: said.emit(t, s))

func headless_setup(world_seed: int) -> void:
	setup(world_seed, 0, 1)
	progress = practise("ocelot")
	begin()

## A grown animal to try out. Nothing is won or lost.
func practise(r: String) -> Progress:
	var p := Progress.new()
	p.practice = true
	p.begin(r)
	p.open_quests()
	return p

## How good a place is to begin a life, for each way of living.
func _suits(r: Dictionary, x: float, z: float) -> float:
	var h := land.height(x, z) - world.tide
	var open := land.clearing(x, z)
	match r.moves:
		"fish": return -INF if h > -0.9 else -absf(h + 1.5) * 0.3 + (0.8 if open > 0.35 else 0.0) + (0.5 if land.height(x + 7.0, z) > h + 0.5 or land.height(x - 7.0, z) > h + 0.5 or land.height(x, z + 7.0) > h + 0.5 or land.height(x, z - 7.0) > h + 0.5 else 0.0)        # near a bank, where weeds stand
		"both":
			if h < -0.1 or h > 0.35: return -INF
			# A flooded hollow can have the same height as a bank but no fish or swimming room.
			var depth := _river_side(Vector2(x, z))
			return (3.0 if depth != Vector2.ZERO else 1.0) - open * 0.3
	if h < 0.5: return -INF
	var near_water := 0.0
	for k in 8: if land.height(x + cos(k * 0.785) * 28.0, z + sin(k * 0.785) * 28.0) < world.tide: near_water = 1.0
	return near_water + (open * 0.6 if r.kind == "sylvilagus_brasiliensis" else -open) - absf(h - 1.4) * 0.3

## Look for a short route into water deep enough for a school of fish.
func _river_side(spot: Vector2) -> Vector2:
	for k in 12:
		var way := Vector2.from_angle(k * TAU / 12.0)
		var q := spot + way * 9.0
		if land.height(q.x, q.y) - world.tide >= -0.9: continue
		var mid := spot.lerp(q, 0.5)
		if land.height(mid.x, mid.y) - world.tide < -0.25: return way
	return Vector2.ZERO

## Finds a fitting place and starts a life there.
func begin() -> void:
	var role: Dictionary = Roles.ALL[progress.role]
	_find_home(role)
	player.yaw = rng.randf() * TAU
	if role.moves == "both":
		var way := _river_side(world.global_xz(player.pos))
		if way != Vector2.ZERO: player.yaw = atan2(-way.x, -way.y)
	var a := eco().add_animal(progress.role, true)
	a.kind = role.kind
	a.energy = 0.62
	player.dress(a)
	_start(role)

func _find_home(role: Dictionary) -> void:
	var spot := Vector2.ZERO
	var best := -INF
	for i in 1200:
		if i > 260 and best > -INF and (role.moves != "both" or best >= 2.0): break
		var p := Vector2(rng.randf_range(-220, 220), rng.randf_range(-220, 220)) * (1.0 + i / 260) + world.global_xz(player.pos)
		var v := _suits(role, p.x, p.y) + rng.randf() * 0.3
		if v > best:
			best = v
			spot = p
	player.pos = Vector3(spot.x - world.origin.x * World.SHIFT, 0, spot.y - world.origin.y * World.SHIFT)
	var move := world.recentre(player.pos)
	player.pos += move
	wildlife.shift(move)
	world.focus(player.pos, true)
	world.river._mid = Vector2.INF
	if role.moves != "fish": player.pos = world.push_out(player.pos, 0.4)
	player.pos.y = world.ground(player.pos) * (0.5 if role.moves == "fish" else 1.0)

func _start(role: Dictionary) -> void:
	player.vel = Vector3.ZERO
	player.input = {}
	wildlife.appear = Vector2(role.near, role.far)
	wildlife.hunters = web.eaten_by(progress.role).map(func(l: Dictionary) -> String: return l.eater)
	wildlife.invite = web.eaten_by(progress.role).map(func(l: Dictionary) -> String: return l.eater) + web.eats(progress.role).map(func(l: Dictionary) -> String: return l.food).filter(func(f: String) -> bool: return not eco().pools.has(f))
	_chasers = {}
	_escapes = {}
	_unseen = 0.0
	_home = Vector2.INF
	_drop_errand()
	trails.forget()
	dangers.clear()
	alive = true
	lived = 0.0
	last_attacker = {"group": "", "name": ""}
	meals = []

## Takes you and every body out of the picture. The forest itself stays as it is.
func _clear() -> void:
	var e := forest.home_of(player.id)
	if e != null and e.animals[player.id].player: e.take_out(player.id)
	wildlife.leave_all()
	wildlife.forget_dead()
	_drop_errand()
	alive = false

func live_again() -> void:
	_clear()
	begin()

# ------------------------------------------------------------------ a life put away and taken up again

func state() -> Dictionary: return LifeState.take(self)
func resume(d: Dictionary) -> bool: return LifeState.give(self, d.get("life", d), d.get("forest_itself"))

## Puts your whole life away, with its forest, while you do something else.
func park() -> Dictionary:
	var kept := {"life": LifeState.take(self, false), "forest_itself": forest}
	if using_field_body and field_actor != null: field_actor.release()
	_clear()
	return kept

## Another forest of the same land, for practice. What happens there stays there.
func fresh() -> void:
	_clear()
	cycle.hour = 7.0
	journal = {}
	var f := Forest.new(web, land, land.seed_value)
	if _chance: f.new_sky(randi())
	use_forest(f)

## The forest as it was before practice, when no life waits there.
func come_back(kept: Dictionary) -> void:
	_clear()
	cycle.hour = LifeState.num(LifeState.part(kept.life, "world"), "hour", 6.5)
	use_forest(kept.forest_itself)
	var previous := LifeState.part(kept.life, "player")
	var prior := LifeState.part(kept.life, "world")
	if prior.get("origin") is Vector2i:
		var delta: Vector2i = prior.origin - world.origin
		world.recentre(Vector3(delta.x,0,delta.y) * World.SHIFT)
	player.pos = Vector3(LifeState.num(previous,"x",0) - world.origin.x * World.SHIFT, LifeState.num(previous,"y",0), LifeState.num(previous,"z",0) - world.origin.y * World.SHIFT)
	player.yaw = LifeState.num(previous,"yaw",0)
	player.pitch = LifeState.num(previous,"pitch",0)
	world.focus(player.pos, true)
	player.camera.position = player.pos + Vector3.UP * 0.55
	player.camera.rotation = Vector3(player.pitch,player.yaw,0.0)

## Your last life is over, but its forest goes on, and your next life begins near there.
func leave_behind(d: Dictionary) -> void: LifeState.after_death(self, d)

func use_forest(f: Forest) -> void:
	forest = f
	world.forest = f
	wildlife.forest = f
	_water_moves()

## The river rises and falls. The picture holds the water still and moves everything that stands on land.
func _water_moves() -> void:
	var up := world.set_tide(forest.sky.level())
	if up == 0.0: return
	var move := Vector3(0, -up, 0)
	if not player.swimming:
		player.pos += move
		player._y -= up
		player.camera.position += move
		if player.body != null: player.body.position += move
	if player._feed_at != Vector3.INF: player._feed_at += move
	wildlife.shift(move, true)
	bugs.shift(move); shoals.shift(move); smalls.shift(move)
	dangers.shift(move)
	if not errand.is_empty(): errand.pos += move; errand.node.position += move

## Rise to an animal of the next rank, if your quests are done.
func become(r: String) -> bool:
	if r not in progress.options(): return false
	progress.rise(r)
	live_again()
	return true

func eco() -> Ecosystem: return forest.region_at(world.global_xz(player.pos))

## The region that holds an animal (you change region as you walk).
func eco_of(id: int) -> Ecosystem:
	var here := eco()
	if here.animals.has(id): return here
	for r: Ecosystem in forest.regions.values():
		if r.animals.has(id):
			here.put_in(r.take_out(id))
			return here
	return here

func meet(kind: String, eaten := false) -> void:
	if kind == "": return
	var first := not journal.has(kind)
	if first: journal[kind] = {"eaten": 0}
	if first or not eaten: journal[kind]["seen"] = int(journal[kind].get("seen", 0 if first else 1)) + 1
	if eaten:
		journal[kind].eaten += 1
		meals.append(kind)
	met.emit(kind, first)

## Jumps forward to an hour of the day. The animals' clocks move too.
func skip_to(hour: float) -> void:
	var ahead := fposmod(hour - cycle.hour, 24.0)
	cycle.hour = fposmod(hour, 24.0)
	forest.hour += ahead
	if progress != null: progress.skipped()
	for r: Ecosystem in forest.regions.values(): r.hour += ahead

func set_quality(q: int) -> void:
	quality = q
	world.quality = q
	wildlife.limit = [18, 30, 44][q]
	if atmosphere != null: atmosphere.set_quality(q)

func _on_wild(what: String, d: Dictionary) -> void:
	if what == "attacked" and alive and not using_field_body:
		var n: Wildlife.Actor = d.by
		var e := eco_of(player.id)
		player.hurt()
		last_attacker = {"group": n.a.species, "name": n.kind.name}
		meet(n.a.kind)
		progress.note("bitten", {})
		var force: float = d.force
		dangers.warn(n.pos)
		if player.role == "frog" and not web.has_trait(n.a.species, "toxin_resistant"):
			# one bite is a lesson: the poison burns, and the hunter lets go
			force *= lerpf(0.7, 0.3, progress.growth) * (0.4 if player.slick > 0.0 else 1.0)
			n.eco.hurt(n.id, lerpf(0.2, 0.45, progress.growth), "poison")
			player._shake_off(n)
			if e.animals[player.id].health > force: progress.note("poisoned", {})
		var health: float = e.animals[player.id].health
		if health - force <= 0.0: e.kill(player.id, n.a.species)
		else:      # a quarter of the harm comes later, as blood
			e.hurt(player.id, force * 0.75, n.a.species)
			player.bleeding += force * 0.25
		if not e.animals.has(player.id): _end(n.a.species)

func _end(why: String) -> void:
	if not alive: return
	alive = false
	progress.died()
	_drop_errand()
	player.input = {}
	died.emit(why)

func step(dt: float) -> void:
	dt = minf(dt, 0.25)
	if alive and not eco_of(player.id).animals.has(player.id):
		var e := eco()
		var why := "hunger"
		for i in range(e.events.size() - 1, -1, -1):
			if e.events[i].kind == "death" and e.events[i].a == player.role:
				why = e.events[i].b
				break
		_end(why)
	_water_moves()
	if alive: player.step(dt)
	var move := world.recentre(player.pos)
	if move != Vector3.ZERO:
		player._let_go()
		player.pos += move
		player.camera.position += move
		player.body.position += move
		if player._feed_at != Vector3.INF: player._feed_at += move
		for s: Dictionary in player.sensed: s.pos += move
		wildlife.shift(move)
		bugs.shift(move); shoals.shift(move); smalls.shift(move)
		dangers.shift(move)
		if not errand.is_empty(): errand.pos += move; errand.node.position += move
	world.focus(player.pos)
	world.river.step(dt, player.pos, forest.weather)
	cycle.step(dt)
	var hours := dt * 24.0 / DayCycle.DAY_SECONDS
	lived += hours if alive else 0.0
	forest.work(world.global_xz(player.pos), hours)
	wildlife.hour = cycle.hour
	_thunder(dt)
	wildlife.light = 1.0 - cycle.darkness() * 0.9
	wildlife.player = {"on": alive, "id": player.id, "species": player.role, "pos": player.pos, "speed": Vector2(player.vel.x, player.vel.z).length(), "crouch": player.crouched, "cover": player.cover(), "eye": player.mouth_eye().y - player.pos.y, "length": player.body.length, "loud": player.loudness(),
		"mass": eco().mass(player.animal()) if alive and eco_of(player.id).animals.has(player.id) else 1.0}
	wildlife.step(dt, player.pos, player.fwd())
	var moving := wildlife.wakes(player.pos)
	if alive and player.swimming:
		var mine := River.wake(world, player.pos, player.yaw, Vector2(player.vel.x, player.vel.z), player.body)
		if not mine.is_empty(): moving.append(mine)
	world.river.part(moving)
	bugs.step(dt)
	shoals.step(dt)
	smalls.step(dt)
	_drops(dt)
	dangers.step(dt)
	trails.step(dt)
	if alive: _deeds(dt, hours)
	_notice(dt)
	if atmosphere != null: atmosphere.flash = _flash
	if atmosphere != null: atmosphere.apply(cycle, forest.weather, player.r.night, player.is_fish(), player.r.colour)

signal thunder(far: float)
var _flash := 0.0
var _bolt := 4.0
## Lightning over the canopy. The sound comes later, by its distance.
func _thunder(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * (3.0 if _flash > 0.35 else 0.9))
	if forest.weather.storm < 0.4: return
	_bolt -= dt
	if _bolt > 0.0: return
	_bolt = rng.randf_range(5.0, 22.0) / forest.weather.storm
	var far := rng.randf_range(300.0, 3500.0)
	_flash = lerpf(1.0, 0.25, far / 3500.0)
	thunder.emit(far)

## Watches for the deeds that quests ask for and that no single action shows.
func _deeds(dt: float, hours: float) -> void:
	progress.tick(hours, cycle.darkness() > 0.02)
	if player.role == "frog": progress.note("moved", {"amount": player.vel.length() * dt})
	var now := {}
	var passing := false
	for n: Wildlife.Actor in wildlife.actors:
		if n.hunting and n.other is String and n.brain.state == AnimalBrain.CHARGE: now[n.id] = n.kind.name
		elif n.pos.distance_to(player.pos) < 12.0 and not web.link(n.a.species, player.role).is_empty() and n.life == Wildlife.Life.GROUND and not (n.hunting and n.other is String): passing = true
	for id: int in _chasers:
		if now.has(id) or lived - _escapes.get(id, -99.0) < 0.6: continue
		_escapes[id] = lived
		said.emit("You got away from the %s." % _chasers[id].to_lower(), 3.0)
		progress.note("escaped", {})
	_chasers = now
	_unseen = _unseen + dt if passing and player.frozen else 0.0
	if _unseen > 3.0:
		_unseen = -20.0
		progress.note("unnoticed", {})
	if player.role == "caiman":
		var here := world.global_xz(player.pos)
		if _home == Vector2.INF: _home = here
		if here.distance_to(_home) > 60.0:
			_home = here
			progress.note("left", {})
		if player.swimming or player._water_near(player.pos, 2.0): progress.note("held", {"amount": hours})     # only water can be held
	_carry()

# Father poison frogs really carry their tadpoles, one by one, on their backs to tiny pools
# in fallen leaves and hollow wood, where no fish can eat them.
func _carry() -> void:
	if not progress.active("tadpole"): return
	if errand.is_empty():
		_errand(0, 1.5, 4.0)
		return
	if Vector2(errand.pos.x - player.pos.x, errand.pos.z - player.pos.z).length() > (0.12 if errand.stage == 0 else 0.22): return
	if errand.stage == 0:
		said.emit("The tadpole climbs on your back. Find the small pool.", 5.0)
		_errand(1, 8.0, 22.0)
	else:
		_drop_errand()
		progress.note("delivered", {})

func _errand(stage: int, near: float, far: float) -> void:
	_drop_errand()
	var at := player.pos
	for i in 60:
		at = player.pos + Vector3(rng.randf_range(near, far), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		if world.ground(at) > 0.1 and world.push_out(at, 0.3) == at: break
	_errand_at(stage, at)

func _errand_at(stage: int, at: Vector3) -> void:
	_drop_errand()
	at.y = world.ground(at)
	var node := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	if stage == 0:
		var drop := SphereMesh.new()
		drop.radius = 0.006
		drop.height = 0.009
		m.albedo_color = Color(0.03, 0.025, 0.02)
		drop.material = m
		node.mesh = drop
	else:
		var pool := CylinderMesh.new()
		pool.top_radius = 0.17
		pool.bottom_radius = 0.13
		pool.height = 0.03
		m.albedo_color = Color(0.035, 0.028, 0.015)
		m.metallic_specular = 0.9
		pool.material = m
		node.mesh = pool
		var rim := MeshInstance3D.new()     # the dry leaf base that holds the water
		var ring := TorusMesh.new()
		ring.inner_radius = 0.165
		ring.outer_radius = 0.20
		var leaf := StandardMaterial3D.new()
		leaf.albedo_color = Color(0.23, 0.14, 0.07)
		leaf.roughness = 0.9
		ring.material = leaf
		rim.mesh = ring
		rim.position.y = 0.012
		rim.scale = Vector3(1.0, 0.8, 1.0)
		node.add_child(rim)
		node.scale = Vector3(1.5, 1.0, 0.85)
	m.roughness = 0.06
	node.position = at + Vector3(0, 0.008, 0)
	add_child(node)
	errand = {"stage": stage, "pos": at, "node": node}

func _drop_errand() -> void:
	if errand.has("node"): errand.node.queue_free()
	errand = {}

var _look := 0.0
## Seeing an animal clearly adds it to your field guide.
## The water is full of life too small to see. You meet it when you drink, or breathe the water as a fish.
var _drop := 20.0
func _drops(dt: float) -> void:
	if not alive or not player.is_fish(): return
	_drop -= dt
	if _drop <= 0.0:
		_drop = 45.0
		meet_in_water()

func meet_in_water() -> void:
	var tiny := []
	for g: String in ["algae", "rivermicrobes"]:
		if eco().biomass(g) < 0.05: continue
		for k: String in eco().mix[g]: if TinyShapes.place_of(k) == "lens": tiny.append(k)
	if not tiny.is_empty(): meet(tiny[rng.randi() % tiny.size()])

func _notice(dt: float) -> void:
	_look -= dt
	if _look > 0.0 or not alive: return
	_look = 0.4
	var eye := player.camera.position
	for n: Wildlife.Actor in wildlife.actors:
		if n.noted: continue
		var d := n.pos - eye
		if d.length() < 5.0 + n.body.length * 16.0 and d.normalized().dot(player.fwd()) > 0.75 and world.clear_view(eye, n.pos + Vector3(0, 0.2, 0)):
			n.noted = true
			meet(n.a.kind)
