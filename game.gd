class_name Game
extends Node3D
## Holds the running world together: land, ecosystem, animals, sky and you.

signal died(why: String)
signal said(text: String, seconds: float)
signal met(kind: String, first: bool)

var web: FoodWeb
var land: Land
var forest: Forest
var world: World
var wildlife: Wildlife
var atmosphere: Atmosphere
var player: Player
var cycle := DayCycle.new(7.0)
var journal: Dictionary = {}      ## species you have met: id -> {"eaten": n}
var rng := RandomNumberGenerator.new()
var quality := 1
var alive := false
var lived := 0.0                  ## game hours of this life
var meals: Array = []
var last_attacker := {"group": "", "name": ""}

## luck: leave it out for a different life each time; tests give a number to repeat one.
func setup(world_seed: int, q: int, luck := -1) -> void:
	quality = q
	if luck >= 0: rng.seed = luck
	else: rng.randomize()
	web = FoodWeb.load_file("res://data/food_web.json")
	land = Land.new(world_seed)
	forest = Forest.new(web, land, world_seed)
	forest.hour = cycle.hour
	world = World.new()
	add_child(world)
	world.setup(land, web, q, forest)
	wildlife = Wildlife.new()
	add_child(wildlife)
	wildlife.setup(world, forest, rng.randi())
	wildlife.limit = [18, 30, 44][q]
	wildlife.happened.connect(_on_wild)
	player = Player.new()
	player.game = self
	add_child(player)
	player.said.connect(func(t: String, s: float) -> void: said.emit(t, s))
	player.caught.connect(func(n: Wildlife.Actor) -> void: meet(n.a.kind, true))

func headless_setup(world_seed: int) -> void:
	setup(world_seed, 0, 1)
	begin()

## Finds dry ground inside closed forest, close to water, and starts a life there.
func begin() -> void:
	var spot := Vector2.ZERO
	var best := -INF
	for i in 260:
		var p := Vector2(rng.randf_range(-220, 220), rng.randf_range(-220, 220)) + world.global_xz(player.pos)
		var h := land.height(p.x, p.y)
		if h < 0.5: continue
		var near_water := 0.0
		for k in 8: if land.height(p.x + cos(k * 0.785) * 28.0, p.y + sin(k * 0.785) * 28.0) < 0.0: near_water = 1.0
		var v := near_water - land.clearing(p.x, p.y) - absf(h - 1.4) * 0.3 + rng.randf() * 0.3
		if v > best:
			best = v
			spot = p
	player.pos = Vector3(spot.x - world.origin.x * World.SHIFT, 0, spot.y - world.origin.y * World.SHIFT)
	var move := world.recentre(player.pos)
	player.pos += move
	wildlife.shift(move)
	world.focus(player.pos, true)
	player.pos = world.push_out(player.pos, 0.4)
	player.pos.y = world.ground(player.pos)
	player.yaw = rng.randf() * TAU
	player.vel = Vector3.ZERO
	var a := forest.region_at(world.global_xz(player.pos)).add_animal("ocelot", true)
	a.energy = 0.62
	player.dress(a)
	alive = true
	lived = 0.0
	meals = []

func live_again() -> void:
	wildlife.leave_all()
	begin()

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
	if eaten:
		journal[kind].eaten += 1
		meals.append(kind)
	met.emit(kind, first)

## Jumps forward to an hour of the day. The animals' clocks move too.
func skip_to(hour: float) -> void:
	var ahead := fposmod(hour - cycle.hour, 24.0)
	cycle.hour = fposmod(hour, 24.0)
	forest.hour += ahead
	for r: Ecosystem in forest.regions.values(): r.hour += ahead

func set_quality(q: int) -> void:
	quality = q
	world.quality = q
	wildlife.limit = [18, 30, 44][q]
	if atmosphere != null: atmosphere.set_quality(q)

func _on_wild(what: String, d: Dictionary) -> void:
	if what == "attacked" and alive:
		var n: Wildlife.Actor = d.by
		var e := eco_of(player.id)
		player.hurt()
		last_attacker = {"group": n.a.species, "name": n.kind.name}
		meet(n.a.kind)
		said.emit("A %s attacks you! Run or fight." % n.kind.name.to_lower(), 3.0)
		var health: float = e.animals[player.id].health
		if health - d.force <= 0.0: e.kill(player.id, n.a.species)
		else: e.hurt(player.id, d.force, n.a.species)
		if not e.animals.has(player.id): _end(n.a.species)

func _end(why: String) -> void:
	if not alive: return
	alive = false
	player.input = {}
	died.emit(why)

func step(dt: float) -> void:
	dt = minf(dt, 0.25)
	if alive and not eco_of(player.id).animals.has(player.id):
		var e := eco()
		var why := "hunger"
		for i in range(e.events.size() - 1, -1, -1):
			if e.events[i].kind == "death" and e.events[i].a == "ocelot":
				why = e.events[i].b
				break
		_end(why)
	if alive: player.step(dt)
	var move := world.recentre(player.pos)
	if move != Vector3.ZERO:
		player.pos += move
		player.camera.position += move
		wildlife.shift(move)
	world.focus(player.pos)
	cycle.step(dt)
	var hours := dt * 24.0 / DayCycle.DAY_SECONDS
	lived += hours if alive else 0.0
	forest.work(world.global_xz(player.pos), hours)
	wildlife.light = 1.0 - cycle.darkness() * 0.9
	wildlife.player = {"on": alive, "id": player.id, "species": "ocelot", "pos": player.pos, "speed": Vector2(player.vel.x, player.vel.z).length(), "crouch": player.crouched, "cover": player.cover(), "size": 1.0}
	wildlife.step(dt, player.pos, player.fwd())
	_notice(dt)
	if atmosphere != null: atmosphere.apply(cycle, forest.weather, 1.0)

var _look := 0.0
## Seeing an animal clearly adds it to your field guide.
func _notice(dt: float) -> void:
	_look -= dt
	if _look > 0.0 or not alive: return
	_look = 0.4
	var eye := player.pos + Vector3(0, 0.4, 0)
	for n: Wildlife.Actor in wildlife.actors:
		if journal.has(n.a.kind): continue
		var d := n.pos - eye
		if d.length() < 5.0 + n.body.length * 16.0 and d.normalized().dot(player.fwd()) > 0.75 and world.clear_view(eye, n.pos + Vector3(0, 0.2, 0)): meet(n.a.kind)
