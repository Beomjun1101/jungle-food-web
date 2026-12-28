class_name FoodWeb
extends RefCounted
## Who eats whom. Pure data: add a species in data/food_web.json and it joins the web.

var species: Dictionary = {}
var _levels: Dictionary = {}
var _eaten_by: Dictionary = {}

static func load_file(path: String) -> FoodWeb:
	var web := FoodWeb.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for s: Dictionary in parsed.species: web.species[s.id] = s
	return web

func eats(id: String) -> Array:
	return species[id].get("eats", [])

func eaten_by(id: String) -> Array:
	if _eaten_by.is_empty():
		for eater: String in species:
			for l: Dictionary in eats(eater):
				if not _eaten_by.has(l.food): _eaten_by[l.food] = []
				_eaten_by[l.food].append({"eater": eater, "pref": l.pref, "note": l.note, "type": l.type})
	return _eaten_by.get(id, [])

func link(eater: String, food: String) -> Dictionary:
	for l: Dictionary in eats(eater):
		if l.food == food: return l
	return {}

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
					total += l.pref
					sum += l.pref * _levels[l.food]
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
