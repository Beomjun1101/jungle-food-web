class_name Roles
extends RefCounted
## The animals you can be. grow: growth from one
## day of good food. Distances in metres, speeds in metres per second.
## The controls are the same for everyone: the mouse button strikes, Space jumps, Q is the one skill
## of this animal. hit, jump and dash say how each of them moves you:
## metres per second, seconds, strength it costs, metres high.

const MAX_RANK := 6
const ALL := {
	"frog": {
		"kind": "dendrobates_tinctorius", "grow": 0.62, "rank": 1, "name": "Poison dart frog", "moves": "hop",
		"text": "Four grams, and deadly to bite. You hunt ants and mites on the forest floor, and must keep your skin wet.",
		"stalk": 0.08, "walk": 0.28, "run": 1.1, "swim": 0.5, "hit": [], "jump": [3.4, 0.42, 0.14, 0.35], "dash": [], "grip": 0.0,
		"night": 0.45, "colour": 1.06, "fov": 76.0, "search": 0.8, "near": 6.0, "far": 30.0, "click": "tongue", "special": "burst",
		"strike": ["Tongue", "A sticky tongue that picks up insects close to you."], "leap": ["Leap", "A long jump away from danger."], "skill": ["Poison burst", "Your skin pours out poison. Hunters near you let go and flee."], "sense": ["Quick eyes", "You notice every small movement near you."],
		"quests": [
			{"id": "insects", "text": "Eat 4 different invertebrate species", "goal": 4, "on": "ate", "distinct": "kind", "need": {"class": "invertebrate"}},
			{"id": "tadpole", "text": "Carry your tadpole to a small pool", "goal": 1, "on": "delivered"},
			{"id": "poison", "text": "Survive a bite thanks to your poison", "goal": 1, "on": "poisoned"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"}]},
	"piranha": {
		"kind": "pygocentrus_nattereri", "grow": 0.4, "rank": 1, "name": "Red-bellied piranha", "moves": "fish",
		"text": "You never leave the river. Eat small fish, fruit and the dead, and nip pieces from animals far larger than you.",
		"stalk": 0.35, "walk": 0.9, "run": 3.8, "swim": 0.9, "hit": [5.0, 0.22, 0.1, 0.0], "jump": [6.6, 0.3, 0.14, 0.0], "dash": [], "grip": 0.9,
		"night": 0.6, "colour": 1.0, "fov": 76.0, "search": 2.5, "near": 9.0, "far": 38.0, "click": "bite", "special": "frenzy",
		"strike": ["Shear bite", "Cuts out flesh and makes a wound that bleeds."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Frenzy", "Needs blood in the water. Faster and stronger for a short time."], "sense": ["Blood in the water", "You smell wounds and dead animals from far away."],
		"quests": [
			{"id": "larger", "text": "Feed on an animal larger than you", "goal": 1, "on": "ate", "need": {"larger": true}},
			{"id": "hunters", "text": "Escape a hunter 2 times", "goal": 2, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 different species", "goal": 5, "on": "ate", "distinct": "kind"},
			{"id": "frenzy", "text": "Feed 3 times in a frenzy", "goal": 3, "on": "ate", "need": {"frenzy": true}},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"rat": {
		"kind": "proechimys_cuvieri", "grow": 0.92, "rank": 1, "name": "Cuvier's spiny rat", "moves": "walk",
		"text": "Live under roots, listen for footsteps and dart out to forage after dark.",
		"stalk": 0.22, "walk": 0.8, "run": 5.0, "swim": 0.64, "hit": [1.6, 0.16, 0.06, 0.025], "jump": [4.2, 0.37, 0.09, 0.28], "dash": [6.5, 0.42, 0.12, 0.06], "grip": 0.0,
		"night": 0.95, "colour": 0.8, "fov": 88.0, "search": 1.0, "near": 9.0, "far": 40.0, "click": "bite", "special": "scurry",
		"strike": ["Incisors", "Bite a nearby hunter to break its grip."], "leap": ["Leap", "Spring over roots and away from a hunter."], "skill": ["Scurry", "Dash forward on land and slip out of sight for a moment."], "sense": ["Alert ears", "Listen for animals moving or feeding nearby."],
		"quests": [
			{"id": "fallen", "text": "Eat fruit 3 times", "goal": 3, "on": "ate", "need": {"group": "fruit"}},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"tapeti": {
		"kind": "sylvilagus_brasiliensis", "grow": 0.8, "rank": 2, "name": "Tapeti", "moves": "walk",
		"text": "A jungle rabbit. Almost every hunter wants you. Eat plants, stay near cover, and run better than they do.",
		"stalk": 0.35, "walk": 1.0, "run": 8.6, "swim": 0.8, "hit": [], "jump": [6.4, 0.42, 0.12, 0.5], "dash": [9.5, 0.34, 0.16, 0.12], "grip": 0.0,
		"night": 0.8, "colour": 0.8, "fov": 90.0, "search": 1.6, "near": 14.0, "far": 50.0, "click": "kick", "special": "zigzag",
		"strike": ["Kick", "Both hind legs against what is close to you. It may let go."], "leap": ["Leap", "A long, high jump over roots and logs."], "skill": ["Zigzag", "A sharp turn to one side, A or D. It can shake off a hunter."], "sense": ["Great ears", "You hear where every moving animal is. Lie low with C and keep still: you are almost invisible."],
		"quests": [
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "chases", "text": "Escape 3 chases in a row without a bite", "goal": 3, "on": "escaped", "breaks": "bitten"},
			{"id": "frozen", "text": "Freeze while a hunter passes within 12 metres", "goal": 1, "on": "unnoticed"}]},
	"agouti": {
		"kind": "dasyprocta_leporina", "grow": 0.8, "rank": 2, "name": "Red-rumped agouti", "moves": "walk",
		"text": "Listen for footsteps as you search the forest floor for fallen fruit. A sharp bite can buy time to run.",
		"stalk": 0.4, "walk": 1.2, "run": 7.8, "swim": 0.9, "hit": [2.4, 0.17, 0.08, 0.04], "jump": [6.0, 0.46, 0.12, 0.56], "dash": [], "grip": 0.0,
		"night": 0.55, "colour": 0.93, "fov": 86.0, "search": 1.4, "near": 14.0, "far": 50.0, "click": "bite", "special": "sniff",
		"strike": ["Incisors", "Bite a nearby hunter to break its grip."], "leap": ["Leap", "Spring over roots and away from a hunter."], "skill": ["Sniff", "Find fallen fruit by scent for 12 seconds. Get close and press E."], "sense": ["Alert ears", "Listen for animals moving or feeding nearby."],
		"quests": [
			{"id": "sniffed", "text": "Find and eat 2 fallen fruits by scent", "goal": 2, "on": "ate", "need": {"scented": true}},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "hunters", "text": "Escape a hunter 2 times", "goal": 2, "on": "escaped"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"paca": {
		"kind": "cuniculus_paca", "grow": 0.79, "rank": 2, "name": "Lowland paca", "moves": "walk",
		"text": "Stay near a river. A fast plunge into the water can shake a hunter off your trail.",
		"stalk": 0.3, "walk": 1.3, "run": 7.0, "swim": 2.4, "hit": [2.5, 0.18, 0.08, 0.04], "jump": [6.0, 0.46, 0.11, 0.42], "dash": [8.6, 0.55, 0.16, 0.2], "grip": 0.0,
		"night": 0.94, "colour": 0.86, "fov": 82.0, "search": 1.6, "near": 14.0, "far": 51.0, "click": "bite", "special": "splash",
		"strike": ["Incisors", "Bite a nearby hunter to break its grip."], "leap": ["Leap", "Spring over roots and away from a hunter."], "skill": ["Plunge", "Dash towards the river. Entering water breaks a chase."], "sense": ["Alert ears", "Listen for animals moving or feeding nearby."],
		"quests": [
			{"id": "waterdash", "text": "Dash into water from land twice", "goal": 2, "on": "splashed"},
			{"id": "plants", "text": "Eat 6 species of plants", "goal": 6, "on": "ate", "distinct": "kind", "need": {"class": "plant"}},
			{"id": "fallen", "text": "Eat fruit 3 times", "goal": 3, "on": "ate", "need": {"group": "fruit"}},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"armadillo": {
		"kind": "dasypus_novemcinctus", "grow": 0.76, "rank": 2, "name": "Nine-banded armadillo", "moves": "walk",
		"text": "Search the soil for ants and termites. Use your claws where you have not fed before.",
		"stalk": 0.32, "walk": 1.1, "run": 5.9, "swim": 0.8, "hit": [2.0, 0.2, 0.07, 0.03], "jump": [2.6, 0.53, 0.12, 0.87], "dash": [], "grip": 0.0,
		"night": 0.87, "colour": 0.77, "fov": 79.0, "search": 1.5, "near": 13.0, "far": 48.0, "click": "bite", "special": "dig", "cost": 0.13,
		"strike": ["Defensive bite", "Bite a nearby hunter to break its grip."], "leap": ["Startle jump", "Leap high to evade a sudden attack."], "skill": ["Dig", "Dig up a meal of ants or termites on fresh ground."], "sense": ["Alert ears", "Listen for animals moving or feeding nearby."],
		"quests": [
			{"id": "dug", "text": "Dig for insects and eat 3 times", "goal": 3, "on": "ate", "need": {"dug": true}},
			{"id": "tiny", "text": "Eat 3 invertebrates", "goal": 3, "on": "ate", "need": {"class": "invertebrate"}},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"tegu": {
		"kind": "tupinambis_teguixin", "grow": 0.74, "rank": 3, "name": "Gold tegu", "moves": "walk",
		"text": "Hunt lizards, forage for fruit and use your long tail against pursuers.",
		"stalk": 0.42, "walk": 1.6, "run": 7.6, "swim": 1.1, "hit": [4.0, 0.24, 0.1, 0.04], "jump": [4.6, 0.42, 0.13, 0.49], "dash": [], "grip": 0.75,
		"night": 0.49, "colour": 1.0, "fov": 77.0, "search": 3.0, "near": 14.0, "far": 50.0, "click": "bite", "special": "lash", "cost": 0.18,
		"strike": ["Bite", "A quick grab at something close."], "leap": ["Jump", "High enough for a log or a root. Click in the air to strike."], "skill": ["Tail lash", "Sweep nearby hunters away with your tail."], "sense": ["Ground vibrations", "Feel the steps of animals on the ground."],
		"quests": [
			{"id": "tiny", "text": "Eat 3 invertebrates", "goal": 3, "on": "ate", "need": {"class": "invertebrate"}},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"},
			{"id": "foods", "text": "Eat 5 different species", "goal": 5, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"tayra": {
		"kind": "eira_barbara", "grow": 0.75, "rank": 3, "name": "Tayra", "moves": "walk",
		"text": "Hunt small mammals and track ripe fruit by scent between hunts.",
		"stalk": 0.65, "walk": 1.85, "run": 8.7, "swim": 1.2, "hit": [5.1, 0.25, 0.1, 0.07], "jump": [5.8, 0.56, 0.14, 0.89], "dash": [], "grip": 0.76,
		"night": 0.72, "colour": 0.96, "fov": 72.0, "search": 4.0, "near": 18.0, "far": 55.0, "click": "bite", "special": "sniff", "cost": 0.06,
		"strike": ["Claw and bite", "A quick grab at something close."], "leap": ["Jump", "High enough for a log or a root. Click in the air to strike."], "skill": ["Sniff", "Find fallen fruit by scent for 12 seconds. Get close and press E."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "sniffed", "text": "Find and eat 2 fallen fruits by scent", "goal": 2, "on": "ate", "need": {"scented": true}},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"margay": {
		"kind": "leopardus_wiedii", "grow": 0.73, "rank": 3, "name": "Margay", "moves": "walk",
		"text": "Move quietly at night. Watch the ground under branches for rats and lizards.",
		"stalk": 0.68, "walk": 1.9, "run": 8.9, "swim": 1.0, "hit": [4.9, 0.23, 0.1, 0.06], "jump": [5.9, 0.65, 0.14, 1.17], "dash": [7.6, 0.62, 0.2, 1.05], "grip": 0.73,
		"night": 1.0, "colour": 0.85, "fov": 69.0, "search": 5.0, "near": 18.0, "far": 56.0, "click": "bite", "special": "pounce",
		"strike": ["Claw and bite", "A quick grab at something close."], "leap": ["Jump", "High enough for a log or a root. Click in the air to strike."], "skill": ["Pounce", "A long leap on to your prey. Strongest when it has not noticed you."], "sense": ["Night eyes", "You see well when others are blind. Low with C, your steps are almost silent."],
		"quests": [
			{"id": "pounced", "text": "Catch 2 animals by pouncing", "goal": 2, "on": "kill", "need": {"move": "pounce"}},
			{"id": "unseen", "text": "Make 3 kills without being noticed", "goal": 3, "on": "kill", "need": {"unseen": true}},
			{"id": "far", "text": "Cross 120 metres of forest floor", "goal": 120, "on": "moved", "unit": "m"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"catfish": {
		"kind": "phractocephalus_hemioliopterus", "grow": 0.62, "rank": 3, "name": "Redtail catfish", "moves": "fish",
		"text": "Follow the riverbed. Your barbels locate small fish, prawns and crabs even in dark water.",
		"stalk": 0.46, "walk": 1.5, "run": 5.2, "swim": 1.5, "hit": [5.0, 0.26, 0.1, 0.0], "jump": [6.1, 0.4, 0.14, 0.0], "dash": [], "grip": 0.83,
		"night": 0.94, "colour": 0.88, "fov": 79.0, "search": 3.0, "near": 14.0, "far": 51.0, "click": "bite", "special": "whiskers", "cost": 0.08,
		"strike": ["Snap", "Snap up small fish or bite larger prey."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Feel with barbels", "Locate nearby small prey for six seconds. Bite or press E near it."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "felt", "text": "Find and eat 3 meals with your barbels", "goal": 3, "on": "ate", "need": {"scan": "whiskers"}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"ocelot": {
		"kind": "leopardus_pardalis", "grow": 0.75, "rank": 4, "name": "Ocelot", "moves": "walk",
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
		"kind": "caiman_crocodilus", "grow": 0.3, "rank": 4, "name": "Spectacled caiman", "moves": "both",
		"text": "Patience with teeth. Wait in the water until something comes to drink.",
		"stalk": 0.25, "walk": 0.6, "run": 3.0, "swim": 2.4, "hit": [7.5, 0.42, 0.2, 0.12], "jump": [4.2, 0.4, 0.18, 0.4], "dash": [], "grip": 0.9,
		"night": 0.9, "colour": 0.9, "fov": 68.0, "search": 18.0, "near": 14.0, "far": 50.0, "click": "bite", "special": "roll",
		"strike": ["Lunge", "Jaws first, over a short way. Strongest from the water."], "leap": ["Push off", "A strike of the tail that lifts you up a bank."], "skill": ["Death roll", "Beside prey. Holds it and tears it down."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "shore", "text": "Catch a land animal at the water", "goal": 1, "on": "kill", "need": {"shore": true}},
			{"id": "territory", "text": "Hold one stretch of water for 8 hours", "goal": 8, "on": "held", "unit": "h", "breaks": "left"},
			{"id": "hunters", "text": "Survive an attack or chase by a great hunter", "goal": 1, "on": "escaped"},
			{"id": "foods", "text": "Eat 5 different species", "goal": 5, "on": "ate", "distinct": "kind"}]},
	"otter": {
		"kind": "pteronura_brasiliensis", "grow": 0.65, "rank": 4, "name": "Giant otter", "moves": "both",
		"text": "Follow ripples along the bank. In the river a stroke of your tail sends you racing after fish.",
		"stalk": 0.45, "walk": 1.4, "run": 5.6, "swim": 3.5, "hit": [5.3, 0.26, 0.11, 0.06], "jump": [4.9, 0.45, 0.13, 0.48], "dash": [7.6, 0.5, 0.2, 0.0], "grip": 0.78,
		"night": 0.65, "colour": 0.95, "fov": 74.0, "search": 3.0, "near": 16.0, "far": 52.0, "click": "bite", "special": "rush",
		"strike": ["Snap", "Catch a fish or grab prey between your teeth."], "leap": ["Push off", "Leap out of the water onto the bank."], "skill": ["River rush", "While swimming, aim at a school of fish and dash through it to catch one."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "rushfish", "text": "Catch 3 small fish with River rush", "goal": 3, "on": "ate", "need": {"rush": true}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "foods", "text": "Eat 5 different species", "goal": 5, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"eel": {
		"kind": "electrophorus_voltai", "grow": 0.59, "rank": 4, "name": "Southern electric eel", "moves": "fish",
		"text": "Approach a shoal and discharge at close range. Eat the stunned fish before they recover.",
		"stalk": 0.38, "walk": 1.18, "run": 4.4, "swim": 1.18, "hit": [4.5, 0.26, 0.1, 0.0], "jump": [5.5, 0.34, 0.13, 0.0], "dash": [], "grip": 0.8,
		"night": 0.97, "colour": 0.75, "fov": 75.0, "search": 3.0, "near": 14.0, "far": 51.0, "click": "bite", "special": "shock", "cost": 0.24,
		"strike": ["Snap", "Snap up small fish or bite larger prey."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Discharge", "Stun small fish within three metres and repel nearby attackers."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "shocked", "text": "Stun and eat 2 small fish", "goal": 2, "on": "ate", "need": {"shocked": true}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"boa": {
		"kind": "boa_constrictor", "grow": 0.69, "rank": 5, "name": "Boa constrictor", "moves": "walk",
		"text": "Lie still by a trail. Wait for a mammal to come within reach of your coils.",
		"stalk": 0.25, "walk": 0.98, "run": 3.9, "swim": 0.94, "hit": [4.5, 0.3, 0.11, 0.08], "jump": [3.4, 0.52, 0.12, 0.025], "dash": [], "grip": 0.8,
		"night": 0.93, "colour": 0.79, "fov": 74.0, "search": 6.0, "near": 15.0, "far": 54.0, "click": "bite", "special": "coil", "cost": 0.23,
		"strike": ["Fang strike", "Strike forward and seize prey with your teeth."], "leap": ["Glide", "Slide forward along the ground."], "skill": ["Constrict", "Face nearby prey and squeeze it in your coils."], "sense": ["Ground vibrations", "Feel the steps of animals on the ground."],
		"quests": [
			{"id": "coiled", "text": "Hunt 3 animals by constriction", "goal": 3, "on": "kill", "need": {"move": "coil"}},
			{"id": "prey", "text": "Hunt 4 different species", "goal": 4, "on": "kill", "distinct": "kind"},
			{"id": "unseen", "text": "Make 3 kills without being noticed", "goal": 3, "on": "kill", "need": {"unseen": true}},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"arapaima": {
		"kind": "arapaima_gigas", "grow": 0.54, "rank": 5, "name": "Arapaima", "moves": "fish",
		"text": "Patrol deep channels and draw small fish into your mouth with a sudden rush.",
		"stalk": 0.52, "walk": 1.8, "run": 6.4, "swim": 1.8, "hit": [6.0, 0.3, 0.14, 0.0], "jump": [7.0, 0.43, 0.16, 0.0], "dash": [8.4, 0.45, 0.21, 0.0], "grip": 0.9,
		"night": 0.8, "colour": 0.9, "fov": 71.0, "search": 4.0, "near": 16.0, "far": 54.0, "click": "bite", "special": "gulp",
		"strike": ["Snap", "Snap up small fish or bite larger prey."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Suction strike", "Rush at a shoal and draw a small fish into your mouth."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "gulped", "text": "Catch 3 small fish with a suction strike", "goal": 3, "on": "ate", "need": {"gulped": true}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"dolphin": {
		"kind": "inia_geoffrensis", "grow": 0.56, "rank": 5, "name": "Amazon river dolphin", "moves": "fish",
		"text": "Use echoes in murky channels. Watch for brighter outlines around prey.",
		"stalk": 0.65, "walk": 2.15, "run": 7.2, "swim": 2.15, "hit": [6.6, 0.26, 0.12, 0.0], "jump": [8.0, 0.45, 0.15, 0.0], "dash": [], "grip": 0.88,
		"night": 0.91, "colour": 0.82, "fov": 81.0, "search": 4.0, "near": 16.0, "far": 56.0, "click": "bite", "special": "echo", "cost": 0.09,
		"strike": ["Snap", "Snap up small fish or bite larger prey."], "leap": ["Dart", "A burst through the water, too short to follow."], "skill": ["Echolocation", "Send out clicks to locate prey in the river for five seconds."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "echoed", "text": "Find and eat 3 meals using echoes", "goal": 3, "on": "ate", "need": {"scan": "echo"}},
			{"id": "swim", "text": "Swim 120 metres", "goal": 120, "on": "swam", "unit": "m"},
			{"id": "kinds", "text": "Eat 4 different species", "goal": 4, "on": "ate", "distinct": "kind"},
			{"id": "night", "text": "Survive a whole night", "goal": 1, "on": "night"}]},
	"jaguar": {
		"kind": "panthera_onca", "grow": 0.75, "rank": 6, "name": "Jaguar", "moves": "walk",
		"text": "Nothing hunts you now. Hunger, wounds and peccary herds are what kill a jaguar.",
		"stalk": 0.9, "walk": 2.0, "run": 11.0, "swim": 1.8, "hit": [6.4, 0.32, 0.14, 0.1], "jump": [6.6, 0.62, 0.18, 1.05], "dash": [], "grip": 0.95,
		"night": 1.0, "colour": 0.88, "fov": 62.0, "search": 12.0, "near": 22.0, "far": 62.0, "click": "bite", "special": "roar",
		"strike": ["Skull bite", "The strongest bite of any cat."], "leap": ["Jump", "Far and high. Click in the air to strike."], "skill": ["Roar", "Everything near you panics and shows itself."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "species", "text": "Hunt 5 different species", "goal": 5, "on": "kill", "distinct": "kind"},
			{"id": "days", "text": "Live 7 days as a jaguar", "goal": 7, "on": "day", "unit": "days"}]},
	"puma": {
		"kind": "puma_concolor", "grow": 0.72, "rank": 6, "name": "Puma", "moves": "walk",
		"text": "Creep downwind of prey and close the last few metres in one long leap.",
		"stalk": 0.8, "walk": 2.3, "run": 11.8, "swim": 1.3, "hit": [6.1, 0.29, 0.12, 0.09], "jump": [6.8, 0.65, 0.16, 1.15], "dash": [9.0, 0.74, 0.26, 1.4], "grip": 0.86,
		"night": 1.0, "colour": 0.88, "fov": 65.0, "search": 10.0, "near": 22.0, "far": 62.0, "click": "bite", "special": "bound",
		"strike": ["Claw and bite", "A quick grab at something close."], "leap": ["Jump", "Far and high. Click in the air to strike."], "skill": ["Ambush leap", "Spring forward from land and seize prey as you land. C muffles your approach."], "sense": ["Scent trails", "You smell animals that the wind passes on its way to you."],
		"quests": [
			{"id": "bound", "text": "Hunt 3 animals with Ambush leap", "goal": 3, "on": "kill", "need": {"move": "bound"}},
			{"id": "days", "text": "Live 7 days as a puma", "goal": 7, "on": "day", "unit": "days"}]},
	"blackcaiman": {
		"kind": "melanosuchus_niger", "grow": 0.45, "rank": 6, "name": "Black caiman", "moves": "both",
		"text": "Float still with just your eyes above the water. Drive up the bank when prey comes to drink.",
		"stalk": 0.2, "walk": 0.55, "run": 2.7, "swim": 2.7, "hit": [7.1, 0.4, 0.22, 0.12], "jump": [3.9, 0.42, 0.19, 0.35], "dash": [8.8, 0.48, 0.3, 0.25], "grip": 0.96,
		"night": 0.95, "colour": 0.9, "fov": 69.0, "search": 16.0, "near": 18.0, "far": 58.0, "click": "bite", "special": "surge",
		"strike": ["Lunge", "Jaws first, over a short way. Strongest from the water."], "leap": ["Push off", "A strike of the tail that lifts you up a bank."], "skill": ["Shore ambush", "While swimming, surge forward with open jaws to grab prey at the bank."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "surge", "text": "Hunt 3 animals with Shore ambush", "goal": 3, "on": "kill", "need": {"move": "surge"}},
			{"id": "days", "text": "Live 7 days as a black caiman", "goal": 7, "on": "day", "unit": "days"}]},
	"anaconda": {
		"kind": "eunectes_murinus", "grow": 0.57, "rank": 6, "name": "Green anaconda", "moves": "both",
		"text": "Hide in shallow water and close your coils around prey at the bank.",
		"stalk": 0.28, "walk": 0.85, "run": 3.5, "swim": 2.45, "hit": [5.7, 0.38, 0.17, 0.11], "jump": [4.1, 0.47, 0.15, 0.06], "dash": [], "grip": 0.92,
		"night": 0.94, "colour": 0.81, "fov": 71.0, "search": 9.0, "near": 18.0, "far": 57.0, "click": "bite", "special": "coil", "cost": 0.23,
		"strike": ["Fang strike", "Strike forward and seize prey with your teeth."], "leap": ["Glide", "Slide forward along the ground."], "skill": ["Constrict", "Face nearby prey and squeeze it in your coils."], "sense": ["Feeling ripples", "You feel everything that moves in or beside the water."],
		"quests": [
			{"id": "coiled", "text": "Hunt 3 animals by constriction", "goal": 3, "on": "kill", "need": {"move": "coil"}},
			{"id": "days", "text": "Live 7 days as a green anaconda", "goal": 7, "on": "day", "unit": "days"}]},
}

static func of_rank(rank: int) -> Array:
	return ALL.keys().filter(func(r: String) -> bool: return ALL[r].rank == rank)
