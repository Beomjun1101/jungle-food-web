extends RefCounted
## One wild life. Species odds are independent of the wildlife population.
const RANKS := [
	"rivermicrobes worms ants termites mites plankton snails smallfish frog rat",
	"beetles crickets butterflies bees flies aquatic prawns crabs treefrog toad lizard hummingbird tapeti agouti paca armadillo tortoise",
	"spiders armyants tambaqui stingray iguana turtle groundsnake antbird macaw hoatzin curassow bat vampire opossum anteater sloth squirrelmonkey howler tegu tayra margay catfish",
	"piranha viper toucan kingfisher owl vulture capuchin coati capybara deer peccary ocelot caiman otter eel",
	"boa arapaima dolphin tapir manatee",
	"harpy jaguar puma blackcaiman anaconda"]
const AIR := ["bee", "fly", "damselfly", "mosquito", "butterfly", "mayfly"]
const DIVE := ["smallfish", "piranha", "catfish", "tambaqui", "arapaima", "eel", "stingray", "dolphin", "manatee", "plankton"]
const BANK := ["kingfisher", "otter", "caiman", "blackcaiman", "anaconda", "capybara", "turtle"]
const CLIMB := ["sloth", "squirrelmonkey", "howler", "capuchin", "treefrog", "iguana", "margay", "opossum"]
const TASKS := {
	"drift": ["absorb", "split"], "colony": ["deliver", "roam"],
	"fly": ["roam", "soar", "feed"], "swim": ["roam", "dive", "feed"],
	"walk": ["roam", "feed"], "climb": ["roam", "feed", "climb"]}
const TITLES := {"absorb":"Absorb nutrients", "split":"Multiply twice",
	"deliver":"Deliver to the food chamber", "roam":"Travel", "soar":"Fly above ground", "dive":"Swim below the surface", "skim":"Skim the surface",
	"hunt":"Catch one prey animal", "climb":"Climb a tree", "feed":"Find three meals"}

var web: FoodWeb
var rng := RandomNumberGenerator.new()
var kind := ""
var group := ""
var style := ""
var rank := 0
var task := ""
var goal := 0.0
var score := 0.0
const AIR_SECONDS := {"dolphin": 48.0, "arapaima": 34.0, "eel": 25.0, "manatee": 55.0}
var air_time := 0.0
var air := 1.0
var health := 1.0
var energy := 0.72       ## Food reserve, separate from physical effort.
var stamina := Stamina.new()
var carrying := false
var inside_nest := false
## The player follows a different member of the same colony. No extra species
## or birth weights, and an ant does not become a queen by growing larger.
const CASTES := {"worker": "Worker", "soldier": "Soldier", "queen": "Queen",
	"guard": "Guard worker", "reproductive": "Reproductive worker"}
var caste := ""
var stores := 0
var eggs := 0
var patrol := 0.0
var nest_wait := 0.0
var wait := 0.0
var pulse := 0.0
var elapsed := 0.0
var shielding := 0.0
var cd := 0.0
var diet := []
var pools := []
var ranks := {}
var draws := []
var weights := []

## The guide contains the whole web. Only mobile species have an expedition.
static func playable(w: FoodWeb, id: String) -> bool:
	if not w.kinds.has(id): return false
	var g: String = w.kinds[id].group
	return g == "rivermicrobes" or w.species[g].kind in ["animal", "fish", "invertebrate"]

func _init(w: FoodWeb, seed_id := -1) -> void:
	web = w
	if seed_id >= 0: rng.seed = seed_id
	else: rng.randomize()
	for i in RANKS.size():
		for g: String in RANKS[i].split(" "): ranks[g] = i + 1
		draws.append([])
		weights.append(PackedFloat32Array())
	for k: Dictionary in web.kinds.values():
		if not playable(web, k.id): continue
		var r: int = ranks[k.group] - 1
		draws[r].append(k.id)
		var odds: PackedFloat32Array = weights[r]
		odds.append(weight(k))
		weights[r] = odds

func weight(k: Dictionary) -> float:
	if not playable(web, k.id): return 0.0
	var s: Dictionary = web.species[k.group]
	# The group, not the number of relatives in the guide, sets the odds.
	var ease: float = Progress.BIRTH_WEIGHT.get(k.group, 1.0)
	if k.group == "rivermicrobes": ease = 0.30
	elif s.kind == "animal": ease *= 1.4
	var relative := clampf(pow(k.n, 0.23), 0.80, 1.20)
	return ease * relative / float(web.kinds_of(k.group).size())

func draw(stage: int) -> String:
	return draws[stage - 1][rng.rand_weighted(weights[stage - 1])]

## Zero keeps the current life. Death always takes precedence over a completed goal.
func next_stage() -> int:
	if health <= 0.0: return 1
	if not finished(): return 0
	return rank % RANKS.size() + 1

func aquatic() -> bool: return style in ["swim", "drift"]
func finished() -> bool: return score >= goal

static func mother(id: String) -> String:
	return "reproductive" if id == "dinoponera_gigantea" else "queen"

static func defender(id: String) -> String:
	return "soldier" if id in ["atta_cephalotes", "atta_sexdens", "pheidole_biconstricta"] else "guard"

func owns_nest(owner: String) -> bool:
	return style == "colony" and group == "ants" and kind != "" and kind == owner

func next_caste() -> String:
	if caste == "worker": return defender(kind)
	if caste == defender(kind): return mother(kind)
	return "worker"

## Keep small walkers' distances achievable at their real speed, in metres.
func walking_goal(length_m: float, metres: float) -> float:
	return minf(metres, maxf(0.1, snappedf(length_m * 150.0, 0.1))) if length_m < 0.02 else metres

func start(id: String, place: String, shape: String, saved := {}, length_m := INF) -> bool:
	if not playable(web, id): return false
	kind = id
	group = web.kinds[kind].group
	var s: Dictionary = web.species[group]
	rank = ranks[group]
	style = "walk"
	if group == "rivermicrobes": style = "drift"
	elif group == "ants" and place == "soil": style = "colony"
	elif group in DIVE or place in ["bed", "top", "drift"] or id == "pipa_pipa": style = "swim"
	elif web.has_trait(group, "flies") or s.group == "bird" or shape in AIR: style = "fly"
	elif group in CLIMB or place == "trunk": style = "climb"
	air_time = 36.0 if id == "pipa_pipa" else AIR_SECONDS.get(group,0.0)
	air = 1.0
	diet.clear()
	pools.clear()
	for link: Dictionary in web.eats(group):
		if not web.takes(id, link): continue
		if id == "ornidia_obesa" and link.food in ["capybara","tapir"]: continue
		diet.append(link.food)
		if web.species[link.food].kind != "animal" and link.food != "carrion": pools.append(link.food)
	var choices: Array = TASKS[style].duplicate()
	if pools.is_empty() and not diet.is_empty() and style != "drift":
		# Hunters can patrol or hunt. No stage depends on a rare species.
		choices.erase("feed")
		if style == "walk": choices.append("hunt")
	if place == "top" and "dive" in choices: choices[choices.find("dive")] = "skim"
	if saved.is_empty():
		task = choices[rng.randi() % choices.size()]
	else:
		# Rebuild the allowed set and the target from the current food web.
		# Restoring a life must never deal a new objective or advance the draw.
		if not saved.get("task") is String or saved.task not in choices: return false
		task = saved.task
	goal = {"skim": 10, "split": 2, "absorb": 4, "deliver": 1, "soar": 10, "dive": 10,
		"climb": 2, "feed": 3, "hunt": 1}.get(task, 45.0 if s.kind == "animal" else 3.0)
	if task in ["roam","climb"] and style in ["walk","colony","climb"]:
		goal = walking_goal(length_m, goal)
	score = 0.0
	health = 1.0
	energy = 0.72
	stamina = Stamina.new(web, id)
	carrying = false
	inside_nest = false
	caste = "worker" if style == "colony" else ""
	stores = 0
	eggs = 0
	patrol = 0.0
	nest_wait = 0.0
	elapsed = 0.0
	wait = 0.0
	pulse = 0.0
	cd = 0.0
	shielding = 0.0
	if not saved.is_empty(): _resume(saved)
	return true

func snapshot() -> Dictionary:
	return {"kind": kind, "rank": rank, "task": task, "score": score, "luck": rng.state,
		"health": health, "energy": energy, "stamina": stamina.value, "exhausted": stamina.exhausted,
		"air": air, "pulse": pulse, "elapsed": elapsed, "wait": wait, "cd": cd, "shielding": shielding,
		"caste": caste, "carrying": carrying, "patrol": patrol, "nest_wait": nest_wait}

func _resume(d: Dictionary) -> void:
	if d.get("luck") is int: rng.state = d.luck
	score = LifeState.num(d, "score", 0.0, 0.0, goal)
	health = LifeState.num(d, "health", 0.5, 0.0, 1.0)
	energy = LifeState.num(d, "energy", 0.4, 0.0, 1.0)
	stamina.value = LifeState.num(d, "stamina", 0.5, 0.0, 1.0)
	stamina.exhausted = stamina.value <= 0.0 or (stamina.value <= Stamina.RESUME and d.get("exhausted") is bool and d.exhausted)
	if air_time > 0: air = LifeState.num(d, "air", 1.0, 0.0, 1.0)
	pulse = LifeState.num(d, "pulse", 0.0, 0.0, 0.5)
	elapsed = LifeState.num(d, "elapsed", 0.0, 0.0)
	wait = LifeState.num(d, "wait", 0.0, 0.0, 2.0)
	cd = LifeState.num(d, "cd", 0.0, 0.0, 12.0)
	shielding = LifeState.num(d, "shielding", 0.0, 0.0, minf(cd, 3.0))
	if style == "colony":
		if d.get("caste") in [defender(kind), mother(kind)]: caste = d.caste
		carrying = caste == "worker" and d.get("carrying") is bool and d.carrying
		patrol = LifeState.num(d, "patrol", 0.0, 0.0, 12.0)
		nest_wait = LifeState.num(d, "nest_wait", 0.0, 0.0, 15.0)

func breathe(dt: float, at_surface: bool, sprinting: bool) -> void:
	if air_time <= 0.0: return
	if at_surface:
		air = minf(1.0,air + dt * 0.85)
	else:
		air = maxf(0.0,air - dt * (1.4 if sprinting else 1.0) / air_time)
		if air <= 0.0: health = maxf(0.0,health - dt * 0.06)

func advance(event: String, amount := 1.0) -> void:
	if event == task: score = minf(goal, score + amount)

func tick(dt: float) -> void:
	elapsed += dt
	pulse = maxf(0, pulse - dt)
	wait = maxf(0, wait - dt)
	nest_wait = maxf(0.0, nest_wait - dt)
	patrol = maxf(0.0, patrol - dt)
	cd = maxf(0, cd - dt)
	shielding = maxf(0, shielding - dt)
	energy = maxf(0.0, energy - dt * 0.0035)
	if energy <= 0.0: health = maxf(0.0, health - dt * 0.025)
