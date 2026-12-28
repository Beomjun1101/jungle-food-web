class_name Forest
extends RefCounted
## Many ecosystems side by side. Regions near the player live hour by hour; distant ones wait
## and catch up when somebody comes back. Animals walk between neighbours.

const REGION := 500.0
const CATCH_UP_HOURS := 72.0

var web: FoodWeb
var land: Land
var hour := 6.0
var weather := {}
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
	_new_day()

static func key_at(p: Vector2) -> Vector2i:
	return Vector2i((p / REGION).floor())

func region_at(p: Vector2) -> Ecosystem:
	return _wake(key_at(p))

func update(center: Vector2, hours: float) -> void:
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
		for r: Ecosystem in regions.values(): r.step_hours(1.0)
		_wander()

## The same, but one region at a time, so the picture never stutters. Call every frame.
func work(center: Vector2, hours: float) -> void:
	_carry += hours
	if not _todo.is_empty():
		var k: Vector2i = _todo.pop_front()
		if regions.has(k): regions[k].step_hours(1.0)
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
	var out := {"hour": hour, "carry": _carry, "luck": _rng.state, "weather": weather.duplicate(), "todo": _todo.duplicate(), "regions": {}, "asleep": {}, "moved": migrations}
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
	for k: String in ["rain", "warmth", "mist"]: weather[k] = LifeState.num(w, k, weather[k], 0.0, 1.0)
	if w.get("wind") is Vector2 and w.wind.is_finite(): weather.wind = w.wind.limit_length(2.0)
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
	weather = {"rain": pow(_rng.randf(), 1.6), "warmth": _rng.randf(), "mist": _rng.randf(),
		"wind": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.5)}
	for r: Ecosystem in regions.values(): r.weather = weather

## Hungry or crowded animals leave for a neighbour with more room.
func _wander() -> void:
	for k: Vector2i in regions:
		if _rng.randf() > 0.35: continue
		var to: Vector2i = k + [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN][_rng.randi() % 4]
		if not regions.has(to): continue
		var a_home: Ecosystem = regions[k]
		var b_home: Ecosystem = regions[to]
		if a_home.animals.is_empty(): continue
		var ids := a_home.animals.keys()
		var a: Dictionary = a_home.animals[ids[_rng.randi() % ids.size()]]
		if a.held or b_home.limits[a.species].max == 0: continue
		if b_home.biomass(a.species) < a_home.biomass(a.species):
			b_home.put_in(a_home.take_out(a.id))
			migrations += 1
