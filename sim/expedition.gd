extends RefCounted
## One wild life. A species' chance in the expedition is separate from the
## biomass and head count of its habitat and from the 22 story roles.
const RANKS := [
	"grass leaves canopy treefruit fruit flowers waterplants algae fungi rivermicrobes worms ants termites mites plankton snails smallfish frog rat",
	"beetles crickets butterflies bees flies aquatic prawns crabs treefrog toad lizard hummingbird tapeti agouti paca armadillo tortoise",
	"spiders armyants tambaqui stingray iguana turtle groundsnake antbird macaw hoatzin curassow bat vampire opossum anteater sloth squirrelmonkey howler tegu tayra margay catfish",
	"piranha viper toucan kingfisher owl vulture capuchin coati capybara deer peccary ocelot caiman otter eel",
	"boa arapaima dolphin tapir manatee",
	"harpy jaguar puma blackcaiman anaconda"]
const AIR := ["bee", "fly", "damselfly", "mosquito", "butterfly", "mayfly"]
const DIVE := ["smallfish", "piranha", "catfish", "tambaqui", "arapaima", "eel", "stingray", "dolphin", "manatee", "algae", "plankton", "rivermicrobes"]
const BANK := ["kingfisher", "otter", "caiman", "blackcaiman", "anaconda", "capybara", "turtle"]
const CLIMB := ["sloth", "squirrelmonkey", "howler", "capuchin", "treefrog", "iguana", "margay", "opossum"]
const TASKS := {
	"plant": ["grow", "spread"], "fungus": ["grow", "spread"],
	"drift": ["absorb", "split"], "colony": ["deliver", "roam"],
	"fly": ["roam", "soar", "feed"], "swim": ["roam", "dive", "feed"],
	"walk": ["roam", "feed"], "climb": ["roam", "feed", "climb"]}
const TITLES := {"grow":"Reach full size", "spread":"Establish two offspring", "absorb":"Absorb nutrients", "split":"Multiply twice",
	"deliver":"Return food to the nest", "roam":"Travel", "soar":"Fly above ground", "dive":"Swim below the surface",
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
var health := 1.0
var energy := 0.72
var growth := 0.3
var moisture := 0.62
var carrying := false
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

func _init(w: FoodWeb, seed_id := -1) -> void:
	web = w
	if seed_id >= 0: rng.seed = seed_id
	else: rng.randomize()
	for i in RANKS.size():
		for g: String in RANKS[i].split(" "): ranks[g] = i + 1
		draws.append([])
		weights.append(PackedFloat32Array())
	for k: Dictionary in web.kinds.values():
		var r: int = ranks[k.group] - 1
		draws[r].append(k.id)
		var odds: PackedFloat32Array = weights[r]
		odds.append(weight(k))
		weights[r] = odds

func weight(k: Dictionary) -> float:
	var s: Dictionary = web.species[k.group]
	# The group, not the number of relatives in the guide, sets the odds.
	var ease: float = Progress.BIRTH_WEIGHT.get(k.group, 1.0)
	if s.kind in ["producer", "decomposer"]: ease = 0.30
	elif s.kind == "animal": ease *= 1.4
	var relative := clampf(pow(k.n, 0.23), 0.80, 1.20)
	return ease * relative / float(web.kinds_of(k.group).size())

func draw(stage: int) -> String:
	return draws[stage - 1][rng.rand_weighted(weights[stage - 1])]

func root() -> bool: return style == "plant" or style == "fungus"
func aquatic() -> bool: return style in ["swim", "drift"] or group == "waterplants"
func finished() -> bool: return score >= goal

func start(id: String, place: String, shape: String) -> void:
	kind = id
	group = web.kinds[kind].group
	var s: Dictionary = web.species[group]
	rank = ranks[group]
	style = "walk"
	if group in ["algae", "rivermicrobes"]: style = "drift"
	elif s.kind == "producer": style = "plant"
	elif group == "fungi": style = "fungus"
	elif group == "ants" and place == "soil": style = "colony"
	elif group in DIVE or place in ["bed", "top", "drift"] or id == "pipa_pipa": style = "swim"
	elif web.has_trait(group, "flies") or s.group == "bird" or shape in AIR: style = "fly"
	elif group in CLIMB or place == "trunk": style = "climb"
	diet.clear()
	pools.clear()
	for link: Dictionary in web.eats(group):
		if not web.takes(id, link): continue
		if id == "ornidia_obesa" and link.food in ["capybara","tapir"]: continue
		diet.append(link.food)
		if web.species[link.food].kind != "animal" and link.food != "carrion": pools.append(link.food)
	var choices: Array = TASKS[style].duplicate()
	if pools.is_empty() and not diet.is_empty() and not root() and style != "drift":
		# Hunters can patrol or hunt. No stage depends on a rare species.
		choices.erase("feed")
		if style == "walk": choices.append("hunt")
	task = choices[rng.randi() % choices.size()]
	goal = {"grow": 1, "spread": 2, "split": 2, "absorb": 4, "deliver": 1, "soar": 10, "dive": 10,
		"climb": 2, "feed": 3, "hunt": 1}.get(task, 45.0 if s.kind == "animal" else 3.0)
	score = 0.0
	health = 1.0
	energy = 0.72
	growth = 0.3
	moisture = 0.62
	carrying = false
	elapsed = 0.0
	wait = 0.0
	pulse = 0.0
	cd = 0.0
	shielding = 0.0

func advance(event: String, amount := 1.0) -> void:
	if event == task: score = minf(goal, score + amount)

func tick(dt: float) -> void:
	elapsed += dt
	pulse = maxf(0, pulse - dt)
	wait = maxf(0, wait - dt)
	cd = maxf(0, cd - dt)
	shielding = maxf(0, shielding - dt)
	if not finished():
		energy = maxf(0.0, energy - dt * (0.002 if root() else 0.0035))
		if energy <= 0.0: health = maxf(0.0, health - dt * 0.025)
