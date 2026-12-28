class_name Roles
extends RefCounted
## The animals you can be. grow: growth from one
## day of good food. Distances in metres, speeds in metres per second.
## Skill 1 is on the mouse button, skill 2 on Q or always working. Both grow stronger with you.

const ALL := {
	"frog": {
		"kind": "dendrobates_tinctorius", "grow": 0.62, "rank": 1, "name": "Poison dart frog", "moves": "hop",
		"text": "Four grams, and deadly to bite. You hunt ants and mites on the forest floor, and must keep your skin wet.",
		"stalk": 0.08, "walk": 0.28, "run": 1.1, "swim": 0.5, "leap": 3.4, "leap_time": 0.42, "leap_cost": 0.14, "leap_up": 0.35,
		"night": 0.45, "colour": 1.06, "fov": 76.0, "search": 0.8, "near": 6.0, "far": 30.0, "attack": "leap", "special": "",
		"skill1": ["Leap", "Click. A long jump away from danger."], "skill2": ["Toxic skin", "Always working. What bites you is poisoned and lets go."], "sense": ["Quick eyes", "You notice every small movement near you."],
		"quests": [
			{"id": "insects", "text": "Eat 4 kinds of small animals", "goal": 4, "on": "ate", "distinct": "group", "need": {"class": "invertebrate"}},
			{"id": "tadpole", "text": "Carry your tadpole to a small pool", "goal": 1, "on": "delivered"},
			{"id": "poison", "text": "Survive a bite thanks to your poison", "goal": 1, "on": "poisoned"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"}]},
	"piranha": {
		"kind": "pygocentrus_nattereri", "grow": 0.4, "rank": 1, "name": "Red-bellied piranha", "moves": "fish",
		"text": "You never leave the river. Eat small fish, fruit and the dead, and nip pieces from animals far larger than you.",
		"stalk": 0.35, "walk": 0.9, "run": 3.8, "swim": 0.9, "leap": 5.0, "leap_time": 0.22, "leap_cost": 0.10, "leap_up": 0.0,
		"night": 0.6, "colour": 1.0, "fov": 76.0, "search": 2.5, "near": 9.0, "far": 38.0, "attack": "bite", "special": "frenzy",
		"skill1": ["Shear bite", "Click. Cuts out flesh and makes a wound that bleeds."], "skill2": ["Frenzy", "Q, when blood is near. Faster and stronger for a short time."], "sense": ["Blood in the water", "You smell wounds and dead animals from far away."],
		"quests": [
			{"id": "larger", "text": "Feed on an animal larger than you", "goal": 1, "on": "ate", "need": {"larger": true}},
			{"id": "hunters", "text": "Escape a hunter 2 times", "goal": 2, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 kinds of food", "goal": 5, "on": "ate", "distinct": "group"},
			{"id": "frenzy", "text": "Feed 3 times in a frenzy", "goal": 3, "on": "ate", "need": {"frenzy": true}},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"tapeti": {
		"kind": "sylvilagus_brasiliensis", "grow": 0.8, "rank": 2, "name": "Tapeti", "moves": "walk",
		"text": "A jungle rabbit. Almost every hunter wants you. Eat plants, stay near cover, and run better than they do.",
		"stalk": 0.35, "walk": 1.0, "run": 8.6, "swim": 0.8, "leap": 9.5, "leap_time": 0.34, "leap_cost": 0.16, "leap_up": 0.12,
		"night": 0.8, "colour": 0.80, "fov": 90.0, "search": 1.6, "near": 14.0, "far": 50.0, "attack": "zigzag", "special": "",
		"skill1": ["Zigzag burst", "Click with A or D. A sharp turn that can shake off a hunter."], "skill2": ["Freeze", "Press C and keep still. You are almost invisible."], "sense": ["Great ears", "You hear where every moving animal is."],
		"quests": [
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "chases", "text": "Escape 3 chases in a row without a bite", "goal": 3, "on": "escaped", "breaks": "bitten"},
			{"id": "frozen", "text": "Freeze while a hunter passes within 12 metres", "goal": 1, "on": "unnoticed"}]},
	"ocelot": {
		"kind": "leopardus_pardalis", "grow": 0.75, "rank": 3, "name": "Ocelot", "moves": "walk",
		"text": "A silent hunter of the night. Strong for its size, but jaguars and boas are stronger.",
		"stalk": 0.9, "walk": 2.2, "run": 9.5, "swim": 1.1, "leap": 8.4, "leap_time": 0.62, "leap_cost": 0.22, "leap_up": 0.75,
		"night": 1.0, "colour": 0.86, "fov": 64.0, "search": 7.0, "near": 20.0, "far": 58.0, "attack": "pounce", "special": "",
		"skill1": ["Pounce", "Click. Strongest when the prey has not noticed you."], "skill2": ["Silent stalk", "Press C. Your steps make almost no sound."], "sense": ["Night eyes", "You see well when others are blind."],
		"quests": [
			{"id": "unseen", "text": "Make 3 kills without being noticed", "goal": 3, "on": "kill", "need": {"unseen": true}},
			{"id": "places", "text": "Kill in the dark, on land by day, and at the water", "goal": 3, "on": "kill", "distinct": "place"},
			{"id": "keep", "text": "Guard your kill for a minute, then eat from it again", "goal": 1, "on": "ate", "need": {"own": true}},
			{"id": "prey", "text": "Hunt 4 different species", "goal": 4, "on": "kill", "distinct": "kind"}]},
	"caiman": {
		"kind": "caiman_crocodilus", "grow": 0.3, "rank": 3, "name": "Spectacled caiman", "moves": "both",
		"text": "Patience with teeth. Wait in the water until something comes to drink.",
		"stalk": 0.25, "walk": 0.6, "run": 3.0, "swim": 2.4, "leap": 7.5, "leap_time": 0.42, "leap_cost": 0.24, "leap_up": 0.12,
		"night": 0.9, "colour": 0.90, "fov": 68.0, "search": 18.0, "near": 14.0, "far": 50.0, "attack": "lunge", "special": "roll",
		"skill1": ["Ambush lunge", "Click. Much stronger when you start from the water."], "skill2": ["Death roll", "Q beside prey. Holds it and tears it down."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "shore", "text": "Catch a land animal at the water", "goal": 1, "on": "kill", "need": {"shore": true}},
			{"id": "territory", "text": "Hold one stretch of water for 8 hours", "goal": 8, "on": "held", "unit": "h", "breaks": "left"},
			{"id": "hunters", "text": "Survive an attack or chase by a great hunter", "goal": 1, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 kinds of food", "goal": 5, "on": "ate", "distinct": "group"}]},
	"jaguar": {
		"kind": "panthera_onca", "grow": 0.75, "rank": 4, "name": "Jaguar", "moves": "walk",
		"text": "Nothing hunts you now. Hunger, wounds and peccary herds are what kill a jaguar.",
		"stalk": 0.9, "walk": 2.0, "run": 11.0, "swim": 1.8, "leap": 9.6, "leap_time": 0.66, "leap_cost": 0.24, "leap_up": 0.8,
		"night": 1.0, "colour": 0.88, "fov": 62.0, "search": 12.0, "near": 22.0, "far": 62.0, "attack": "pounce", "special": "roar",
		"skill1": ["Skull bite", "Click. A pounce that ends in the strongest bite of any cat."], "skill2": ["Roar", "Q. Everything near you panics and shows itself."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "species", "text": "Hunt 5 different species", "goal": 5, "on": "kill", "distinct": "kind"},
			{"id": "days", "text": "Live 7 days as a jaguar", "goal": 7, "on": "day", "unit": "days"}]},
}

static func of_rank(rank: int) -> Array:
	return ALL.keys().filter(func(r: String) -> bool: return ALL[r].rank == rank)
