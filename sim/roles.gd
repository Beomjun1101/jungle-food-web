class_name Roles
extends RefCounted
## The animals you can be. grow: growth from one
## day of good food. Distances in metres, speeds in metres per second.
## The controls are the same for everyone: the mouse button strikes, Space jumps, Q is the one skill
## of this animal. hit, jump and dash say how each of them moves you:
## metres per second, seconds, strength it costs, metres high.

const ALL := {
	"frog": {
		"kind": "dendrobates_tinctorius", "grow": 0.62, "rank": 1, "name": "Poison dart frog", "moves": "hop",
		"text": "Four grams, and deadly to bite. You hunt ants and mites on the forest floor, and must keep your skin wet.",
		"stalk": 0.08, "walk": 0.28, "run": 1.1, "swim": 0.5, "hit": [], "jump": [3.4, 0.42, 0.14, 0.35], "dash": [], "grip": 0.0,
		"night": 0.45, "colour": 1.06, "fov": 76.0, "search": 0.8, "near": 6.0, "far": 30.0, "click": "tongue", "special": "burst",
		"strike": ["Tongue", "A sticky tongue that picks up insects close to you."], "leap": ["Leap", "A long jump away from danger."], "skill": ["Poison burst", "Your skin pours out poison. Hunters near you let go and flee."], "sense": ["Quick eyes", "You notice every small movement near you."],
		"quests": [
			{"id": "insects", "text": "Eat 4 kinds of small animals", "goal": 4, "on": "ate", "distinct": "group", "need": {"class": "invertebrate"}},
			{"id": "tadpole", "text": "Carry your tadpole to a small pool", "goal": 1, "on": "delivered"},
			{"id": "poison", "text": "Survive a bite thanks to your poison", "goal": 1, "on": "poisoned"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"}]},
	"piranha": {
		"kind": "pygocentrus_nattereri", "grow": 0.4, "rank": 1, "name": "Red-bellied piranha", "moves": "fish",
		"text": "You never leave the river. Eat small fish, fruit and the dead, and nip pieces from animals far larger than you.",
		"stalk": 0.35, "walk": 0.9, "run": 3.8, "swim": 0.9, "hit": [5.0, 0.22, 0.10, 0.0], "jump": [6.6, 0.30, 0.14, 0.0], "dash": [], "grip": 0.9,
		"night": 0.6, "colour": 1.0, "fov": 76.0, "search": 2.5, "near": 9.0, "far": 38.0, "click": "bite", "special": "frenzy",
		"strike": ["Shear bite", "Cuts out flesh and makes a wound that bleeds."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Frenzy", "Needs blood in the water. Faster and stronger for a short time."], "sense": ["Blood in the water", "You smell wounds and dead animals from far away."],
		"quests": [
			{"id": "larger", "text": "Feed on an animal larger than you", "goal": 1, "on": "ate", "need": {"larger": true}},
			{"id": "hunters", "text": "Escape a hunter 2 times", "goal": 2, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 kinds of food", "goal": 5, "on": "ate", "distinct": "group"},
			{"id": "frenzy", "text": "Feed 3 times in a frenzy", "goal": 3, "on": "ate", "need": {"frenzy": true}},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"tapeti": {
		"kind": "sylvilagus_brasiliensis", "grow": 0.8, "rank": 2, "name": "Tapeti", "moves": "walk",
		"text": "A jungle rabbit. Almost every hunter wants you. Eat plants, stay near cover, and run better than they do.",
		"stalk": 0.35, "walk": 1.0, "run": 8.6, "swim": 0.8, "hit": [], "jump": [6.4, 0.42, 0.12, 0.50], "dash": [9.5, 0.34, 0.16, 0.12], "grip": 0.0,
		"night": 0.8, "colour": 0.80, "fov": 90.0, "search": 1.6, "near": 14.0, "far": 50.0, "click": "kick", "special": "zigzag",
		"strike": ["Kick", "Both hind legs against what is close to you. It may let go."], "leap": ["Leap", "A long, high jump over roots and logs."], "skill": ["Zigzag", "A sharp turn to one side, A or D. It can shake off a hunter."], "sense": ["Great ears", "You hear where every moving animal is. Lie low with C and keep still: you are almost invisible."],
		"quests": [
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "chases", "text": "Escape 3 chases in a row without a bite", "goal": 3, "on": "escaped", "breaks": "bitten"},
			{"id": "frozen", "text": "Freeze while a hunter passes within 12 metres", "goal": 1, "on": "unnoticed"}]},
	"ocelot": {
		"kind": "leopardus_pardalis", "grow": 0.75, "rank": 3, "name": "Ocelot", "moves": "walk",
		"text": "A silent hunter of the night. Strong for its size, but jaguars and boas are stronger.",
		"stalk": 0.9, "walk": 2.2, "run": 9.5, "swim": 1.1, "hit": [5.4, 0.26, 0.11, 0.06], "jump": [5.6, 0.56, 0.14, 0.95], "dash": [8.4, 0.62, 0.22, 0.75], "grip": 0.72,
		"night": 1.0, "colour": 0.86, "fov": 64.0, "search": 7.0, "near": 20.0, "far": 58.0, "click": "bite", "special": "pounce",
		"strike": ["Claw and bite", "A quick grab at something close."], "leap": ["Jump", "High enough for a log or a root. Click in the air to strike."], "skill": ["Pounce", "A long leap on to your prey. Strongest when it has not noticed you."], "sense": ["Night eyes", "You see well when others are blind. Low with C, your steps are almost silent."],
		"quests": [
			{"id": "unseen", "text": "Make 3 kills without being noticed", "goal": 3, "on": "kill", "need": {"unseen": true}},
			{"id": "places", "text": "Kill in the dark, on land by day, and at the water", "goal": 3, "on": "kill", "distinct": "place"},
			{"id": "keep", "text": "Guard your kill for a minute, then eat from it again", "goal": 1, "on": "ate", "need": {"own": true}},
			{"id": "prey", "text": "Hunt 4 different species", "goal": 4, "on": "kill", "distinct": "kind"}]},
	"caiman": {
		"kind": "caiman_crocodilus", "grow": 0.3, "rank": 3, "name": "Spectacled caiman", "moves": "both",
		"text": "Patience with teeth. Wait in the water until something comes to drink.",
		"stalk": 0.25, "walk": 0.6, "run": 3.0, "swim": 2.4, "hit": [7.5, 0.42, 0.20, 0.12], "jump": [4.2, 0.40, 0.18, 0.40], "dash": [], "grip": 0.9,
		"night": 0.9, "colour": 0.90, "fov": 68.0, "search": 18.0, "near": 14.0, "far": 50.0, "click": "bite", "special": "roll",
		"strike": ["Lunge", "Jaws first, over a short way. Strongest from the water."], "leap": ["Push off", "A strike of the tail that lifts you up a bank."], "skill": ["Death roll", "Beside prey. Holds it and tears it down."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "shore", "text": "Catch a land animal at the water", "goal": 1, "on": "kill", "need": {"shore": true}},
			{"id": "territory", "text": "Hold one stretch of water for 8 hours", "goal": 8, "on": "held", "unit": "h", "breaks": "left"},
			{"id": "hunters", "text": "Survive an attack or chase by a great hunter", "goal": 1, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 kinds of food", "goal": 5, "on": "ate", "distinct": "group"}]},
	"jaguar": {
		"kind": "panthera_onca", "grow": 0.75, "rank": 4, "name": "Jaguar", "moves": "walk",
		"text": "Nothing hunts you now. Hunger, wounds and peccary herds are what kill a jaguar.",
		"stalk": 0.9, "walk": 2.0, "run": 11.0, "swim": 1.8, "hit": [6.4, 0.32, 0.14, 0.10], "jump": [6.6, 0.62, 0.18, 1.05], "dash": [], "grip": 0.95,
		"night": 1.0, "colour": 0.88, "fov": 62.0, "search": 12.0, "near": 22.0, "far": 62.0, "click": "bite", "special": "roar",
		"strike": ["Skull bite", "The strongest bite of any cat."], "leap": ["Jump", "Far and high. Click in the air to strike."], "skill": ["Roar", "Everything near you panics and shows itself."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "species", "text": "Hunt 5 different species", "goal": 5, "on": "kill", "distinct": "kind"},
			{"id": "days", "text": "Live 7 days as a jaguar", "goal": 7, "on": "day", "unit": "days"}]},
	"agouti": {
		"kind": "dasyprocta_leporina", "grow": 0.80, "rank": 2, "name": "Red-rumped agouti", "moves": "walk",
		"text": "Listen for footsteps as you search the forest floor for fallen fruit. A sharp bite can buy time to run.",
		"stalk": 0.4, "walk": 1.2, "run": 7.8, "swim": 0.9, "hit": [2.4, 0.17, 0.08, 0.04], "jump": [6.0, 0.46, 0.12, 0.56], "dash": [], "grip": 0.0,
		"night": 0.55, "colour": 0.93, "fov": 86.0, "search": 1.4, "near": 14.0, "far": 50.0, "click": "bite", "special": "sniff",
		"strike": ["Incisors", "Bite a nearby hunter to break its grip."], "leap": ["Leap", "Spring over roots and away from a hunter."], "skill": ["Sniff", "Find fallen fruit by scent for 12 seconds. Get close and press E."], "sense": ["Alert ears", "Listen for animals moving or feeding nearby."],
		"quests": [
			{"id": "sniffed", "text": "Find and eat 2 fallen fruits by scent", "goal": 2, "on": "ate", "need": {"scented": true}},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "hunters", "text": "Escape a hunter 2 times", "goal": 2, "on": "escaped"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"otter": {
		"kind": "pteronura_brasiliensis", "grow": 0.65, "rank": 3, "name": "Giant otter", "moves": "both",
		"text": "Follow ripples along the bank. In the river a stroke of your tail sends you racing after fish.",
		"stalk": 0.45, "walk": 1.4, "run": 5.6, "swim": 3.5, "hit": [5.3, 0.26, 0.11, 0.06], "jump": [4.9, 0.45, 0.13, 0.48], "dash": [7.6, 0.50, 0.20, 0.0], "grip": 0.78,
		"night": 0.65, "colour": 0.95, "fov": 74.0, "search": 3.0, "near": 16.0, "far": 52.0, "click": "bite", "special": "rush",
		"strike": ["Snap", "Catch a fish or grab prey between your teeth."], "leap": ["Push off", "Leap out of the water onto the bank."], "skill": ["River rush", "While swimming, aim at a school of fish and dash through it to catch one."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "rushfish", "text": "Catch 3 small fish with River rush", "goal": 3, "on": "ate", "need": {"rush": true}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "foods", "text": "Eat 5 kinds of food", "goal": 5, "on": "ate", "distinct": "group"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"puma": {
		"kind": "puma_concolor", "grow": 0.72, "rank": 4, "name": "Puma", "moves": "walk",
		"text": "Creep downwind of prey and close the last few metres in one long leap.",
		"stalk": 0.8, "walk": 2.3, "run": 11.8, "swim": 1.3, "hit": [6.1, 0.29, 0.12, 0.09], "jump": [6.8, 0.65, 0.16, 1.15], "dash": [9.0, 0.74, 0.26, 1.4], "grip": 0.86,
		"night": 1.0, "colour": 0.88, "fov": 65.0, "search": 10.0, "near": 22.0, "far": 62.0, "click": "bite", "special": "bound",
		"strike": ["Claw and bite", "A quick grab at something close."], "leap": ["Jump", "Far and high. Click in the air to strike."], "skill": ["Ambush leap", "Spring forward from land and seize prey as you land. C muffles your approach."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "bound", "text": "Hunt 3 animals with Ambush leap", "goal": 3, "on": "kill", "need": {"move": "bound"}},
			{"id": "days", "text": "Live 7 days as a puma", "goal": 7, "on": "day", "unit": "days"}]},
	"blackcaiman": {
		"kind": "melanosuchus_niger", "grow": 0.45, "rank": 4, "name": "Black caiman", "moves": "both",
		"text": "Float still with just your eyes above the water. Drive up the bank when prey comes to drink.",
		"stalk": 0.2, "walk": 0.55, "run": 2.7, "swim": 2.7, "hit": [7.1, 0.40, 0.22, 0.12], "jump": [3.9, 0.42, 0.19, 0.35], "dash": [8.8, 0.48, 0.30, 0.25], "grip": 0.96,
		"night": 0.95, "colour": 0.9, "fov": 69.0, "search": 16.0, "near": 18.0, "far": 58.0, "click": "bite", "special": "surge",
		"strike": ["Lunge", "Jaws first, over a short way. Strongest from the water."], "leap": ["Push off", "A strike of the tail that lifts you up a bank."], "skill": ["Shore ambush", "While swimming, surge forward with open jaws to grab prey at the bank."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "surge", "text": "Hunt 3 animals with Shore ambush", "goal": 3, "on": "kill", "need": {"move": "surge"}},
			{"id": "days", "text": "Live 7 days as a black caiman", "goal": 7, "on": "day", "unit": "days"}]},
}

static func of_rank(rank: int) -> Array:
	return ALL.keys().filter(func(r: String) -> bool: return ALL[r].rank == rank)
