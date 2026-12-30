class_name Progress
extends RefCounted
## One player's climb through the web. Knows no pictures and no world: the game tells it what
## happened, so the same rules can run on the host of an online room.

signal news(text: String)

# Give straightforward controls a slight edge over more specialised skills.
# These are birth odds only. The abundance of wild animals is independent.
const BIRTH_WEIGHT := {
	"frog": 1.2, "rat": 0.95, "piranha": 0.85,
	"tapeti": 1.1, "agouti": 1.05, "paca": 0.95, "armadillo": 0.9,
	"tegu": 1.1, "tayra": 1.05, "margay": 1.0, "catfish": 0.85,
	"ocelot": 1.15, "caiman": 1.0, "otter": 0.95, "eel": 0.9,
	"boa": 1.05, "arapaima": 1.0, "dolphin": 0.95,
	"jaguar": 1.15, "puma": 1.1, "blackcaiman": 0.95, "anaconda": 0.8,
}
const DRAWN := 1
# Old saves have no rank count. The ocelot tier moved to four and the jaguar tier to six.
const FOUR_RANK_BEST := [0, 1, 2, 4, 6]
const SNACK := 0.4             ## worth of snails and crabs to a big hunter, against a real catch
const NIGHT_HOURS := 10.0

## For a species without bespoke skills, role supplies only the habitat and
## base rig. Never use that rig's name or tier as the player's identity.
var role := ""
var field_kind := ""
var _drawn_rank := 0
var growth := 0.0
var quests: Array = []          ## {id, count, seen, done}
var upcoming: Array = []        ## known at birth, inactive until full growth
var foods: Array = []           ## species eaten lately, newest last
var best := 0
var legends := 0
var fallen := false             ## this animal is dead: draw another at the bottom
var practice := false           ## trying an animal: nothing is won or lost
var _dark := 0.0
var _hours := 0.0
var _rng := RandomNumberGenerator.new()

func _init(luck := -1) -> void:
	if luck >= 0: _rng.seed = luck
	else: _rng.randomize()

func rank() -> int:
	if _drawn_rank > 0: return _drawn_rank
	return Roles.ALL[role].rank if role != "" else 0

func species_id() -> String:
	if field_kind != "": return field_kind
	return Roles.ALL[role].kind if role != "" else ""

func begin(r: String, drawn_rank := 0, mobile_kind := "") -> void:
	role = r
	_drawn_rank = drawn_rank
	field_kind = mobile_kind
	fallen = false
	growth = 1.0 if practice or field_kind != "" else 0.0
	quests = []
	upcoming = [] if practice or field_kind != "" else _draw_quests()
	foods = []
	_dark = 0.0
	_hours = 0.0
	if not practice: best = maxi(best, rank())

## growing -> quests -> ready to rise (or a legend)
func stage() -> String:
	if role == "": return "new"
	if growth < 1.0: return "growing"
	for q: Dictionary in quests: if not q.done: return "quests"
	if quests.is_empty(): return "quests"
	return "legend" if rank() == Roles.MAX_RANK else "ready"

## Animals you may become now.
func options() -> Array:
	if practice or fallen or role == "": return []
	match stage():
		"ready": return Roles.of_rank(rank() + 1)
		"legend": return Roles.of_rank(1)
	return []

func rise(r: String) -> void:
	if r not in options(): return
	if stage() == "legend": legends += 1
	begin(r)

## Your climb begins again at the bottom. Returns the animals you may be born as.
func died() -> Array:
	if not practice: fallen = true
	return choices()

## Which animal you live as next: chance decides, among the lowest of the web at birth, among the next rank when you rise.
func lot() -> String:
	var all := choices()
	if all.is_empty(): return ""
	var weights := PackedFloat32Array()
	for animal: String in all: weights.append(BIRTH_WEIGHT.get(animal, 1.0))
	return all[_rng.rand_weighted(weights)]

## Animals you may live as now: the lowest at birth and after every death, the next rank when you rise.
func choices() -> Array:
	if practice: return Roles.ALL.keys()
	if role == "": return Roles.of_rank(1)
	return Roles.of_rank(1) if fallen else options()

## data: group, kind, class, pref, share (part of a day's food) and what made this meal special.
func ate(data: Dictionary) -> void:
	if role == "": return
	if growth < 1.0 and not practice:
		var food: String = data.get("kind", "")
		if food.is_empty(): food = data.group
		var same: bool = data.get("same", false) and food in foods
		var again := foods.count(food) - int(same)
		growth = minf(1.0, growth + minf(data.share, 0.6) * (SNACK if data.get("small", false) and rank() > 2 else 1.0) * float(Roles.ALL[role].grow) * lerpf(0.55, 1.0, clampf(data.pref, 0.0, 1.0)) / (1.0 + 0.45 * again))
		if not same: foods.append(food)
		if foods.size() > 6: foods.pop_front()
		if growth >= 1.0: open_quests()
	note("ate", data)

## A day is the animal's own daily ration, after the same diet adjustments as ate().
func food_left() -> float:
	if role == "" or growth >= 1.0: return 0.0
	return (1.0 - growth) / float(Roles.ALL[role].grow)

func goals() -> Array:
	return upcoming if growth < 1.0 else quests

func _empty_quest(id: String) -> Dictionary:
	return {"id": id, "count": 0.0, "seen": [], "done": false}

func _draw_quests() -> Array:
	var pool: Array = Roles.ALL[role].quests
	if rank() < Roles.MAX_RANK:
		return [_empty_quest(pool[_rng.randi_range(0, pool.size() - 1)].id)]
	return pool.map(func(q: Dictionary) -> Dictionary: return _empty_quest(q.id))

func open_quests() -> void:
	quests = _draw_quests() if upcoming.is_empty() else upcoming
	upcoming = []
	news.emit("You are fully grown. Press J to see your quest." if rank() < Roles.MAX_RANK else "You are fully grown. Quests are open: press J.")

func quest(id: String) -> Dictionary:
	for q: Dictionary in Roles.ALL[role].quests: if q.id == id: return q
	return {}

func active(id: String) -> bool:
	for q: Dictionary in quests: if q.id == id and not q.done: return true
	return false

func note(event: String, data: Dictionary) -> void:
	if role == "" or growth < 1.0: return
	var were := stage()
	for q: Dictionary in quests:
		if q.done: continue
		var d := quest(q.id)
		if d.get("breaks", "") == event:
			q.count = 0.0
			continue
		if d.on != event: continue
		var fits := true
		for k: String in d.get("need", {}): if data.get(k) != d.need[k]: fits = false
		if not fits: continue
		var before := int(q.count)
		if d.has("distinct"):
			var x := ""                 # one deed can fit in more than one way, but counts once
			var all: Variant = data.get(d.distinct, "")
			for one: Variant in (all if all is Array else [all]):
				if x == "" and str(one) not in q.seen: x = str(one)
			if x == "": continue
			q.seen.append(x)
			q.count = float(q.seen.size())
		else: q.count += float(data.get("amount", 1.0))
		if q.count >= d.goal:
			q.count = float(d.goal)
			q.done = true
			news.emit("Quest done: %s." % d.text)
		elif int(q.count) > before and not d.has("unit"): news.emit(line(q))
	if were == "quests" and stage() != "quests":
		news.emit("You are a legend of this forest. Press J." if rank() == Roles.MAX_RANK else "You are ready to rise. Press J.")

func line(q: Dictionary) -> String:
	var d := quest(q.id)
	return d.text if d.goal == 1 else "%s: %d of %d%s" % [d.text, int(q.count), d.goal, " " + d.unit if d.has("unit") else ""]

## Time you really lived through. Skipping hours in the menu does not count.
func tick(hours: float, dark: bool) -> void:
	if role == "" or growth < 1.0: return
	if dark:
		var was := _dark
		_dark += hours
		if was < NIGHT_HOURS and _dark >= NIGHT_HOURS: note("night", {})
	else: _dark = 0.0
	_hours += hours
	while _hours >= 24.0:
		_hours -= 24.0
		note("day", {})

## The clock was moved by hand: a night must be lived in one piece.
func skipped() -> void: _dark = 0.0

func to_dict() -> Dictionary:
	return {"rank_count": Roles.MAX_RANK, "field_kind": field_kind, "drawn_rank": _drawn_rank, "role": role, "growth": growth, "quests": quests.duplicate(true), "upcoming": upcoming.map(func(q: Dictionary) -> String: return q.id), "foods": foods.duplicate(), "best": best, "legends": legends, "fallen": fallen, "dark": _dark, "hours": _hours}

static func _num(v: Variant, high: float) -> float:
	return clampf(float(v), 0.0, high) if (v is float or v is int) and is_finite(float(v)) else 0.0

## Earlier versions kept one group (e.g. ants) for each earned point.
## Keep those points and use the latest matching meal as its species when known.
func resolve_meals(meals: Array, web: FoodWeb) -> void:
	for q: Dictionary in quests:
		if q.id not in ["insects", "foods"] or q.done: continue
		for i in q.seen.size():
			var group: String = q.seen[i]
			if web.kinds.has(group): continue
			for j in range(meals.size() - 1, -1, -1):
				var kind: String = meals[j]
				if web.kinds.has(kind) and web.kinds[kind].group == group:
					q.seen[i] = kind
					break

## Reads a save. Anything damaged is left out.
func load_dict(d: Dictionary) -> void:
	best = int(_num(d.get("best"), Roles.MAX_RANK))
	# The current rank follows the animal. The record may belong to a former life.
	if not d.has("rank_count") and best < FOUR_RANK_BEST.size():
		best = FOUR_RANK_BEST[best]
	legends = int(_num(d.get("legends"), 9999))
	var r: Variant = d.get("role")
	if not (r is String and Roles.ALL.has(r)): return
	role = r
	field_kind = d.field_kind if d.get("field_kind") is String else ""
	# Old piranha saves keep their first life at stage one. In the full
	# species table a new piranha is a fourth-stage predator.
	var tier := int(_num(d.get("drawn_rank"), Roles.MAX_RANK))
	_drawn_rank = tier if field_kind != "" or (r == "piranha" and tier == 4) else 0
	best = maxi(best, rank())
	fallen = d.get("fallen") is bool and d.fallen
	growth = _num(d.get("growth"), 1.0)
	_dark = _num(d.get("dark"), 24.0)
	_hours = _num(d.get("hours"), 24.0)
	if d.get("foods") is Array: foods = d.foods.filter(func(x: Variant) -> bool: return x is String).slice(-6)
	quests = []
	upcoming = []
	if field_kind != "":
		growth = 1.0
		return
	if growth < 1.0:
		var count := int(Roles.ALL[role].quests.size())
		if rank() < Roles.MAX_RANK: count = mini(count, DRAWN)
		var ids: Variant = d.get("upcoming")
		# Old young saves previewed three quests. Keep the first valid promise.
		if ids is Array:
			for id: Variant in ids:
				if not (id is String) or quest(id).is_empty() or ids.count(id) != 1: continue
				upcoming.append(_empty_quest(id))
				if upcoming.size() == count: break
		if upcoming.size() != count: upcoming = _draw_quests()
		return
	if d.get("quests") is Array:
		for q: Variant in d.quests:
			if not (q is Dictionary and q.get("id") is String): continue
			var t := quest(q.id)
			if t.is_empty() or quests.any(func(o: Dictionary) -> bool: return o.id == q.id): continue
			var seen: Array = q.seen.filter(func(x: Variant) -> bool: return x is String) if q.get("seen") is Array else []
			var c := _num(q.get("count"), t.goal)
			quests.append({"id": q.id, "count": c, "seen": seen, "done": c >= t.goal})
	if quests.is_empty(): open_quests()
	elif rank() < Roles.MAX_RANK and quests.size() > DRAWN:
		# Retire the extra goals in old saves. A completed task unlocks the
		# next rank immediately. Otherwise compare fractions, not raw units.
		var closest: Dictionary
		var progress := -1.0
		for q: Dictionary in quests:
			var share := float(q.count) / float(quest(q.id).goal)
			if share > progress:
				closest = q
				progress = share
		quests = [closest]
	elif rank() == Roles.MAX_RANK:
		# Every final animal has its own complete legend path. A missing entry in
		# an old or damaged save must not grant the legend or erase earned progress.
		for goal: Dictionary in Roles.ALL[role].quests:
			if not quests.any(func(q: Dictionary) -> bool: return q.id == goal.id):
				quests.append(_empty_quest(goal.id))
