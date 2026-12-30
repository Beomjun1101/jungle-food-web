extends RefCounted
## Carrying capacity in a 500 m habitat. The habitat-free Ecosystem is the
## reference community (one of every habitat), used for food-web experiments.
## These are encounter/gameplay factors, separate from birth lottery weights.
const RANGE := {"jaguar": 0.26, "puma": 0.23, "blackcaiman": 0.34, "anaconda": 0.32, "harpy": 0.40}
const SCALE := {
	"rat": 1.72, "tapeti": 1.68, "agouti": 1.61, "paca": 1.55, "iguana": 1.5,
	"capybara": 1.42, "deer": 1.45, "peccary": 1.34, "tapir": 1.32, "manatee": 1.30,
	"tortoise": 1.28, "turtle": 1.27, "howler": 1.28, "sloth": 1.25, "hoatzin": 1.32,
	"hummingbird": 1.23, "macaw": 1.22, "tambaqui": 1.26, "curassow": 1.27,
	"frog": 1.19, "treefrog": 1.12, "lizard": 1.10, "armadillo": 1.18,
	"tegu": 0.86, "tayra": 0.83, "owl": 0.86, "viper": 0.82, "boa": 0.76, "groundsnake": 0.87,
	"piranha": 0.88, "arapaima": 0.72, "eel": 0.83, "catfish": 0.86, "caiman": 0.75,
	"ocelot": 0.72, "margay": 0.79, "dolphin": 0.80, "otter": 0.80, "kingfisher": 0.9,
	"smallfish": 1.72, "grass": 1.4, "leaves": 1.32, "canopy": 1.3, "treefruit": 1.35,
	"waterplants": 1.42, "flowers": 1.6, "algae": 1.65, "fruit": 1.44, "litter": 1.51, "riverbed": 1.45,
	"ants": 2.65, "termites": 2.5, "mites": 2.4, "armyants": 1.65, "spiders": 1.45,
}

static func factor(s: Dictionary) -> float:
	if RANGE.has(s.id): return RANGE[s.id]
	return SCALE.get(s.id, 2.1 if s.kind == "invertebrate" else 1.0)

## A fraction of a large hunter means some regions lack a resident. The same
## draw in reverse gives the cats different core areas, with some overlap.
static func limits(s: Dictionary, fit: float, seed_id: int, regional: bool) -> Dictionary:
	if regional and RANGE.has(s.id):
		var family: String = "cats" if s.id in ["puma", "jaguar"] else s.id
		var roll := float(hash([seed_id, "territory", family]) % 1000000) * 0.000001
		if s.id == "puma": roll = 1.0 - roll
		var residents := mini(1, floori(s.start * fit + roll))
		if fit == 0.0: residents = 0
		return {"start": residents, "min": residents, "max": 1 if fit > 0.0 else 0}
	return {"start": roundi(s.start * fit), "min": roundi(s.min * fit), "max": ceili(s.max * fit)}
