class_name FoodWeb
extends RefCounted
## Who eats whom. Pure data: add a species in data/food_web.json and it joins the web.

var species: Dictionary = {}  ## feeding groups: the dots of the web
var kinds: Dictionary = {}  ## the real species inside those groups
var _by_group: Dictionary = {}
var _levels: Dictionary = {}
var _eaten_by: Dictionary = {}
var _links: Dictionary = {}

static func load_file(path: String) -> FoodWeb:
	var web := FoodWeb.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for s: Dictionary in parsed.species: web.species[s.id] = s
	parsed = JSON.parse_string(FileAccess.get_file_as_string(path.get_base_dir().path_join("species.json")))
	if parsed is Dictionary:
		for k: Dictionary in parsed.species:
			# fill in what the species shares with its group, so rules can read it directly
			var g: Dictionary = web.species[k.group]
			if g.kind == "animal":
				k.kg = k.get("kg", g.mass_kg)
				k.active = k.get("active", g.active)
				k.toxic = k.toxic > 0.0 if k.has("toxic") else "toxic" in g.traits
				k.relative = k.kg / g.mass_kg
			web.kinds[k.id] = k
			if not web._by_group.has(k.group): web._by_group[k.group] = []
			web._by_group[k.group].append(k)
	return web

func kinds_of(group: String) -> Array:
	return _by_group.get(group, [])

func eats(id: String) -> Array:
	return species[id].get("eats", [])

func eaten_by(id: String) -> Array:
	if _eaten_by.is_empty():
		for eater: String in species:
			for l: Dictionary in eats(eater):
				if not _eaten_by.has(l.food): _eaten_by[l.food] = []
				_eaten_by[l.food].append({"eater": eater, "pref": usual(eater, l), "note": l.note, "type": l.type})
	return _eaten_by.get(id, [])

func link(eater: String, food: String) -> Dictionary:
	if not _links.has(eater):
		var by_food := {}
		for l: Dictionary in eats(eater):
			if not by_food.has(l.food): by_food[l.food] = l
		_links[eater] = by_food
	var links: Dictionary = _links[eater]
	return links[food] if links.has(food) else {}

## Some food is taken by a few species of a group only: a bulldog bat fishes, a fruit bat does not.
func takes(kind: String, l: Dictionary) -> bool:
	return not l.has("only") or kind in l.only

## Weight of a link for the group as a whole: small when only a few of its species eat this.
func usual(group: String, l: Dictionary) -> float:
	return l.pref * float(l.only.size()) / maxf(1.0, kinds_of(group).size()) if l.has("only") else l.pref

func has_trait(id: String, t: String) -> bool:
	return t in species[id].get("traits", [])

## 1 = plants and dead matter; an eater sits one step above the average of its food.
## Solved by repetition because a real web contains loops.
func trophic_level(id: String) -> float:
	if _levels.is_empty():
		for s: String in species: _levels[s] = 1.0
		for i in 60:
			for s: String in species:
				var total := 0.0
				var sum := 0.0
				for l: Dictionary in eats(s):
					total += usual(s, l)
					sum += usual(s, l) * _levels[l.food]
				if total > 0.0: _levels[s] = 1.0 + sum / total
	return _levels[id]

func errors() -> Array:
	var out := []
	for id: String in species:
		var s: Dictionary = species[id]
		for l: Dictionary in s.get("eats", []):
			if not species.has(l.food): out.append("%s eats unknown %s" % [id, l.food])
			elif l.pref <= 0.0 or l.pref > 1.0: out.append("%s: bad weight for %s" % [id, l.food])
		if s.kind == "animal" and s.get("eats", []).is_empty(): out.append("%s eats nothing" % id)
	if not out.is_empty(): return out
	# every eater must lead down to plants or dead matter
	var fed := {}
	for id: String in species:
		if species[id].kind in ["producer", "dead"]: fed[id] = true
	for i in species.size():
		for id: String in species:
			for l: Dictionary in species[id].get("eats", []):
				if fed.has(l.food): fed[id] = true
	for id: String in species:
		if not fed.has(id): out.append("%s is not connected to any plant or dead matter" % id)
	return out
