class_name Forest
extends RefCounted
## Many ecosystems side by side. Regions near the player live hour by hour; distant ones wait
## and catch up when somebody comes back. Animals walk between neighbours.

const REGION := 500.0
const CATCH_UP_HOURS := 72.0

var web: FoodWeb
var land: Land
var hour := 6.0
var sky: Weather
var weather := {}                ## the same values, shared with every region
var regions: Dictionary = {}  ## awake: Vector2i -> Ecosystem
var migrations := 0
var _asleep: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _day := -1
var _carry := 0.0
var _todo: Array = []
var _written: Dictionary = {}

func _init(w: FoodWeb, l: Land, world_seed: int) -> void:
	web = w
	land = l
	_rng.seed = hash([world_seed, "forest"])
	sky = Weather.new(world_seed)
	weather = sky.now
	_new_day()

## A new forest has its own weather, unlike the land, which is the same for all.
func new_sky(luck: int) -> void:
	sky = Weather.new(luck)
	weather = sky.now

static func key_at(p: Vector2) -> Vector2i:
	return Vector2i((p / REGION).floor())

func region_at(p: Vector2) -> Ecosystem:
	return _wake(key_at(p))

func update(center: Vector2, hours: float) -> void:
	sky.step(hours, fposmod(hour + _carry, 24.0))
	var c := key_at(center)
	for k: Vector2i in regions.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > 1:
			_asleep[k] = regions[k]
			regions.erase(k)
	for dx in range(-1, 2): for dz in range(-1, 2): _wake(c + Vector2i(dx, dz))
	_carry += hours
	while _carry >= 1.0 - 1e-6:
		_carry -= 1.0
		hour += 1.0
		if int(hour / 24.0) != _day: _new_day()
		for r: Ecosystem in regions.values(): _hour_of(r)
		_wander()

## The same, but one region at a time, so the picture never stutters. Call every frame.
func work(center: Vector2, hours: float) -> void:
	sky.step(hours, fposmod(hour + _carry, 24.0))
	_carry += hours
	if not _todo.is_empty():
		var k: Vector2i = _todo.pop_front()
		if regions.has(k): _hour_of(regions[k])
		if _todo.is_empty(): _wander()
		return
	if _carry < 1.0: return
	_carry -= 1.0
	var due := _carry
	_carry = 0.0
	update(center, 0.0)
	_carry = due
	hour += 1.0
	if int(hour / 24.0) != _day: _new_day()
	_todo = regions.keys()

func _hour_of(r: Ecosystem) -> void:
	r.water_stands(sky.level())
	r.step_hours(1.0)

func _wake(k: Vector2i) -> Ecosystem:
	if regions.has(k): return regions[k]
	var r: Ecosystem = _asleep.get(k)
	_asleep.erase(k)
	_written.erase(k)
	if r == null:
		r = Ecosystem.new(web, hash([land.seed_value, k.x, k.y]), land.habitat(Vector2(k) * REGION, REGION))
		r.shared_weather = true
		r.hour = hour
	r.weather = weather
	r.water_stands(sky.level())
	regions[k] = r
	var missed := hour - r.hour
	if missed > 0.0:
		r.hour = hour - minf(missed, CATCH_UP_HOURS)
		r.step_hours(minf(missed, CATCH_UP_HOURS))
	return r

func home_of(id: int) -> Ecosystem:
	for r: Ecosystem in regions.values(): if r.animals.has(id): return r
	return null

func has_animal(id: int) -> bool:
	if home_of(id) != null: return true
	for r: Ecosystem in _asleep.values(): if r.animals.has(id): return true
	return false

## The living state of the forest around you. The land itself, and which species live where, follow from the seed.
func to_dict() -> Dictionary:
	var out := {"hour": hour, "carry": _carry, "luck": _rng.state, "weather": sky.to_dict(), "todo": _todo.duplicate(), "regions": {}, "asleep": {}, "moved": migrations}
	for k: Vector2i in regions: out.regions[k] = regions[k].to_dict()
	var far := _asleep.keys()
	for k: Vector2i in far.slice(-12): 
		if not _written.has(k): _written[k] = _asleep[k].to_dict()      # nothing changes in a sleeping place
		out.asleep[k] = _written[k]

	return out

func load_dict(d: Dictionary) -> void:
	hour = LifeState.num(d, "hour", hour, 0.0, 1e9)
	_carry = LifeState.num(d, "carry", 0.0, 0.0, 24.0)
	migrations = int(LifeState.num(d, "moved", 0, 0))
	if d.get("luck") is int: _rng.state = d.luck
	_day = int(hour / 24.0)
	var w := LifeState.part(d, "weather")
	sky.load_dict(w)
	var taken := {}
	for group: String in ["regions", "asleep"]:
		var all := LifeState.part(d, group)
		for k: Variant in all:
			if not (k is Vector2i and all[k] is Dictionary) or regions.has(k) or _asleep.has(k): continue
			var r := Ecosystem.new(web, hash([land.seed_value, k.x, k.y]), land.habitat(Vector2(k) * REGION, REGION))
			r.shared_weather = true
			r.load_dict(all[k], taken)
			r.weather = weather
			if group == "regions": regions[k] = r
			else: _asleep[k] = r
	_todo = LifeState.list(d, "todo").filter(func(k: Variant) -> bool: return k is Vector2i and regions.has(k))

func _new_day() -> void:
	_day = int(hour / 24.0)

## Hungry or crowded animals leave for a neighbour with more room.
## A resident can patrol outside its home. Move the actual animal, never its
## player or an on-screen actor. Residents return from adjacent territories
## before a region recruits another one from the surrounding forest.
func _patrol() -> void:
	var moved := {}
	for k: Vector2i in regions:
		var a: Ecosystem = regions[k]
		for sp: String in Ecosystem.Population.RANGE:
			var n := a.population(sp)
			if n == 0: continue
			var surplus: bool = n > a.limits[sp].min
			if _rng.randf() > (0.38 if surplus else 0.07): continue
			var id: int = a._by_species[sp][_rng.randi() % n]
			if moved.has(id) or a.animals[id].held: continue
			var first := _rng.randi() % 4
			for i in 4:
				var other: Vector2i = k + [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN][(first + i) % 4]
				if not regions.has(other): continue
				var b: Ecosystem = regions[other]
				if b.limits[sp].max == 0 or b.population(sp) > 0: continue
				if surplus and b.limits[sp].min == 0: continue
				b.put_in(a.take_out(id))
				moved[id] = true
				migrations += 1
				break

	# A vacancy does not mean a death. Count the whole neighbourhood first.
	for sp: String in Ecosystem.Population.RANGE:
		var short := 0
		var openings := []
		for r: Ecosystem in regions.values():
			var lack: int = r.limits[sp].min - r.population(sp)
			short += lack
			if lack > 0: openings.append(r)
		if short <= 0 or openings.is_empty() or _rng.randf() >= minf(0.5, 0.045 * short): continue
		var home: Ecosystem = openings[_rng.randi() % openings.size()]
		var immigrant := home.add_animal(sp)
		immigrant.age = web.species[sp].lifespan_days * 0.2
		home.arrivals += 1
		home._event("arrival", sp)

func _wander() -> void:
	_patrol()
	for k: Vector2i in regions:
		if _rng.randf() > 0.35: continue
		var to: Vector2i = k + [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN][_rng.randi() % 4]
		if not regions.has(to): continue
		var a_home: Ecosystem = regions[k]
		var b_home: Ecosystem = regions[to]
		if a_home.animals.is_empty(): continue
		var ids := a_home.animals.keys()
		var a: Dictionary = a_home.animals[ids[_rng.randi() % ids.size()]]
		if a.held or a.species in Ecosystem.Population.RANGE or b_home.limits[a.species].max == 0: continue
		if b_home.biomass(a.species) < a_home.biomass(a.species):
			b_home.put_in(a_home.take_out(a.id))
			migrations += 1
