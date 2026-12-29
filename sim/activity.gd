class_name Activity
extends RefCounted
## How busy each kind of animal is at every hour, 0 (fast asleep) to 1 (its best hour).
## Curves follow what is known of the real animals; between the points they run smoothly.

const CURVES := {
	# parrots, toucans and small birds: a loud dawn, a quiet noon, a second round before dark
	"bird": [[0, 0.02], [4.7, 0.05], [5.8, 0.9], [7.0, 1.0], [9.5, 0.8], [12.0, 0.45], [13.5, 0.4], [16.0, 0.75], [17.4, 0.85], [18.6, 0.2], [19.4, 0.03], [24, 0.02]],
	# monkeys, coatis, and the harpy that hunts them
	"day": [[0, 0.03], [5.2, 0.08], [6.5, 0.8], [8.5, 1.0], [11.5, 0.65], [13.0, 0.45], [15.0, 0.8], [17.0, 0.85], [18.6, 0.2], [19.6, 0.03], [24, 0.03]],
	# big soaring birds wait for warm rising air
	"soar": [[0, 0.02], [6.0, 0.06], [8.0, 0.4], [10.0, 0.95], [14.5, 1.0], [16.5, 0.6], [18.2, 0.1], [24, 0.02]],
	# lizards, tortoises and river turtles warm up in the sun first
	"sun": [[0, 0.03], [6.0, 0.06], [8.0, 0.35], [10.0, 0.9], [12.5, 1.0], [15.0, 0.9], [17.0, 0.4], [18.8, 0.05], [24, 0.03]],
	# deer, agoutis, capybaras, tapirs: the hours of half light
	"dusk": [[0, 0.45], [3.0, 0.4], [5.0, 0.8], [6.3, 1.0], [8.5, 0.6], [11.0, 0.25], [14.0, 0.22], [16.5, 0.7], [18.2, 1.0], [20.0, 0.75], [22.0, 0.5], [24, 0.45]],
	# jaguar and puma: any hour, but best in half light and at night
	"cat": [[0, 0.75], [3.0, 0.7], [5.2, 1.0], [7.0, 0.8], [10.0, 0.4], [13.5, 0.3], [16.5, 0.6], [18.5, 1.0], [21.0, 0.9], [24, 0.75]],
	# ocelot, margay, owls, tree frogs, toads, pit vipers, rats, opossums, caimans
	"night": [[0, 0.85], [2.0, 0.75], [4.0, 0.9], [5.3, 0.6], [6.5, 0.12], [8.0, 0.04], [16.0, 0.04], [17.8, 0.3], [19.0, 0.9], [20.5, 1.0], [24, 0.85]],
	"bat": [[0, 0.8], [2.0, 0.7], [4.2, 0.85], [5.3, 0.4], [6.0, 0.03], [17.8, 0.03], [18.7, 0.8], [20.0, 1.0], [22.0, 0.95], [24, 0.8]],
	# poison frogs: the damp first hours of the day
	"damp": [[0, 0.04], [5.3, 0.1], [6.6, 0.9], [8.5, 1.0], [11.5, 0.6], [13.5, 0.4], [16.0, 0.8], [17.5, 0.7], [18.7, 0.1], [24, 0.04]],
	"any": [[0, 0.55], [6.0, 0.8], [12.0, 0.6], [18.0, 0.85], [24, 0.55]],
}
const OF := {"macaw": "bird", "toucan": "bird", "hoatzin": "bird", "antbird": "bird", "hummingbird": "bird", "kingfisher": "bird", "curassow": "bird",
	"vulture": "soar", "harpy": "day", "iguana": "sun", "lizard": "sun", "tegu": "sun", "tortoise": "sun", "turtle": "sun", "groundsnake": "sun",
	"deer": "dusk", "agouti": "dusk", "capybara": "dusk", "tapir": "dusk", "tapeti": "dusk", "paca": "night", "puma": "cat", "jaguar": "cat",
	"bat": "bat", "vampire": "bat", "frog": "damp", "sloth": "any", "anteater": "any", "anaconda": "any", "dolphin": "any", "manatee": "any",
	"ocelot": "night", "margay": "night", "owl": "night", "treefrog": "night", "toad": "night", "viper": "night", "boa": "night", "rat": "night", "opossum": "night",
	"armadillo": "night", "caiman": "night", "blackcaiman": "night", "catfish": "night", "eel": "night", "stingray": "night",
	"squirrelmonkey": "day", "capuchin": "day", "howler": "day", "coati": "day", "peccary": "day", "tayra": "day", "otter": "day",
	"piranha": "dusk", "tambaqui": "day", "arapaima": "day", "smallfish": "day"}
## What rain does: birds, bats and monkeys sit it out; frogs and toads come out for it.
const RAIN := {"bird": -0.65, "bat": -0.7, "soar": -0.95, "sun": -0.7, "day": -0.45, "cat": -0.25, "dusk": -0.25}
const WET_JOY := ["frog", "treefrog", "toad"]

## active: what the single species is known for ("day", "night", "any" or ""), if it differs from its group.
static func level(group: String, active: String, hour: float, rain: float) -> float:
	var c: String = OF.get(group, active if CURVES.has(active) else "any")
	# a night monkey is a monkey, but it keeps its own hours
	if active == "night" and c in ["bird", "day", "sun", "soar", "damp"]: c = "night"
	elif active == "day" and c in ["night", "bat"]: c = "day"
	var v := at(c, hour)
	if group in WET_JOY: return clampf(v + 0.35 * rain * (1.0 - v) + (0.25 * rain if c == "damp" else 0.0), 0.0, 1.0)
	return v * (1.0 + RAIN.get(c, 0.0) * rain)

static func at(curve: String, hour: float) -> float:
	var p: Array = CURVES[curve]
	var h := fposmod(hour, 24.0)
	for i in range(1, p.size()):
		if h <= p[i][0]:
			var x := (h - float(p[i - 1][0])) / (float(p[i][0]) - float(p[i - 1][0]))
			return lerpf(p[i - 1][1], p[i][1], x * x * (3.0 - 2.0 * x))
	return p[0][1]
