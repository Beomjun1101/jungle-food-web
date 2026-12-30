class_name Ecosystem
extends RefCounted
## The living forest. Large animals are individuals; plants, insects and small fish are biomass.
## Nothing here draws anything, so a host can run it for every player.
## Animals the world shows as bodies are "held": the background leaves them alone.

var web: FoodWeb
var rng := RandomNumberGenerator.new()
var hour := 6.0
var soil := 1.0
var pools: Dictionary = {}
var animals: Dictionary = {}
var events: Array = []
var weather := {"rain": 0.3, "warmth": 0.5, "wind": Vector2.RIGHT, "mist": 0.3}
var weather_log: Array = []
var births := 0
var arrivals := 0
var deaths: Dictionary = {}

var limits: Dictionary = {}  ## animal species -> {start, min, max} here
var capacity: Dictionary = {}  ## biomass this region can hold, kg
var shared_weather := false
const Population := preload("res://sim/population.gd")
var _region_seed: int
var _habitat: Dictionary = {}
var _luck_of: Dictionary = {}  ## how good this place is for each group that lives in water
var mix: Dictionary = {}  ## group -> {species: share} living in this place

static var _next_id := 1
var _flows: Dictionary = {}
var _by_species: Dictionary = {}
var _pool_ids: Array = []
var _ease_to_find: Dictionary = {}  ## for this hour, so it is not worked out again for every animal
var _menus: Dictionary = {}       ## weights by kind, valid only for the current hour in this region
var _animal_species: Array = []
var _carry := 0.0
var _kind_rng := RandomNumberGenerator.new()

## habitat: how much water, flooded forest, forest, canopy and clearing this place has (0..1 each).
func _init(w: FoodWeb, world_seed: int, habitat: Dictionary = {}) -> void:
	web = w
	rng.seed = world_seed
	_kind_rng.seed = hash([world_seed, "kinds"])
	_habitat = habitat
	_region_seed = world_seed
	for id: String in web.species: mix[id] = _choose_mix(id, habitat)
	for id: String in web.species:
		var s: Dictionary = web.species[id]
		var fit := 1.0
		if not habitat.is_empty():
			fit = 0.0
			for h: String in s.habitats: fit = maxf(fit, habitat.get(h, 0.0))
			if fit < 0.08: fit = 0.0
			var luck := rng.randf_range(0.65, 1.35) * Population.factor(s)  # no two places hold the same mix
			if fit > 0.0 and "water" in s.habitats: _luck_of[id] = luck
			fit *= luck
		if s.kind == "animal":
			_animal_species.append(id)
			_by_species[id] = []
			limits[id] = Population.limits(s, fit, _region_seed, not habitat.is_empty())
			for i in limits[id].start:
				var a := add_animal(id)
				a.age = rng.randf() * s.lifespan_days * 0.8
				a.energy = rng.randf_range(0.55, 1.0)
		else:
			_pool_ids.append(id)
			capacity[id] = float(s.capacity_kg) * fit
			var fill := 0.12 if id == "carrion" else rng.randf_range(0.6, 0.85)
			pools[id] = capacity[id] * fill
	_new_weather()

## The river rises and falls with the seasons. High water gives fish, prawns and floating plants more
## room; in the dry season they crowd together, and what is too much dies and feeds the bottom.
func water_stands(level: float) -> void:
	if not _habitat.has("heights"): return
	var much := Land.water_at(_habitat.heights, level)
	if absf(much - float(_habitat.get("now", _habitat.water))) < 0.01: return
	_habitat["now"] = much
	for id: String in _luck_of:
		if id == "jaguar": continue  # a land territory survives small changes in river level
		var s: Dictionary = web.species[id]
		var fit := 0.08
		for h: String in s.habitats: fit = maxf(fit, much if h == "water" else _habitat.get(h, 0.0))
		fit *= _luck_of[id]
		if s.kind == "animal":
			limits[id] = Population.limits(s, fit, _region_seed, true)
			continue
		capacity[id] = float(s.capacity_kg) * fit
		var over: float = pools[id] - capacity[id]
		if s.kind != "producer" or over <= 0.0: continue
		pools[id] -= over
		soil = minf(1.6, soil + over * 0.0001)

## Which species of each group live here. Common ones are likelier; no two places match.
func _choose_mix(group: String, habitat: Dictionary) -> Dictionary:
	var out := {}
	var total := 0.0
	var best := ""
	var best_w := -1.0
	for k: Dictionary in web.kinds_of(group):
		var w: float = k.n * _kind_rng.randf_range(0.15, 1.6)
		var present: bool = _kind_rng.randf() < 0.35 + 0.4 * k.n
		if k.has("in") and not habitat.is_empty(): w *= clampf(habitat.get(k["in"], 0.0) * 2.0, 0.0, 1.0)
		if w > best_w:
			best_w = w
			best = k.id
		if present and w > 0.02:
			out[k.id] = w
			total += w
	if out.is_empty() and best != "":
		out[best] = 1.0
		total = 1.0
	for k: String in out: out[k] /= total
	return out

func _pick_kind(group: String) -> String:
	var r := _kind_rng.randf()
	var last := ""
	for k: String in mix[group]:
		last = k
		r -= mix[group][k]
		if r <= 0.0: break
	return last

const KEPT := ["energy", "health", "age", "size", "quick", "boldness", "coat"]

func to_dict() -> Dictionary:
	var all := []
	for a: Dictionary in animals.values():
		if not a.player: all.append([a.id, a.species, a.kind, a.female, a.energy, a.health, a.age, a.size, a.quick, a.boldness, a.coat])
	return {"hour": hour, "carry": _carry, "soil": soil, "pools": pools.duplicate(), "flows": _flows.duplicate(), "animals": all, "luck": rng.state, "kinds": _kind_rng.state,
		"births": births, "arrivals": arrivals, "deaths": deaths.duplicate()}

## taken: numbers of animals already read from this save, so nobody comes back twice.
func load_dict(d: Dictionary, taken: Dictionary) -> void:
	hour = LifeState.num(d, "hour", hour, 0.0, 1e9)
	_carry = LifeState.num(d, "carry", 0.0, 0.0, 100.0)
	soil = LifeState.num(d, "soil", 1.0, 0.3, 1.6)
	births = int(LifeState.num(d, "births", 0, 0))
	arrivals = int(LifeState.num(d, "arrivals", 0, 0))
	if d.get("luck") is int: rng.state = d.luck
	if d.get("kinds") is int: _kind_rng.state = d.kinds
	var food := LifeState.part(d, "pools")
	for id: String in _pool_ids: pools[id] = LifeState.num(food, id, pools[id], 0.0, maxf(capacity[id] * 4.0, 5000.0 if id == "carrion" else 0.0))
	var f := LifeState.part(d, "flows")
	for k: Variant in f: if k is String: _flows[k] = LifeState.num(f, k, 0.0, 0.0)
	var why := LifeState.part(d, "deaths")
	for k: Variant in why: if k is String: deaths[k] = int(LifeState.num(why, k, 0, 0))
	if not d.get("animals") is Array: return
	animals.clear()
	for sp: String in _by_species: _by_species[sp].clear()
	for x: Variant in d.animals:
		if not (x is Array and x.size() == 11 and x[0] is int and x[0] > 0 and _by_species.has(x[1]) and web.kinds.has(x[2]) and x[3] is bool) or taken.has(x[0]): continue
		if not x.slice(4).all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(float(v))): continue
		taken[x[0]] = true
		var a := {"id": x[0], "species": x[1], "kind": x[2], "player": false, "held": false, "female": x[3]}
		for i in KEPT.size(): a[KEPT[i]] = float(x[4 + i])
		put_in(a)
		_next_id = maxi(_next_id, a.id + 1)

func kind_of(a: Dictionary) -> Dictionary:
	return web.kinds.get(a.kind, {})

## Every species alive here now, with its count (animals) or share (plants and small life).
func living_kinds() -> Dictionary:
	var out := {}
	for a: Dictionary in animals.values(): out[a.kind] = out.get(a.kind, 0) + 1
	for g: String in _pool_ids:
		if pools[g] > 0.0:
			for k: String in mix[g]: out[k] = mix[g][k]
	return out

func is_toxic(a: Dictionary) -> bool:
	return web.kinds[a.kind].toxic

## How busy it would be now, 0..1.
func liveliness(a: Dictionary, at_hour: float) -> float:
	return Activity.level(a.species, web.kinds[a.kind].active, at_hour, weather.rain)

func is_awake(a: Dictionary, at_hour: float) -> bool:
	var when: String = web.kinds[a.kind].active
	if when == "any": return true
	var h := fposmod(at_hour, 24.0)
	return (when == "night") == (h < 5.5 or h > 18.5)

# ---------------------------------------------------------------- individuals

## Every animal is its own. Young resemble a parent, with small differences.
func add_animal(sp: String, is_player := false, parent: Dictionary = {}) -> Dictionary:
	var a := {
		"id": _next_id, "species": sp, "kind": parent.kind if parent.has("kind") else _pick_kind(sp), "player": is_player, "held": is_player,
		"energy": 0.8, "health": 1.0, "age": 0.0,
		"size": clampf(rng.randfn(1.0, 0.08), 0.75, 1.3),
		"quick": clampf(rng.randfn(1.0, 0.07), 0.75, 1.3),
		"boldness": clampf(rng.randfn(0.5, 0.18), 0.02, 0.98),
		"coat": rng.randf(), "female": rng.randf() < 0.5,
	}
	if is_player: a.age = web.species[sp].lifespan_days * 0.2
	if not parent.is_empty():
		a.size = clampf(lerpf(a.size, parent.size, 0.6), 0.75, 1.3)
		a.quick = clampf(lerpf(a.quick, parent.quick, 0.6), 0.75, 1.3)
		a.boldness = clampf(lerpf(a.boldness, parent.boldness, 0.5), 0.02, 0.98)
		a.coat = fposmod(parent.coat + rng.randfn(0.0, 0.07), 1.0)
	_next_id += 1
	animals[a.id] = a
	_by_species[sp].append(a.id)
	return a

## Take an animal out alive, for moving to a neighbouring region.
func take_out(id: int) -> Dictionary:
	var a: Dictionary = animals[id]
	animals.erase(id)
	_by_species[a.species].erase(id)
	return a

func put_in(a: Dictionary) -> void:
	animals[a.id] = a
	_by_species[a.species].append(a.id)

func recount() -> void:
	for sp: String in _by_species: _by_species[sp].clear()
	for a: Dictionary in animals.values(): _by_species[a.species].append(a.id)

func population(sp: String) -> int:
	return _by_species[sp].size() if _by_species.has(sp) else 0

func biomass(sp: String) -> float:
	if pools.has(sp): return pools[sp] / capacity[sp] if capacity[sp] > 0.0 else 0.0
	return float(population(sp)) / limits[sp].max if limits[sp].max > 0 else 0.0

func mass(a: Dictionary) -> float:
	var s: Dictionary = web.species[a.species]
	return web.kinds[a.kind].kg * a.size * minf(1.0, 0.5 + a.age / (s.lifespan_days * 0.15))

func hold(id: int) -> void:
	if animals.has(id): animals[id].held = true

func release(id: int) -> void:
	if animals.has(id) and not animals[id].player: animals[id].held = false

## Food for one day, from body mass (larger animals need less per kilogram).
func daily_need(a: Dictionary) -> float:
	var k := 0.015 if web.has_trait(a.species, "cold") else 0.08
	return k * pow(mass(a), 0.75)

# ---------------------------------------------------------------- eating

func can_eat(eater_id: int, prey_id: int) -> bool:
	if eater_id == prey_id or not animals.has(eater_id) or not animals.has(prey_id): return false
	return may_eat(animals[eater_id], animals[prey_id])

## The rule itself, also for two animals that live in different regions.
func may_eat(eater: Dictionary, prey: Dictionary) -> bool:
	var l := web.link(eater.species, prey.species)
	if l.is_empty() or not web.takes(eater.kind, l): return false
	# a hunter cannot take a relative of its prey that is far too big for it
	if l.type != "wounded_only" and web.kinds[prey.kind].relative > 3.0 * web.kinds[eater.kind].relative: return false
	return l.type != "wounded_only" or prey.health < 0.5

## How much of its usual luck a hunter keeps against prey of this size: 1 for small prey, near 0
## for a giant. Ambush, venom and electricity let a hunter master prey larger than itself.
func size_ease(hunter: Dictionary, prey: Dictionary) -> float:
	var strength := 1.0
	for t: String in web.species[hunter.species].traits: strength = maxf(strength, STRENGTH.get(t, 1.0))
	var ratio := mass(prey) / (mass(hunter) * strength)
	return 1.0 if ratio <= 0.5 else pow(0.5 / ratio, 1.5)

const STRENGTH := {"ambush": 2.5, "venom": 2.5, "shock": 2.5, "troop": 1.5}

func eat_animal(eater_id: int, prey_id: int) -> bool:
	if not can_eat(eater_id, prey_id): return false
	var eater: Dictionary = animals[eater_id]
	var prey: Dictionary = animals[prey_id]
	if web.has_trait(eater.species, "parasite"): return _bite(eater, prey.species)
	var kg := _swallow(eater, prey.species, mass(prey) * 0.75)
	_remove(prey, eater.species, mass(prey) - kg)
	taste(eater_id, prey.kind)
	return true

## Some animals carry poison in their skin or flesh. Whoever eats of them suffers for it.
func taste(eater_id: int, kind: String) -> void:
	if not animals.has(eater_id): return
	var eater: Dictionary = animals[eater_id]
	if web.kinds[kind].toxic and not web.has_trait(eater.species, "toxin_resistant"):
		var dose := rng.randf_range(0.3, 0.55)
		if eater.player: eater["dose"] = dose * 0.6      # for you the rest burns slowly: see Player
		hurt(eater_id, dose * (0.4 if eater.player else 1.0), "poison")

## Eating from a body that lies here: left_kg of it is there. Returns what was eaten.
## species: whose body it is. most: the largest meal, as a part of a full stomach.
func eat_remains(eater_id: int, left_kg: float, species := "", most := 0.35, home: Ecosystem = null) -> float:
	var a: Dictionary = animals[eater_id]
	var full := daily_need(a) * float(web.species[a.species].reserve_days)
	var kg := maxf(0.0, minf(minf(left_kg, full * (1.0 - a.energy)), full * most))
	a.energy = minf(1.0, a.energy + kg / full)
	var lies := home if home != null else self          # the region that holds the body
	lies.pools["carrion"] = maxf(0.0, lies.pools["carrion"] - kg)
	_add_flow(a.species, species if not web.link(a.species, species).is_empty() else "carrion", kg)
	return kg

## Flies, beetles, ants and fungi take a body apart: a little of it becomes more of them, and the
## rest goes back into the soil, where the plants find it again.
func decompose(kg: float, wet := false) -> void:
	kg = minf(kg, pools["carrion"])
	if kg <= 0.0: return
	pools["carrion"] -= kg
	var eaters := (["crabs", "prawns", "rivermicrobes"] if wet else ["flies", "beetles", "ants", "fungi"]).filter(func(id: String) -> bool: return pools.has(id) and capacity[id] > 0.0)
	for id: String in eaters:
		var part := kg / eaters.size()
		_add_flow(id, "carrion", part)
		pools[id] = minf(maxf(pools[id], capacity[id]), pools[id] + part * 0.1)
	soil = clampf(soil + kg * 0.0006, 0.3, 1.6)

## most: largest meal, as a part of what the animal needs in a day.
func eat_pool(eater_id: int, food: String, most := 0.5) -> bool:
	if not animals.has(eater_id) or not pools.has(food): return false
	var a: Dictionary = animals[eater_id]
	var l := web.link(a.species, food)
	if l.is_empty() or not web.takes(a.kind, l) or pools[food] <= 0.0: return false
	pools[food] -= _swallow(a, food, minf(pools[food] * 0.2, daily_need(a) * most))
	return true

func _swallow(a: Dictionary, food: String, available: float) -> float:
	var full := daily_need(a) * float(web.species[a.species].reserve_days)
	var kg := clampf(full * (1.0 - a.energy), 0.0, available)
	a.energy = minf(1.0, a.energy + kg / full)
	_add_flow(a.species, food, kg)
	return kg

func _add_flow(eater: String, food: String, kg: float) -> void:
	var key := eater + ">" + food
	_flows[key] = _flows.get(key, 0.0) + kg

## Kilograms per day that moved from food to eater, recently.
func flow(eater: String, food: String) -> float:
	return _flows.get(eater + ">" + food, 0.0)

# ---------------------------------------------------------------- danger and death

## Chance that an attack injures the attacker.
func attack_risk(attacker: String, prey: String) -> float:
	var ratio: float = web.species[prey].mass_kg / float(web.species[attacker].mass_kg)
	var r := clampf(0.12 * ratio, 0.0, 0.3)
	if web.has_trait(prey, "herd"): r += 0.45 * (1.0 - exp(-(population(prey) - 1) / 6.0))
	return r

func hurt(id: int, amount: float, cause: String) -> void:
	if not animals.has(id): return
	var a: Dictionary = animals[id]
	a.health -= amount
	if a.health <= 0.0: _remove(a, "", mass(a), cause)

func kill(id: int, by_species: String) -> bool:
	if not animals.has(id): return false
	_remove(animals[id], by_species, mass(animals[id]))
	return true

func _remove(a: Dictionary, by: String, carcass_kg: float, cause := "") -> void:
	animals.erase(a.id)
	_by_species[a.species].erase(a.id)
	pools["carrion"] += maxf(0.0, carcass_kg)
	var why := by if by != "" else (cause if cause != "" else "unknown")
	deaths[why] = deaths.get(why, 0) + 1
	_event("death", a.species, why)

func _event(kind: String, a: String, b := "") -> void:
	events.append({"hour": hour, "kind": kind, "a": a, "b": b})
	if events.size() > 80: events.pop_front()

# ---------------------------------------------------------------- time

func step_hours(h: float) -> void:
	_carry += maxf(0.0, h)
	while _carry >= 1.0 - 1e-6:
		_carry -= 1.0
		_tick()

func _tick() -> void:
	var before := int(hour / 24.0)
	hour += 1.0
	if int(hour / 24.0) != before and not shared_weather: _new_weather()
	for k: String in _flows: _flows[k] *= 0.9592  # about one day of memory
	_grow_pools()
	for id: String in web.species:
		var x := biomass(id)
		# rare food is hard to find, so hunters switch to what is common: this keeps a web steady
		_ease_to_find[id] = x * x / (x * x + 0.09)
	_menus.clear()
	for id: int in animals.keys():
		if animals.has(id): _live(animals[id])
	_arrive_and_breed()

func is_night() -> bool:
	var h := fposmod(hour, 24.0)
	return h < 5.5 or h > 18.5

func _new_weather() -> void:
	weather = {
		"rain": pow(rng.randf(), 1.6), "warmth": rng.randf(), "mist": rng.randf(),
		"wind": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.5),
	}
	weather_log.append(weather)
	if weather_log.size() > 30: weather_log.pop_front()

func _grow_pools() -> void:
	var wet: float = 0.8 + 0.5 * float(weather.get("wet", weather.rain))      # plants drink from the ground, not from the air
	var fallen := 0.0
	var sunk := 0.0             # what dies in the river, and what rain washes into it
	for id: String in _pool_ids:
		var s: Dictionary = web.species[id]
		var cap: float = capacity[id]
		if cap <= 0.0: continue
		var b: float = pools[id]
		var full := b / cap
		if s.kind == "producer":
			var up: float = s.regrow / 24.0 * (b + cap * 0.02) * maxf(0.0, 1.0 - full) * soil * wet
			pools[id] = b + up
			soil -= up * 0.00004
			if s.habitats == ["water"]: sunk += b * 0.003
			else: fallen += b * 0.0012
		elif s.kind != "dead":
			# insects, snails, small fish: grow when their own food is there, shrink when it is not
			var food := 0.0
			var want := 0.0
			for l: Dictionary in web.eats(id):
				want += l.pref
				food += l.pref * minf(1.0, biomass(l.food) / 0.35)
			food /= want
			pools[id] = maxf(cap * 0.01, b + s.regrow / 24.0 * (b + cap * 0.02) * (food - full) * wet)
			var intake := b * 0.05 / 24.0
			for l: Dictionary in web.eats(id):
				if not pools.has(l.food): continue  # blood meals from large animals
				var kg := minf(intake * l.pref / want, pools[l.food] * 0.05)
				pools[l.food] -= kg
				_add_flow(id, l.food, kg)
				if web.species[l.food].kind == "dead": soil += kg * 0.0001
	pools["litter"] = minf(capacity["litter"], pools["litter"] + fallen)
	if capacity["riverbed"] > 0.0:
		var wash: float = pools["litter"] * (0.0004 + 0.004 * float(weather.rain))
		pools["litter"] -= wash
		pools["riverbed"] = minf(capacity["riverbed"], pools["riverbed"] + sunk + wash + capacity["riverbed"] * 0.0015)      # and more comes from upstream
	var rot: float = pools["carrion"] * 0.018 * wet
	pools["carrion"] -= rot
	soil = clampf(soil + rot * 0.0006 + biomass("litter") * 0.0001, 0.3, 1.6)
	soil = lerpf(soil, 1.0, 0.002)

func _live(a: Dictionary) -> void:
	var s: Dictionary = web.species[a.species]
	a.age += 1.0 / 24.0
	a.energy = maxf(0.0, a.energy - 1.0 / (s.reserve_days * 24.0) * (0.85 + 0.15 * a.quick))
	if a.energy <= 0.0:
		hurt(a.id, 0.045, "hunger")
		if not animals.has(a.id): return
	else: a.health = minf(1.0, a.health + 0.005 * a.energy)
	if a.player: return
	if a.age > s.lifespan_days and rng.randf() < 0.01:
		_remove(a, "", mass(a), "old age")
		return
	if a.held: return
	var awake := is_awake(a, hour)
	if awake or rng.randf() < 0.15: _forage(a, s)
	if animals.has(a.id) and "territorial" in s.traits: _defend(a)

## Territorial hunters fight when there are too many of them.
func _defend(a: Dictionary) -> void:
	var crowding := float(population(a.species)) / maxf(1.0, limits[a.species].max)
	if crowding > 0.8 and rng.randf() < 0.02 * crowding * a.boldness * 2.0:
		var ids: Array = _by_species[a.species]
		var rival: Dictionary = animals[ids[rng.randi() % ids.size()]]
		if rival.id != a.id and not rival.held:
			hurt(rival.id, rng.randf_range(0.2, 0.6) * a.size / rival.size, "a rival")

## Availability is sampled once each hour. Relatives can have different diets,
## so only animals of the same kind share weights. Each still draws for itself.
func _menu(kind: String, s: Dictionary) -> Dictionary:
	var total := 0.0
	var options := []
	for l: Dictionary in s.eats:
		if not web.takes(kind, l): continue
		var w: float = l.pref * _ease_to_find[l.food]
		if w > 0.0:
			total += w
			options.append([w, l])
	var menu := {"total": total, "options": options}
	_menus[kind] = menu
	return menu

func _forage(a: Dictionary, s: Dictionary) -> void:
	var hunger: float = 1.0 - a.energy
	if hunger < 0.12: return
	var menu: Dictionary = _menus[a.kind] if _menus.has(a.kind) else _menu(a.kind, s)
	var total: float = menu.total
	if total <= 0.0 or rng.randf() > minf(0.95, hunger * 3.0 * minf(1.0, total)): return
	var options: Array = menu.options
	var pick := rng.randf() * total
	var l: Dictionary = options[-1][1]
	for o: Array in options:
		pick -= o[0]
		if pick <= 0.0:
			l = o[1]
			break
	if pools.has(l.food): eat_pool(a.id, l.food)
	elif "parasite" in s.traits:
		if population(l.food) > 0: _bite(a, l.food)
	else: _hunt(a, l.food)

## A living host keeps its own region even when a bat feeds across the border.
func drink_blood(eater_id: int, host_id: int, home: Ecosystem) -> bool:
	if not animals.has(eater_id) or not home.animals.has(host_id): return false
	var eater: Dictionary = animals[eater_id]
	var host: Dictionary = home.animals[host_id]
	if not web.has_trait(eater.species, "parasite") or not may_eat(eater, host): return false
	return _bite(eater, host.species)

## Vampire bats drink a little blood and leave the host alive.
func _bite(a: Dictionary, host: String) -> bool:
	return _swallow(a, host, 0.02) > 0.0

func _hunt(a: Dictionary, prey_sp: String) -> void:
	var prey := _weakest_of_two(a, prey_sp)
	if prey.is_empty(): return
	if rng.randf() < attack_risk(a.species, prey_sp) * (0.6 + 0.4 * a.boldness):
		hurt(a.id, rng.randf_range(0.1, 0.4), prey_sp)
		return
	var chance: float = 0.3 * a.quick / prey.quick * (1.6 - 0.6 * prey.health) * size_ease(a, prey)
	if rng.randf() < chance: eat_animal(a.id, prey.id)

## Hunters mostly catch the slow, young or wounded, which is what shapes the next generation.
func _weakest_of_two(a: Dictionary, sp: String) -> Dictionary:
	var ids: Array = _by_species[sp]
	var best := {}
	for i in 2:
		if ids.is_empty(): break
		var p: Dictionary = animals[ids[rng.randi() % ids.size()]]
		if p.held or not can_eat(a.id, p.id): continue
		if best.is_empty() or p.quick * p.health < best.quick * best.health: best = p
	return best

func _arrive_and_breed() -> void:
	for sp: String in _animal_species:
		var s: Dictionary = web.species[sp]
		var n := population(sp)
		var lim: Dictionary = limits[sp]
		if lim.max == 0: continue
		if shared_weather and sp in Population.RANGE: continue  # Forest counts these across neighbours
		if n < lim.min and rng.randf() < (0.06 if n == 0 else 0.02):
			# the map is a small part of a huge forest: a newcomer may wander in
			var a := add_animal(sp)
			a.age = s.lifespan_days * 0.2
			arrivals += 1
			_event("arrival", sp)
		if n < 2: continue
		var room := maxf(0.0, 1.0 - float(n) / lim.max)
		if rng.randf() < s.births_per_day / 24.0 * n * room * 2.0:
			var p := {}
			for i in 4:  # only grown animals breed
				p = animals[_by_species[sp][rng.randi() % n]]
				if p.age > s.lifespan_days * 0.1: break
			if p.energy > 0.5 and p.age > s.lifespan_days * 0.1 and not p.player:
				p.energy -= 0.12
				add_animal(sp, false, p)
				births += 1
				_event("birth", sp)

func summary() -> String:
	var out := ""
	for sp: String in _animal_species: out += "%s:%d " % [sp, population(sp)]
	for id: String in _pool_ids: out += "%s:%.4f " % [id, biomass(id)]
	return out + "soil:%.4f" % soil
