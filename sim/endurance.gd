extends RefCounted
## Balance around 1.5 full bars. Sustained travel earns more than short bursts, and size has a small, bounded effect.

const BASE := 1.5
const PACE := {
	"rivermicrobes": -9, "plankton": -5, "worms": -4, "snails": -12, "mites": -6,
	"ants": 6, "armyants": 15, "termites": 2, "beetles": -2, "crickets": -6,
	"butterflies": 2, "bees": 10, "flies": 1, "spiders": -7, "aquatic": 1, "prawns": 2, "crabs": -2,
	"smallfish": 3, "piranha": 5, "tambaqui": 8, "catfish": 2, "arapaima": 2, "eel": -12, "stingray": -4,
	"frog": -6, "treefrog": -2, "toad": -5, "lizard": -5, "tegu": -9, "tortoise": -6, "turtle": 1,
	"groundsnake": -4, "viper": -7, "boa": -6, "anaconda": -8, "caiman": -9, "blackcaiman": -4,
	"hummingbird": -4, "macaw": 7, "hoatzin": -12, "curassow": 2, "kingfisher": -3, "owl": -4,
	"vulture": 14, "harpy": 5, "bat": 8, "vampire": 6,
	"rat": -4, "tapeti": 0, "agouti": 1, "paca": -5, "armadillo": -2, "anteater": 4,
	"squirrelmonkey": 10, "capuchin": 7, "howler": -6, "coati": 7, "deer": 11, "peccary": 7,
	"tayra": 8, "margay": 8, "ocelot": 3, "jaguar": 0, "puma": 6, "otter": 8, "dolphin": 10,
}
const TRAITS := {"slow": -17, "ambush": -9, "armored": -5, "swims": 3, "flies": 4}
const SPECIALISTS := {
	"triscelophorus_monosporus": 2, "saprolegnia": -4, "chromobacterium_violaceum": 4, "polynucleobacter": 1,
	"moina_reticulata": 2, "notodiaptomus_amazonicus": 6, "bosmina_hagmanni": -2, "brachionus_zahniseri": -4,
	"atta_cephalotes": 6, "atta_sexdens": 5, "allomerus_decemarticulatus": -8, "eciton_hamatum": 3,
	"nasutitermes_corniger": 2, "labiotermes_labralis": 1, "neocapritermes_taracua": -3,
	"galumna": -3, "sminthuridae": 2, "panacanthus_cuspidatus": -2, "pterochroza_ocellata": -1,
	"eumastacidae": 3, "tropidacris_cristata": 6, "luzara": 1, "urania_leilus": 12,
	"heliconius_sara": 1, "phoebis_sennae": 4, "hamadryas_feronia": 2,
	"euglossa_imperialis": 4, "xylocopa_frontalis": 2, "tetragonisca_angustula": -4, "trigona_hypogea": 1, "eulaema_meriana": 9,
	"haemagogus_janthinomys": 2, "tabanus": 4, "ornidia_obesa": 6, "lutzomyia": -4,
	"phoneutria_reidyi": 9, "scolopendra_gigantea": 7, "tityus_obscurus": -3,
	"campsurus": -8, "rheumatobates": 5, "pomacea_maculata": 4, "biomphalaria": -2, "fredius_denticulatus": 4,
	"macrobrachium_brasiliense": -1, "macrobrachium_surinamicum": 9, "euryrhynchus_amazoniensis": -4, "palaemon_carteri": 2,
	"monocirrhus_polyacanthus": -14, "prochilodus_nigricans": 7, "brachyhypopomus": -3,
	"dendrobates_tinctorius": 3, "ameerega_trivittata": 1, "ranitomeya_imitator": 2, "allobates_femoralis": -2,
	"boana_punctata": 1, "pipa_pipa": 5, "ceratophrys_cornuta": -9, "uranoscodon_superciliosus": 2,
	"helicops_angulatus": 3, "anthracothorax_nigricollis": 3, "glaucis_hirsutus": 2,
}

static func capacity(web: FoodWeb, id: String) -> float:
	var k: Dictionary = web.kinds[id]
	var score: float = PACE.get(k.group, 0) + SPECIALISTS.get(id, 0)
	for trait_name: String in web.species[k.group].get("traits", []):
		score += TRAITS.get(trait_name, 0)
	if k.has("kg"):
		var reference := 0.01 if k.group == "smallfish" else 1.0
		score += 8.0 * tanh(log(k.kg / reference) / 5.0)
	elif k.has("size"):
		score += 6.0 * tanh(log(k.size))
	return BASE * clampf(1.0 + score / 100.0, 0.80, 1.23)
