class_name TinyShapes
extends RefCounted
## A body for every species too small to have a skeleton: insects, spiders, worms, snails, crabs, prawns, and what
## lives in a drop of water. Each is built once, one metre long, standing on y = 0 with its head towards -z.

## id: [shape, real length in metres, where it lives, [body, second colour, legs or marks], more]
## where: soil, trunk, air, bed (of the water), top (of the water), drift (in the water), lens (only seen through a microscope)
const KINDS := {
	"atta_cephalotes": ["ant", 0.009, "soil", ["7a3614", "8a3f17", "6a2e12"], {"head": 1.3, "spines": 3, "lobes": 1.0, "gaster": 0.72, "nodes": 2, "legs": 1.15, "leaf": true}],
	"atta_sexdens": ["ant", 0.009, "soil", ["4a1f12", "58260f", "40190b"], {"head": 1.35, "spines": 3, "hair": true, "lobes": 1.0, "gaster": 0.72, "nodes": 2, "legs": 1.15}],
	"paraponera_clavata": ["ant", 0.024, "trunk", ["26120d", "2e150f", "1e0e0a"], {"hair": true, "sting": true, "stout": true, "legs": 1.1}],
	"odontomachus_bauri": ["ant", 0.010, "soil", ["35180f", "4a2212", "7a4a24"], {"trap": 0.20, "thin": true, "legs": 1.2}],
	"azteca_alfari": ["ant", 0.004, "trunk", ["7a4a1c", "54300f", "8a5a26"], {"head": 1.12, "lobes": 0.7}],
	"myrmelachista_schumanni": ["ant", 0.003, "trunk", ["b98a35", "8a5c20", "c79c4a"], {"head": 1.1, "legs": 0.8}],
	"cephalotes_atratus": ["ant", 0.012, "trunk", ["17161b", "181821", "17151a"], {"head": 1.52, "flat": 0.63, "spines": 3, "nodes": 2, "gaster": 0.89, "legs": 0.89}],
	"dinoponera_gigantea": ["ant", 0.030, "soil", ["1a191d", "211c20", "171518"], {"stout": true, "sting": true, "head": 1.17, "jaws": 0.14, "legs": 1.28}],
	"camponotus_femoratus": ["ant", 0.007, "trunk", ["221914", "151317", "92623b"], {"head": 1.15, "lobes": 0.5, "legs": 1.18}],
	"pheidole_biconstricta": ["ant", 0.005, "soil", ["693019", "79381e", "95542a"], {"head": 1.83, "lobes": 1.0, "nodes": 2, "gaster": 0.74, "jaws": 0.13, "legs": 0.84}],
	"solenopsis_saevissima": ["ant", 0.005, "soil", ["9d391a", "51210e", "a44720"], {"nodes": 2, "gaster": 0.92, "legs": 0.82}],
	"allomerus_decemarticulatus": ["ant", 0.003, "trunk", ["945224", "794221", "b87b45"], {"head": 1.15, "flat": 0.83, "nodes": 2, "gaster": 0.84, "legs": 0.72}],
	"eciton_burchellii": ["ant", 0.010, "soil", ["462016", "b97d46", "572b19"], {"head": 1.44, "jaws": 0.29, "hook": true, "nodes": 2, "gaster": 0.8, "legs": 1.29}],
	"eciton_hamatum": ["ant", 0.011, "soil", ["98501e", "dc9644", "9d521e"], {"head": 1.56, "jaws": 0.34, "hook": true, "nodes": 2, "gaster": 0.77, "legs": 1.23}],
	"labidus_praedator": ["ant", 0.008, "soil", ["321918", "201318", "542318"], {"blind": true, "head": 1.22, "nodes": 2, "jaws": 0.14, "gaster": 0.86}],
	"nasutitermes_corniger": ["termite", 0.005, "trunk", ["5b2c10", "d8c49a", "c9ae7c"], {"nose": true}],
	"cornitermes_cumulans": ["termite", 0.007, "soil", ["b0661f", "e0cfa6", "cfb682"], {"jaws": 0.205}],
	"neocapritermes_taracua": ["termite", 0.006, "soil", ["bc844c", "e5d9c0", "b49668"], {"jaws": 0.054, "blue": true}],
	"labiotermes_labralis": ["termite", 0.007, "soil", ["95451b", "a78a61", "85613d"], {"jaws": 0.148}],
	"scheloribates": ["mite", 0.0010, "soil", ["6e2f10", "8a4318", "8a4a20"], {}],
	"galumna": ["mite", 0.0012, "soil", ["2a1108", "431b0b", "5c2c12"], {"shield": true}],
	"sminthuridae": ["springtail", 0.0018, "soil", ["d79f34", "512c41", "98602b"], {}],
	"titanus_giganteus": ["beetle", 0.150, "trunk", ["4b2113", "24140e", "211711"], {"feelers": 0.82, "jaws": 0.13, "wide": 0.81, "ribs": true}],
	"dynastes_hercules": ["beetle", 0.110, "trunk", ["99904f", "141312", "161211"], {"hercules": true, "wide": 1.09, "flat": 1.22}],
	"acrocinus_longimanus": ["beetle", 0.070, "trunk", ["221b1c", "be4023", "2b1a12"], {"feelers": 1.32, "harlequin": true, "flat": 0.86}],
	"oxysternon_conspicillatum": ["beetle", 0.025, "soil", ["0e7663", "108f60", "13222b"], {"dung": true, "shine": true, "wide": 1.35, "flat": 1.28}],
	"oxelytrum_discicolle": ["beetle", 0.018, "soil", ["211d1c", "c76a25", "1f1b1b"], {"wide": 1.23, "flat": 0.63, "collar": true, "ribs": true}],
	"pyrophorus_noctilucus": ["beetle", 0.035, "trunk", ["38251a", "392519", "2b1d14"], {"wide": 0.74, "flat": 0.81, "lamps": true, "ribs": true}],
	"rhynchophorus_palmarum": ["beetle", 0.040, "trunk", ["211d1c", "191617", "151416"], {"snout": true, "ribs": true}],
	"stolas": ["beetle", 0.012, "trunk", ["285d35", "948146", "3c2716"], {"skirt": true, "wide": 1.45, "flat": 1.02}],
	"euchroma_giganteum": ["beetle", 0.065, "trunk", ["29715e", "357869", "172c2d"], {"wide": 0.88, "shine": true, "eyespots": true, "ribs": true}],
	"coelosis_biloba": ["beetle", 0.040, "soil", ["562418", "351710", "30140d"], {"rhino": true, "wide": 1.11, "flat": 1.14, "ribs": true}],
	"typophyllum": ["katydid", 0.045, "trunk", ["6a8a3a", "8a6a3a", "5c7a34"], {"leaf": true, "bites": true}],
	"panacanthus_cuspidatus": ["katydid", 0.060, "trunk", ["4a8a3a", "c9c26a", "4a8a3a"], {"thorns": true}],
	"pterochroza_ocellata": ["katydid", 0.055, "trunk", ["85512b", "b34428", "bc8640"], {"leaf": true, "eyes": true}],
	"eumastacidae": ["katydid", 0.025, "soil", ["447135", "fac54a", "298b82"], {"spread": true}],
	"tropidacris_cristata": ["katydid", 0.120, "trunk", ["767134", "bd5420", "a48537"], {"hopper": true}],
	"luzara": ["katydid", 0.018, "soil", ["4a3420", "6a4c2c", "5a4026"], {"feelers": 1.32, "wingless": true}],
	"morpho_menelaus": ["butterfly", 0.060, "air", ["1378dc", "101524", "5a4632"], {"pattern": 0, "round": true, "lift": 0.51}],
	"caligo_idomeneus": ["butterfly", 0.070, "air", ["594632", "405899", "3a2a1c"], {"pattern": 1, "round": true, "lift": 0.95}],
	"heliconius_melpomene": ["butterfly", 0.038, "air", ["120d0c", "d02a18", "120d0c"], {"pattern": 2, "long": true}],
	"heliconius_sara": ["butterfly", 0.034, "air", ["153f88", "ece19d", "0c0c18"], {"pattern": 3, "long": true}],
	"haetera_piera": ["butterfly", 0.036, "air", ["c9c2a8", "a07840", "4a3a2a"], {"pattern": 4, "round": true}],
	"diaethria_clymena": ["butterfly", 0.022, "air", ["ece6da", "c8201c", "101010"], {"pattern": 5, "lift": 1.03}],
	"phoebis_sennae": ["butterfly", 0.036, "air", ["f0d020", "d8b010", "b89a20"], {"pattern": 6, "point": true}],
	"urania_leilus": ["butterfly", 0.045, "air", ["0a0c0c", "38c07a", "101414"], {"pattern": 7, "point": true, "moth": true, "tails": true}],
	"thysania_agrippina": ["butterfly", 0.130, "trunk", ["d8d0be", "5a4c3e", "8a7a66"], {"pattern": 8, "moth": true, "wide": true, "scallops": true, "lift": 0.06}],
	"siproeta_stelenes": ["butterfly", 0.045, "air", ["2a1c10", "7ad84a", "2a1c10"], {"pattern": 9, "scallops": true, "point": true}],
	"hamadryas_feronia": ["butterfly", 0.038, "trunk", ["8a96a0", "dcdcd4", "4a525a"], {"pattern": 10, "scallops": true, "lift": 0.07}],
	"consul_fabius": ["butterfly", 0.040, "air", ["c8641a", "18100c", "2a1a10"], {"pattern": 11, "point": true, "leaf": true}],
	"euglossa_imperialis": ["bee", 0.014, "air", ["098550", "179d61", "056350"], {"wing": "96b6ab", "tongue": true}],
	"melipona_seminigra": ["bee", 0.010, "air", ["2b1b15", "98592b", "311c13"], {"wing": "a38357", "fat": 1.05, "stripes": true}],
	"xylocopa_frontalis": ["bee", 0.032, "air", ["151318", "1b1821", "16131c"], {"wing": "45345e", "fat": 1.18, "carpenter": true}],
	"tetragonisca_angustula": ["bee", 0.005, "air", ["2a1c12", "d8932a", "533016"], {"wing": "d2b986", "fat": 0.73, "gold": true}],
	"trigona_hypogea": ["bee", 0.006, "soil", ["1c1210", "362017", "291811"], {"wing": "775737", "fat": 0.87, "jaws": true}],
	"eulaema_meriana": ["bee", 0.028, "air", ["181416", "d2661a", "1c1615"], {"wing": "935e33", "fat": 1.15, "tail": true}],
	"haemagogus_janthinomys": ["mosquito", 0.005, "air", ["2a4aa0", "6a3a9a", "20202a"], {"shine": true}],
	"anopheles_darlingi": ["mosquito", 0.005, "air", ["4a3a2c", "6a5a46", "d8d0c0"], {"tilt": true}],
	"tabanus": ["fly", 0.018, "air", ["5a4a38", "8a7658", "2a2018"], {"eyes": "2a9a5a"}],
	"ornidia_obesa": ["fly", 0.011, "air", ["108a4a", "18a868", "14301f"], {"eyes": "6a2014", "shine": true}],
	"lutzomyia": ["mosquito", 0.0025, "soil", ["b09a6a", "c9b68a", "a08a5c"], {"wings_up": true}],
	"theraphosa_blondi": ["spider", 0.110, "soil", ["72442a", "583422", "67402d"], {"thick": 1.7, "hair": true, "legs": 1.0}],
	"avicularia_avicularia": ["spider", 0.055, "trunk", ["273d42", "402628", "243137"], {"thick": 1.7, "hair": true, "legs": 0.95, "toes": "e08a92"}],
	"trichonephila_clavipes": ["spider", 0.040, "trunk", ["b9b7a8", "c48526", "c0781c"], {"thick": 0.7, "legs": 1.4, "web": 9.0, "gold": true}],
	"phoneutria_reidyi": ["spider", 0.042, "soil", ["6a5238", "4c3a28", "7a6044"], {"thick": 1.1, "legs": 1.37, "hunt": true}],
	"anelosimus_eximius": ["spider", 0.005, "trunk", ["753b20", "be8d60", "975329"], {"legs": 1.0, "web": 70.0, "sheet": true}],
	"cyclosa": ["spider", 0.007, "trunk", ["423632", "a39682", "795f41"], {"legs": 0.7, "web": 14.0, "decoy": true}],
	"tityus_obscurus": ["scorpion", 0.090, "trunk", ["130f0e", "261f22", "261a17"], {}],
	"heterophrynus_longicornis": ["whip", 0.040, "trunk", ["73452c", "352520", "65422c"], {}],
	"scolopendra_gigantea": ["centipede", 0.240, "soil", ["6a2214", "8a3018", "d8a02a"], {}],
	"lethocerus_maximus": ["waterbug", 0.110, "bed", ["77522f", "3f2d20", "93693b"], {}],
	"mecistogaster_linearis": ["damselfly", 0.110, "air", ["1f2a3a", "e8d890", "161c26"], {}],
	"gyretes": ["whirligig", 0.006, "top", ["132231", "b78944", "674124"], {}],
	"rheumatobates": ["strider", 0.004, "top", ["2a2620", "d8c890", "2a2620"], {}],
	"campsurus": ["mayfly", 0.016, "air", ["d8c8a0", "e8e0cc", "c0ae84"], {}],
	"pomacea_maculata": ["snail", 0.090, "bed", ["90723f", "492820", "554832"], {"bands": true}],
	"biomphalaria": ["snail", 0.018, "bed", ["97653d", "4f2916", "534a44"], {"disc": true}],
	"megalobulimus": ["snail", 0.110, "soil", ["c19561", "6e351b", "705542"], {"lip": true}],
	"fredius_denticulatus": ["crab", 0.070, "soil", ["6a3420", "8a4a2c", "5a2c1c"], {}],
	"dilocarcinus_pagei": ["crab", 0.050, "bed", ["a83018", "c44a26", "8a2814"], {"teeth": true}],
	"macrobrachium_amazonicum": ["prawn", 0.080, "bed", ["b8b49a", "7a8a90", "a8a890"], {"claw": 0.5, "beak": 0.24}],
	"macrobrachium_brasiliense": ["prawn", 0.080, "bed", ["5a4630", "3a2c1e", "6a5238"], {"claw": 1.05, "one": true, "beak": 0.1}],
	"macrobrachium_surinamicum": ["prawn", 0.060, "bed", ["6a5a3c", "a89a70", "5a4a30"], {"claw": 0.7, "stripes": true, "beak": 0.13}],
	"euryrhynchus_amazoniensis": ["prawn", 0.018, "bed", ["7a4a2a", "9a6a40", "8a5a34"], {"claw": 0.5, "beak": 0.05, "fat": 1.3}],
	"palaemon_carteri": ["prawn", 0.028, "bed", ["c8d4cc", "4a7a3a", "c0ccc4"], {"claw": 0.3, "clear": true, "beak": 0.24}],
	"rhinodrilus_priollii": ["worm", 1.200, "soil", ["6a3a3a", "8a5550", "4a2a2c"], {"thin": 0.011, "rings": 144, "belt": 17, "span": 8, "wave": 9.8}],
	"pontoscolex_corethrurus": ["worm", 0.090, "soil", ["c19a8a", "c38746", "955c48"], {"thin": 0.023, "rings": 106, "belt": 14, "span": 8, "wave": 8.1}],
	"dichogaster_bolaui": ["worm", 0.035, "soil", ["a85a54", "c87a6a", "8a4642"], {"thin": 0.021, "rings": 88, "belt": 12, "span": 4, "wave": 10.7}],
	"daphnia_gessneri": ["waterflea", 0.0020, "drift", ["b7cebc", "ba5a36", "64883f"], {}],
	"moina_reticulata": ["waterflea", 0.0012, "drift", ["c1a988", "97472f", "8a6835"], {"net": true}],
	"notodiaptomus_amazonicus": ["copepod", 0.0014, "drift", ["c8d4d8", "d06a2a", "9ab0c0"], {}],
	"bosmina_hagmanni": ["waterflea", 0.0006, "drift", ["a8c6cd", "775343", "7c9348"], {"trunk": true}],
	"brachionus_zahniseri": ["rotifer", 0.0004, "drift", ["c8d4c0", "8a3a2a", "a8c090"], {}],
	"spirogyra": ["threads", 0.140, "bed", ["52952c", "a6cb4e", "2d6b1c"], {}],
	"dolichospermum": ["scum", 0.400, "top", ["4a8a6a", "6aa87a", "2f6a5a"], {}],
	"aulacoseira_granulata": ["chain", 0.00015, "lens", ["b8953a", "d8c480", "8a6a20"], {}],
	"staurastrum": ["star", 0.00005, "lens", ["48872e", "7db446", "326526"], {}],
	"eunotia": ["bow", 0.00008, "lens", ["b08a30", "d8c078", "7a5a1c"], {}],
	"botryococcus_braunii": ["colony", 0.00010, "lens", ["5a9a2a", "c8862a", "3a7a1c"], {}],
	"triscelophorus_monosporus": ["spore", 0.00006, "lens", ["a7aebd", "757996", "646882"], {}],
	"campylospora_chaetocladia": ["spore", 0.00005, "lens", ["c1b392", "9e906f", "766f53"], {"bent": true}],
	"saprolegnia": ["mould", 0.00040, "lens", ["dcdcd4", "b8b8a8", "a8a898"], {}],
	"chromobacterium_violaceum": ["rods", 0.000002, "lens", ["6a2a9a", "8a4ac0", "4a1a7a"], {}],
	"polynucleobacter": ["rods", 0.0000006, "lens", ["9ab8a8", "b8d0c4", "7a9a8a"], {"curved": true}]}

static var _made: Dictionary = {}
static var _mats: Dictionary = {}
var st := SurfaceTool.new()
var fine := 1.0
const ExpeditionRules := preload("res://sim/expedition.gd")
const WALKERS := ["ant", "beetle", "termite", "springtail", "spider", "scorpion", "katydid", "waterbug"]
const FLIERS := ["bee", "fly", "mosquito", "damselfly", "mayfly"]
var _hinged := false
var _flier := false

# Encoded per part, so mandibles, spines and leaf cuttings never flex with a leg.
func _hinge(p := Vector3.ZERO, code := 0.0) -> void:
	if not _hinged: return
	st.set_uv(Vector2(p.x,p.y))
	st.set_uv2(Vector2(p.z,code))

static func articulated(id: String, controlled := false) -> ShaderMaterial:
	var body: Array = KINDS[id]
	if body[0] not in WALKERS and body[0] not in FLIERS: return null
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://actors/insect_motion.gdshader")
	mat.set_shader_parameter("controlled",controlled)
	mat.set_shader_parameter("flying_species",body[0] in FLIERS)
	mat.set_shader_parameter("stroke", 0.35 if body[0] in ["mayfly","damselfly"] else 0.64)
	if body[4].has("shine"):
		mat.set_shader_parameter("gloss",0.29)
		mat.set_shader_parameter("metal",0.21)
	elif body[4].has("hair"): mat.set_shader_parameter("gloss",0.78)
	elif body[0] in ["ant","termite"]: mat.set_shader_parameter("gloss",0.62)
	return mat

static func has(id: String) -> bool: return KINDS.has(id)
static func size_of(id: String) -> float: return KINDS[id][1]
static func place_of(id: String) -> String: return KINDS[id][2]

## World metres per model unit. Never fit an animal to its bounding box:
## feelers, wings, jaws and carried objects extend beyond the body itself.
const CASTE_SIZE := {"guard": 1.09, "soldier": 1.26, "queen": 1.55, "reproductive": 1.15}
static func caste_scale(id: String, role := "") -> float:
	return size_of(id) * CASTE_SIZE.get(role, 1.0)

## Eye pair midpoints in model units (height, distance forward). Use the
## head or leading end for creatures with no visible eyes.
const EYES := {
	"ant": Vector2(0.27,0.37), "termite": Vector2(0.162,0.32), "mite": Vector2(0.224,0.271),
	"springtail": Vector2(0.433,0.393), "beetle": Vector2(0.157,0.414), "katydid": Vector2(0.348,0.438),
	"butterfly": Vector2(0.13,0.30), "bee": Vector2(0.273,0.396), "fly": Vector2(0.326,0.374),
	"mosquito": Vector2(0.321,0.326), "spider": Vector2(0.276,0.313), "scorpion": Vector2(0.158,0.26),
	"whip": Vector2(0.176,0.322), "centipede": Vector2(0.041,0.418), "snail": Vector2(0.191,0.475),
	"crab": Vector2(0.344,0.366), "prawn": Vector2(0.214,0.415), "waterbug": Vector2(0.135,0.387),
	"damselfly": Vector2(0.14,0.468), "whirligig": Vector2(0.171,0.387), "strider": Vector2(0.193,0.388),
	"mayfly": Vector2(0.246,0.421), "waterflea": Vector2(0.613,0.341), "copepod": Vector2(0.292,0.426),
	"rotifer": Vector2(0.545,0.222)}
static func eye_of(id: String, role := "") -> Vector3:
	var shape: String = KINDS[id][0]
	var options: Dictionary = KINDS[id][4]
	var at: Vector2 = EYES.get(shape, Vector2.ZERO)
	if shape == "snail" and options.has("lip"): at = Vector2(0.365,0.598)
	if shape == "worm": at = Vector2(options.thin,0.47)
	if shape == "spider" and (options.has("hair") or options.has("hunt")): at = Vector2(0.293,0.328)
	return Vector3(0, at.x, -at.y) * caste_scale(id, role)

## bare: without its web, for the field guide.
static func of(id: String, bare := false) -> Mesh:
	var key := id + ("*" if bare and KINDS[id][4].has("web") else "")
	if not _made.has(key): _made[key] = TinyShapes.new()._make(id, bare)
	return _made[key]

## Outbound leafcutters have empty mandibles. Their kin on the way back carry green cuttings.
static func worker(id: String, laden: bool) -> Mesh:
	# The field guide shows the distinctive Pheidole major. The foragers
	# along the trail are the small-headed minors, even without a load.
	var flip: bool = laden != KINDS[id][4].has("leaf")
	if not flip and id != "pheidole_biconstricta": return of(id)
	var key := id + ("+" if laden else "-")
	if not _made.has(key): _made[key] = TinyShapes.new()._make(id, false, flip, "worker")
	return _made[key]

## Same species and articulation. A guard or reproductive worker keeps
## the worker anatomy. Only the leafcutters and Pheidole have majors here.
static func caste(kind: String, role: String, cargo := false) -> Mesh:
	var major := role == "soldier" and ExpeditionRules.defender(kind) == role
	var queen := role == "queen" and ExpeditionRules.mother(kind) == role
	if not major and not queen: return worker(kind, cargo)
	var key := kind + ":" + role
	if not _made.has(key):
		_made[key] = TinyShapes.new()._make(kind, false, KINDS[kind][4].has("leaf"), role)
	return _made[key]

static func forget() -> void: _made = {}; _mats = {}

func _make(id: String, bare: bool, flip_cargo := false, role := "") -> Mesh:
	var k: Array = KINDS[id].duplicate()
	if bare: k[4] = k[4].duplicate(); k[4].erase("web")
	if flip_cargo:
		k[4] = k[4].duplicate()
		if k[4].has("leaf"): k[4].erase("leaf")
		elif id.begins_with("atta_"): k[4].leaf = true
		else: k[4].crumb = true
	if role != "" and k[0] == "ant":
		var ant: Dictionary = k[4].duplicate()
		if role == "queen":
			ant.queen = true
			ant.head = 1.07 if ant.has("trap") else 1.18
			ant.erase("lobes")
			ant.erase("spines")
		elif role == "soldier":
			ant.major = true
			ant.head = 2.15 if id == "pheidole_biconstricta" else 1.93
		elif role == "worker" and id == "pheidole_biconstricta":
			ant.head = 1.06
			ant.jaws = 0.09
			ant.erase("lobes")
		k[4] = ant
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flier = k[0] in FLIERS
	_hinged = _flier or k[0] in WALKERS
	_hinge()
	var c := []
	for h: String in k[3]: c.append(Color(h).srgb_to_linear())
	call("_" + str(k[0]), c, k[4])
	if k[0] == "butterfly":
		var wings := ShaderMaterial.new()
		wings.shader = preload("res://world/flutter.gdshader")
		wings.set_shader_parameter("pattern", k[4].pattern)
		# The shader converts the sRGB pigments itself. Use the declared vector
		# type so a material copy for flying insects retains both colours.
		for i in 2:
			var pigment := Color(k[3][i])
			wings.set_shader_parameter("base" if i == 0 else "mark", Vector3(pigment.r, pigment.g, pigment.b))
		st.set_material(wings)
		return st.commit()
	if k[0] in ["ant", "termite"]: st.index()
	st.set_material(_mat("shine" if k[4].has("shine") else "clear" if k[4].has("clear") or k[0] in ["waterflea", "copepod", "rotifer"] else "wet" if k[0] in ["worm", "snail", "crab", "prawn", "waterbug", "scorpion", "whirligig"] else "dull" if k[4].has("hair") or k[0] in ["threads", "scum"] else "shell"))
	return st.commit()

static func _mat(what: String) -> Material:
	if _mats.has(what): return _mats[what]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true          # the browser renderer shows linear colours far too dark
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = {"shine": 0.22, "clear": 0.15, "wet": 0.28, "dull": 0.85, "shell": 0.42}[what]
	m.metallic = 0.2 if what == "shine" else 0.0
	if what == "clear":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_mats[what] = m
	return m

# ------------------------------------------------------------------ pieces

func ball(at: Vector3, r: Vector3, c: Color, turn := Basis(), n := 10) -> void:
	var rows := maxi(4, n / 2)
	var x := Transform3D(turn * Basis.from_scale(r), at)
	var nx := x.basis.inverse().transposed()
	var p := func(i: int, j: int) -> Vector3:
		var a := PI * i / rows; var b := TAU * j / n
		return Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
	st.set_color(c.linear_to_srgb())
	for i in rows: for j in n:
		var q := [p.call(i, j), p.call(i, j + 1), p.call(i + 1, j), p.call(i + 1, j + 1)]
		for t: int in ([0, 3, 1, 0, 2, 3] if i > 0 and i < rows - 1 else [0, 2, 3] if i == 0 else [0, 2, 1]):
			st.set_normal((nx * (q[t] as Vector3)).normalized())
			st.add_vertex(x * (q[t] as Vector3))

## A tube through points; a, b: how thick at its start and end.
func limb(pts: Array, a: float, b: float, c: Color, n := 5) -> void:
	st.set_color(c.linear_to_srgb())
	var rings := []
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.21, 0.95, 0.13)).normalized()
		var y := d.cross(x)
		var ring := []
		for j in n + 1:
			var o := x * cos(TAU * j / n) + y * sin(TAU * j / n)
			ring.append([(pts[i] as Vector3) + o * lerpf(a, b, float(i) / (pts.size() - 1)), o])
		rings.append(ring)
	for i in pts.size() - 1: for j in n:
		for q: Array in [rings[i][j], rings[i + 1][j], rings[i][j + 1], rings[i][j + 1], rings[i + 1][j], rings[i + 1][j + 1]]:
			st.set_normal(q[1]); st.add_vertex(q[0])

## A flat piece, from its outline; seen from both sides.
func sheet(pts: Array, c: Color, up := Vector3.UP) -> void:
	st.set_color(c.linear_to_srgb()); st.set_normal(up)
	for i in range(1, pts.size() - 1): for v: Vector3 in [pts[0], pts[i], pts[i + 1]]: st.add_vertex(v)

func legs(c: Color, n: int, hip: float, y: float, z0: float, z1: float, out: float, thick: float, toe := Color(0, 0, 0, 0), bow := 1.35) -> void:
	for s: float in [-1.0, 1.0]: for i in n:
		var t := i / maxf(n - 1.0, 1.0)
		var z := lerpf(z0, z1, t)
		var lean := lerpf(-0.75, 0.95, t)
		var h := Vector3(s * hip, y, z)
		var knee := h + Vector3(s * out * 0.42, y * (bow - 0.6), lean * out * 0.36)
		var shin := h + Vector3(s * out * 0.80, 0, lean * out * 0.75); shin.y = y * 0.28
		var foot := h + Vector3(s * out, 0, lean * out); foot.y = 0.0
		_hinge(h,s if i % 2 == 0 else -s)
		limb([h, knee], thick, thick * 0.85, c, 5)
		limb([knee, shin], thick * 0.8, thick * 0.5, c, 5)
		limb([shin, foot], thick * 0.55, thick * 0.3, c if toe.a == 0.0 else toe, 4)
	_hinge()

func feelers(c: Color, at: Vector3, long: float, thick: float, bent := false) -> void:
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * at.x, at.y, at.z)
		_hinge(a,2.0)
		if bent: limb([a, a + Vector3(s * 0.45, 0.35, -0.45) * long, a + Vector3(s * 0.40, 0.05, -1.05) * long], thick, thick * 0.8, c, 4)
		else: limb([a, a + Vector3(s * 0.30, 0.22, -0.32) * long, a + Vector3(s * 0.62, 0.26, -0.35) * long, a + Vector3(s * 0.95, 0.10, 0.0) * long], thick, thick * 0.35, c, 4)
	_hinge()

func wings(c: Color, at: Vector3, pairs: Array, veins: Color) -> void:
	for s: float in [-1.0, 1.0]: for w: Array in pairs:        # [length, width, angle back, lift]
		var d := Vector3(s * cos(w[2]), w[3], sin(w[2])).normalized()
		var side := Vector3(0, 0, 1) if absf(d.z) < 0.7 else Vector3(s, 0, 0)
		side = (side - d * side.dot(d)).normalized()
		var a := Vector3(s * at.x, at.y, at.z)
		var edge := [a, a + d * w[0] * 0.35 - side * w[1] * 0.30, a + d * w[0] * 0.8 - side * w[1] * 0.30, a + d * w[0], a + d * w[0] * 0.85 + side * w[1] * 0.45, a + d * w[0] * 0.4 + side * w[1] * 0.6]
		sheet(edge, c)
		for e: Vector3 in [edge[2], edge[3], edge[4], edge[5]]: limb([a, e], 0.006, 0.003, veins, 3)

func eyes(at: Vector3, r: float, c: Color) -> void:
	for s: float in [-1.0, 1.0]: ball(Vector3(s * at.x, at.y, at.z), Vector3.ONE * r, c, Basis(), 8)

# ------------------------------------------------------------------ bodies

# Wingless founding queen. The old flight muscles fill a raised thorax.
# Short folded-over scales mark the former wing joints on each side.
func _queen_thorax(c: Array, t: float) -> void:
	var scale := Vector3(0.114 * t, 0.123, 0.160)
	ball(Vector3(0, 0.284, -0.072), scale, c[0], Basis(Vector3.RIGHT, 0.18), 14)
	for s: float in [-1.0, 1.0]:
		var joint := Vector3(s * scale.x * 0.85, 0.335, -0.095)
		var turn := Basis(Vector3.FORWARD, s * 0.53)
		ball(joint, Vector3(0.015,0.030,0.045), (c[0] as Color) * 0.50, turn, 10)
		ball(joint + turn.x * s * 0.011, Vector3(0.009,0.017,0.031), (c[2] as Color).lightened(0.065), turn, 8)

# A continuous tapered shell. Dark sutures sit between the curved plates.
func _queen_gaster(c: Array, t: float, two_nodes: bool) -> void:
	var start := 0.143 if two_nodes else 0.10
	var tint: Color = (c[0] as Color).lerp(c[1], 0.42)
	var rings := [0.0, 0.035, 0.12, 0.25, 0.40, 0.42, 0.44, 0.61, 0.63, 0.65, 0.78, 0.80, 0.82, 0.91, 0.93, 0.95, 1.0]
	var previous := []
	for z: float in rings:
		var seam := z in [0.42, 0.63, 0.80, 0.93]
		var ring := []
		var r := sqrt(maxf(0.0, 4.0 * z * (1.0 - z))) * (1.16 - 0.37 * z) * (0.96 if seam else 1.0)
		var pigment := (tint * (0.38 if seam else 1.08 - 0.28 * z)).linear_to_srgb()
		for j in 16:
			var a := TAU * j / 16.0
			var at := Vector3(0.174 * t * r * cos(a), 0.234 + r * (0.147 * sin(a) + 0.029), start + 0.455 * z)
			var normal := Vector3(r * cos(a) / t, r * sin(a) * 1.14, (z - 0.46) * 1.68).normalized()
			ring.append([at, normal])
		if not previous.is_empty():
			st.set_color(pigment)
			for j in 16:
				var k := (j + 1) % 16
				var tri := [previous[k],ring[j],ring[k]] if z < 1.0 else []
				if z != rings[1]: tri.append_array([previous[j],ring[j],previous[k]])
				for v: Array in tri:
					st.set_normal(v[1])
					st.add_vertex(v[0])
		previous = ring

# Each row holds the distance along the body, height, width and depth
# radii, and pigment strength. Joined plates leave no gaps at eye level.
func _cuticle(rows: Array, color: Color, sides: int, lobes := 0.0) -> void:
	var prev := []
	for i in rows.size():
		var r: Array = rows[i]
		var a: Array = rows[maxi(0, i - 1)]
		var b: Array = rows[mini(rows.size() - 1, i + 1)]
		var ring := []
		for j in sides:
			var angle := TAU * j / sides
			var x := cos(angle)
			var y := sin(angle)
			var p := Vector3(x*r[2], r[1] + y*r[3], r[0])
			# Paired jaw muscles swell behind the eyes, with a shallow median cleft.
			var groove := lobes * smoothstep(-0.38,-0.26,p.z) * maxf(y,0.0) * pow(1.0 - absf(x), 3.0)
			p.y -= groove * 0.026
			var along := Vector3(x*(b[2]-a[2]), b[1]-a[1]+y*(b[3]-a[3]), b[0]-a[0])
			var normal := Vector3(-y*r[2], x*r[3], 0).cross(along).normalized()
			if i == 0: normal = Vector3.FORWARD
			elif i == rows.size()-1: normal = Vector3.BACK
			var light := (0.48 + 0.58 * smoothstep(-0.96,0.65,y)) * (1.0 - groove*0.57)
			ring.append([p, normal, (color * (light * r[4])).linear_to_srgb()])
		if i > 0: _join_shell(prev, ring, i == 1, i == rows.size()-1)
		prev = ring

func _join_shell(prev: Array, ring: Array, start: bool, end: bool) -> void:
	for j in ring.size():
		var k := (j+1) % ring.size()
		var quad := [prev[j],ring[j],prev[k],ring[k]]
		for id: int in ([2,1,3] if start else [0,1,2] if end else [0,1,2,2,1,3]):
			st.set_normal(quad[id][1])
			st.set_color(quad[id][2])
			st.add_vertex(quad[id][0])

# Rotate each cross section from the preceding one. This keeps the inside
# of a flexed knee closed even as the shin turns back towards the soil.
func _jointed(pts: Array, radii: Array, tones: Array, color: Color, sides := 5) -> void:
	var prev := []
	var axis := Vector3.UP
	for i in pts.size():
		var p: Vector3 = pts[i]
		var a: Vector3 = pts[maxi(i-1,0)]
		var b: Vector3 = pts[mini(i+1,pts.size()-1)]
		var along := ((b-p).normalized() + (p-a).normalized()).normalized()
		if i == 0 and absf(axis.dot(along)) > 0.85: axis = Vector3.RIGHT
		axis = (axis - along * along.dot(axis)).normalized()
		var side := along.cross(axis)
		var ring := []
		var tint := (color * float(tones[i])).linear_to_srgb()
		for j in sides:
			var angle := TAU * j / sides
			var n := axis * cos(angle) + side * sin(angle)
			ring.append([p + n*radii[i], along if i == pts.size()-1 else n, tint])
		if i > 0: _join_shell(prev,ring,false,i == pts.size()-1)
		prev = ring

func _trail_legs(c: Color, reach: float, major: bool, queen: bool, termite := false) -> void:
	var weight := 1.16 if major or queen else (0.83 if termite else 1.0)
	for s: float in [-1.0,1.0]:
		for i in 3:
			var hip := Vector3(0.036 * s, 0.236, -0.147 + 0.081 * i)
			if termite: hip = Vector3(0.048*s,0.133,-0.168 + 0.087*i)
			var spread := Vector3(s,0.0,-0.72 + i * 0.83) * reach
			var knee := hip + spread * 0.44 + Vector3.UP * (0.09 if termite else 0.157)
			if major and i == 0:
				hip.z = -0.117
				knee.x = s * 0.293
				knee.z = -0.182
			var coxa := hip + spread * 0.13 - Vector3.UP * 0.021
			var heel := hip + spread * 0.83
			heel.y = 0.038
			var toe := hip + spread
			toe.y = 0.006
			var points := [hip,coxa,coxa.lerp(knee,0.44),coxa.lerp(knee,0.87),knee,knee.lerp(heel,0.09),
				knee.lerp(heel,0.75),heel,heel.lerp(toe,0.75),toe,toe + spread*0.06 - Vector3.UP*0.006]
			var radii := [0.024,0.013,0.020,0.016,0.014,0.010,0.013,0.010,0.005,0.006,0.0]
			for j in radii.size(): radii[j] *= weight
			_hinge(hip,s if i % 2 == 0 else -s)
			_jointed(points,radii,[0.38,0.72,1.1,0.85,0.37,0.62,1.12,0.52,0.88,0.55,0.21],c)
	_hinge()

func _probes(c: Color, root: Vector3, termite := false) -> void:
	for s: float in [-1.0,1.0]:
		var a := Vector3(root.x*s,root.y,root.z)
		var elbow := a + Vector3(s*0.118,0.092,-0.105)
		var tip := elbow + Vector3(s*0.024,-0.104,-0.156)
		if termite:
			elbow = Vector3(s*0.13,0.21,-0.454)
			tip = Vector3(s*0.256,0.167,-0.632)
		var points := [a,a.lerp(elbow,0.30),a.lerp(elbow,0.88),elbow]
		var radii := [0.013,0.008,0.011,0.008]
		var tones := [0.36,0.95,1.15,0.44]
		var segments := 9 if termite else 7
		for j in segments:
			for t: float in [0.54,1.0]:
				var u := (j+t)/segments
				points.append(elbow.lerp(tip,u) + Vector3.UP * 0.021 * sin(PI*u))
				var width := 0.010 if termite else 0.006 + 0.003 * smoothstep(0.55,1.0,u)
				radii.append(width if t < 1.0 else width*0.70)
				tones.append(1.15 if t < 1.0 else 0.52)
		radii[-1] = 0.0
		_hinge(a,2.0)
		_jointed(points,radii,tones,c,4)
	_hinge()

func _ant_abdomen(c: Color, start: float, length: float, width: float, height: float) -> void:
	var rows := []
	for z: float in [0.0,0.035,0.13,0.28,0.34,0.36,0.39,0.55,0.57,0.60,0.74,0.76,0.79,0.91,0.97,1.0]:
		var seam := z in [0.36,0.57,0.76]
		var r := sqrt(maxf(0.0,4.0*z*(1.0-z))) * (1.10-0.26*z) * (0.95 if seam else 1.0)
		rows.append([start + z*length,0.245 + 0.018*r - 0.025*z*z,width*r,height*r,0.36 if seam else 1.06 - z*0.32])
	_cuticle(rows,c,12)

func _ant(c: Array, o: Dictionary) -> void:
	var h: float = o.get("head", 1.0)
	var f: float = o.get("flat", 1.0)
	var t: float = 0.75 if o.has("thin") else 1.0
	var g: float = o.get("gaster", 1.0)
	var trap := o.has("trap")
	var major := o.has("major")
	var queen := o.has("queen")
	var width := 0.115 * h * (0.86 if trap else 1.0)
	var height := 0.095 * f * minf(h, 1.3)
	var front := -0.35 - 0.135 * minf(h,1.35) * (1.2 if trap else 1.0)
	_cuticle([[front,0.225,0,0,0.43],[front+0.012,0.226,width*0.55,height*0.36,0.62],
		[front+0.039,0.239,width*0.80,height*0.68,0.84],[-0.395,0.25,width*0.94,height*0.89,1.0],
		[-0.34,0.26,width,height,1.0],[-0.28,0.263,width*0.97,height*0.96,0.97],
		[-0.239,0.266,width*0.76,height*0.75,0.8],[-0.218,0.261,width*0.41,height*0.52,0.61],
		[-0.196,0.246,0,0,0.36]],c[1],16,o.get("lobes",0.0))
	if queen:
		_queen_thorax(c, t)
	else:
		_cuticle([[-0.24,0.251,0,0,0.4],[-0.195,0.269,0.051*t,0.048*f,0.63],
			[-0.157,0.275,0.077*t,0.071*f,1.07],[-0.113,0.266,0.069*t,0.070*f,0.97],
			[-0.098,0.253,0.059*t,0.059*f,0.43],[-0.074,0.248,0.063*t,0.062*f,1.0],
			[-0.032,0.236,0.056*t,0.054*f,0.75],[0.003,0.247,0.058*t,0.062*f,1.02],
			[0.047,0.233,0.042*t,0.04*f,0.65],[0.099,0.227,0,0,0.31]],c[0],10)
	ball(Vector3(0, 0.23, 0.09), Vector3(0.032, 0.055, 0.035), c[0], Basis(), 6)
	if o.has("nodes"): ball(Vector3(0, 0.235, 0.135), Vector3(0.048, 0.050, 0.034), c[0], Basis(), 8)
	if trap: limb([Vector3(0, 0.26, 0.09), Vector3(0, 0.35, 0.115)], 0.024, 0.002, c[0], 6)
	if queen:
		_queen_gaster(c, t, o.has("nodes"))
	elif o.has("stout"):      # broad shoulders, one big scale on the waist, and a long abdomen pinched after its first ring
		for s: float in [-1.0, 1.0]: ball(Vector3(s * 0.050, 0.305, -0.18), Vector3(0.030, 0.032, 0.034), c[0], Basis(), 8)
		ball(Vector3(0, 0.255, 0.085), Vector3(0.052, 0.085, 0.045), c[0], Basis(), 8)
		_ant_abdomen((c[1] as Color).lerp(c[0],0.5),0.098,0.39,0.112,0.108)
	else:
		_ant_abdomen((c[1] as Color).lerp(c[0],0.5),0.137 if o.has("nodes") else 0.088,0.4*g,0.14*t*g,0.13*f*g)
	var j: float = o.get("jaws", 0.09)
	for s: float in [-1.0, 1.0]:
		if not o.has("blind"):
			var eye := Vector3(s * width * 0.965,0.27,-0.37)
			var r := 0.026 if queen or major else (0.013 if o.has("hook") else 0.020)
			ball(eye,Vector3(r*0.63,r,r*1.24),Color(0.009,0.005,0.004),Basis(Vector3.UP,s*0.22),10)
		var a := Vector3(s * 0.045 * h, 0.218, front + 0.021)
		if trap:            # cocked: held wide open, straight, with a hooked end
			a = Vector3(s * 0.05, 0.235, -0.475)
			limb([a, a + Vector3(s * 0.55, 0, -0.35) * o.trap, a + Vector3(s, 0, -0.42) * o.trap, a + Vector3(s * 1.02, -0.02, -0.66) * o.trap], 0.018, 0.007, (c[0] as Color) * 0.8, 6)
		elif major:
			var jaw: Color = (c[0] as Color) * 0.33
			var bend := Vector3(s * 0.126, 0.20, -0.56)
			var tip := Vector3(s * 0.012, 0.182, -0.638)
			limb([a, bend, tip], 0.049, 0.009, jaw, 8)
			for i in 3:
				var tooth := bend.lerp(tip, i * 0.22 + 0.15)
				limb([tooth, tooth + Vector3(-s * 0.042, 0.0, -0.001)], 0.014, 0.001, jaw, 4)
		else:
			var hook := o.has("hook")
			var bend := a + Vector3(s*(0.074 if hook else 0.022),-0.009,-j*0.62)
			var tip := Vector3(s*0.006,0.21,front - (j*0.82 if hook else j*0.62))
			if o.has("leaf"): tip = Vector3(s*0.004,0.236,-0.548)
			_jointed([a,a.lerp(bend,0.46),bend,bend.lerp(tip,0.52)-Vector3.BACK*j*0.16,tip],
				[0.026,0.021,0.017,0.011,0.0],[0.86,0.67,0.43,0.30,0.19],c[0],6)
		for i in int(o.get("spines", 0)):
			var root := Vector3(s * 0.031, 0.255, -0.18 + i * 0.07)
			limb([root, Vector3(s * 0.10, 0.40 * lerpf(1.0, f, 0.4), -0.19 + i * 0.09)], 0.016, 0.001, c[0], 4)
	if o.has("sting"): limb([Vector3(0, 0.22, 0.46), Vector3(0, 0.17, 0.56)], 0.014, 0.001, c[0], 4)
	_probes(c[2],Vector3(width*0.39,0.245 + height*0.44,front + 0.043))
	var reach := 0.40 * float(o.get("legs", 1.0))
	_trail_legs(c[2], reach, major, queen)
	if o.has("crumb"):
		ball(Vector3(0,0.228,-0.55), Vector3(0.08,0.07,0.09), Color("af7137"),Basis(),7)
		ball(Vector3(-0.035,0.257,-0.594), Vector3(0.05,0.053,0.056),Color("ca985d"),Basis(),6)
	if o.has("leaf"):       # a cut piece of leaf, held upright in the jaws and leaning back over the body
		# A bent cutting. The rib begins in the mandibles, with a thin line
		# of pale tissue along the fold and an uneven outer edge.
		var rib := [Vector3(0, 0.24, -0.546), Vector3(0.017, 0.39, -0.49), Vector3(0.0, 0.54, -0.42), Vector3(-0.03, 0.71, -0.33), Vector3(-0.074, 0.805, -0.24)]
		var green := Color(0.024, 0.091, 0.014)
		var vein := Color(0.103, 0.18, 0.038)
		limb(rib, 0.011, 0.0035, vein, 4)
		for side: float in [-1.0, 1.0]:
			var edge: Array = [rib[0].lerp(rib[1], 0.57)]
			for i in range(1, 4):
				var w: float = [0.0, 0.15, 0.205, 0.143][i] * (1.18 if side > 0 else 0.93)
				var end: Vector3 = rib[i] + Vector3(0.048 + 0.019 * sin(i * 4.0), 0.044 - side * 0.033, w * side)
				edge.append(end)
				limb([rib[i].lerp(rib[i-1], 0.26), end], 0.004, 0.001, vein, 3)
			edge.append(rib[4])
			for i in 4:
				var left: Vector3 = edge[0] if i == 0 else rib[i]
				var right: Vector3 = rib[i+1]
				var pts := [left, right, edge[i+1], edge[i]]
				var normal: Vector3 = (right - left).cross(edge[i+1] - edge[i]).normalized()
				if normal.length_squared() < 0.5: normal = Vector3.RIGHT
				if normal.x < 0.0: normal = -normal
				for corner: int in ([0,1,2] if i == 0 else [0,1,3] if i == 3 else [0,1,2,0,2,3]):
					var tint := green.lerp(vein, 0.38 if corner < 2 else (0.16 if i == 2 else 0.025))
					st.set_color(tint.linear_to_srgb())
					st.set_normal(normal)
					st.add_vertex(pts[corner])

func _termite(c: Array, o: Dictionary) -> void:
	var worker := o.has("blue")
	var nose := o.has("nose")
	var head: Color = c[0]
	var w := 0.113 if worker else 0.121 if nose else 0.138
	_cuticle([[-0.478,0.145,0,0,0.31],[-0.459,0.151,w*0.57,0.048,0.62],
		[-0.424,0.155,w*0.85,0.075,0.89],[-0.335,0.163,w,0.098,1.08],
		[-0.259,0.165,w*0.97,0.10,0.94],[-0.218,0.159,w*0.82,0.078,0.68],
		[-0.18,0.153,w*0.46,0.045,0.52],[-0.159,0.15,0,0,0.38]],head,14)
	if nose:
		limb([Vector3(0, 0.176, -0.389), Vector3(0, 0.19, -0.471), Vector3(0, 0.215, -0.62)], 0.083, 0.012, head.darkened(0.14), 10)
	else:
		var length: float = o.jaws
		for s: float in [-1.0, 1.0]:
			var base := Vector3(s * 0.064, 0.142, -0.43)
			var tip := Vector3(s * 0.006, 0.13, -0.46 - length)
			var mid := base.lerp(tip, 0.64) + Vector3(s * 0.032, -0.014, 0)
			_jointed([base,base.lerp(mid,0.55),mid,mid.lerp(tip,0.61),tip],
				[0.03,0.023,0.014,0.008,0.0],[1.0,0.81,0.66,0.46,0.32],head.darkened(0.83),6)
			if not worker:
				limb([mid, mid + Vector3(-s * 0.037, 0.004, -0.031)], 0.016, 0.002, head.darkened(0.82))
	var plates := [[-0.204,0.15,0,0,0.49]]
	for i in 3:
		var z := -0.158 + i*0.072
		plates.append([z-0.021,0.143,0.08,0.059,0.57])
		plates.append([z,0.15,0.097,0.074,1.04])
		plates.append([z+0.034,0.148,0.095,0.07,0.92])
	plates.append([0.077,0.142,0,0,0.47])
	_cuticle(plates,(c[1] as Color).lerp(head,0.18),10)
	var abdomen := []
	for i in 19:
		var t := i / 18.0
		var r := 0.138 * sqrt(4 * t * (1 - t)) * (0.94 if i % 2 else 1.0)
		abdomen.append([-0.025 + 0.526*t,0.142,r,r*0.85,0.68 if i % 2 else 1.0])
	_cuticle(abdomen,c[1],12)
	for s: float in [-1.0, 1.0]:
		if worker:
			# The blue pouches belong to older workers with short, worn jaws.
			ball(Vector3(s * 0.057, 0.195, 0.055), Vector3(0.035, 0.03, 0.053), Color(0.021, 0.185, 0.46), Basis(), 9)
	_probes(c[2],Vector3(w*0.69,0.171,-0.396),true)
	_trail_legs(c[2],0.26,false,false,true)

func _mite(c: Array, o: Dictionary) -> void:
	var shield := o.has("shield")
	var width := 0.357 if shield else 0.296
	ball(Vector3(0, 0.276, 0.098), Vector3(width, 0.24, 0.39), c[0], Basis(), 16)
	ball(Vector3(0, 0.224, -0.271), Vector3(0.191, 0.147, 0.20), c[1], Basis(Vector3.RIGHT, -0.39), 12)
	var amber: Color = c[2].lerp(Color(0.7, 0.35, 0.075), 0.18)
	for s: float in [-1, 1]:
		if shield:
			ball(Vector3(s * 0.303, 0.268, -0.067), Vector3(0.087, 0.162, 0.235), c[1], Basis(Vector3.UP, s * 0.34), 12)
		else:
			limb([Vector3(s * 0.104, 0.377, -0.194), Vector3(s * 0.081, 0.289, -0.412)], 0.016, 0.007, amber)
		var base := Vector3(s * 0.141, 0.324, -0.256)
		var end := base + Vector3(s * 0.122, 0.108, -0.026)
		limb([base, end], 0.009, 0.004, amber, 4)
		ball(end, Vector3(0.012, 0.032, 0.013), c[2], Basis(Vector3.BACK, -s * 0.86), 6)
		for i in 4:
			var t := 0.34 + i * 0.69
			var at := Vector3(s * width * 0.72 * sin(t), 0.439, 0.098 - 0.279 * cos(t))
			limb([at, at + Vector3(s * 0.044, 0.058, 0.051)], 0.006, 0.001, c[2], 3)
		limb([Vector3(s * 0.035, 0.19, -0.40), Vector3(s * 0.067, 0.157, -0.483), Vector3(s * 0.032, 0.132, -0.525)], 0.032, 0.007, c[2])
		for i in 4:
			var hip := Vector3(s * 0.113, 0.178, -0.313 + i * 0.129)
			var knee := Vector3(s * (0.234 + 0.043 * i), 0.243, -0.445 + i * 0.223)
			var foot := Vector3(s * (0.29 + 0.041 * i), 0.032, -0.578 + i * 0.322)
			limb([hip, knee, foot, foot + Vector3(s * 0.03, -0.032, -0.061 + i * 0.04)], 0.042, 0.010, c[2], 6)
			ball(knee, Vector3.ONE * 0.034, amber, Basis(), 6)

func _springtail(c: Array, _o: Dictionary) -> void:
	var body := Vector3(0, 0.393, 0.113)
	var size := Vector3(0.324, 0.308, 0.36)
	ball(body, size, c[0], Basis(), 16)
	for s: float in [-1.0, 1.0]:
		for j in 3:
			for i in 4:
				var a := 0.40 + 0.5 * j + 0.1 * (i % 2)
				var b := -0.72 + 0.5 * i
				var dir := Vector3(s * sin(a) * cos(b), cos(a) * cos(b), sin(b))
				var spot := body + dir * size * 0.96
				ball(spot, Vector3.ONE * (0.041 if j == 1 else 0.031), c[1], Basis(), 6)
		var base := Vector3(s * 0.053, 0.146, 0.27)
		limb([base, Vector3(s * 0.062, 0.066, 0.19), Vector3(s * 0.074, 0.065, -0.123)], 0.026, 0.006, c[2])
		var root := Vector3(s * 0.084, 0.48, -0.394)
		var elbow := root + Vector3(s * 0.108, 0.181, -0.13)
		limb([root, elbow, elbow + Vector3(s * 0.044, -0.073, -0.148), elbow + Vector3(s * 0.03, -0.21, -0.214)], 0.021, 0.009, c[1], 7)
		ball(elbow, Vector3.ONE * 0.022, c[1], Basis(), 6)
	ball(Vector3(0, 0.368, -0.276), Vector3(0.195, 0.208, 0.176), (c[0] as Color).lerp(c[2], 0.48), Basis(), 14)
	eyes(Vector3(0.127, 0.433, -0.393), 0.046, Color(0.012, 0.007, 0.012))
	legs(c[2], 3, 0.084, 0.22, -0.182, 0.087, 0.267, 0.028)

# Paint directly into the shell. Separate little balls for markings
# would float above the elytra on species of different widths.
func _beetle_paint(c: Array, o: Dictionary, row: int, column: int) -> Color:
	var shell: Color = c[0]
	if column == 0: return shell.darkened(0.82)
	if column >= 9: return c[2]
	if o.has("harlequin"):
		# Interlocking cream and red strokes on the paired wing covers.
		var stroke: String = [
			"22100111", "01220012", "00222100", "11002211",
			"01110022", "20011102", "22001100", "02200211",
			"10222201", "11000220", "01110022", "20111000",
			"22001111", "02200022", "10022110", "11100002"][row]
		if stroke[column - 1] == "1": return Color("b2a481").srgb_to_linear()
		if stroke[column - 1] == "2": return c[1]
	if o.has("eyespots"):
		shell = shell.lerp(Color("4d3a78").srgb_to_linear(), 0.42 + 0.34 * sin(column * 0.77 + row * 0.15) + 0.08 * sin(row * 2.6 + column))
	if o.has("ribs") and column % 2 == 0: shell = shell.darkened(0.20)
	if o.has("skirt") and (column >= 7 or (row + column * 2) % 7 < 2): return c[1]
	return shell

func _beetle_case(c: Array, o: Dictionary, w: float, f: float) -> void:
	# Each profile starts just behind the neck and closes at the tail.
	var profile := [0.0, 0.68, 0.86, 0.93, 0.97, 0.99, 1.0, 1.0, 1.0, 0.99, 0.97, 0.94, 0.89, 0.82, 0.71, 0.50, 0.0]
	if o.has("eyespots") or o.has("lamps") or o.has("feelers"):
		profile = [0.0, 0.80, 0.98, 1.0, 0.98, 0.97, 0.96, 0.94, 0.93, 0.91, 0.89, 0.85, 0.80, 0.73, 0.61, 0.42, 0.0]
	var last := []
	for i in profile.size():
		var t := i / 16.0
		var radius: float = profile[i]
		var z := lerpf(-0.206, 0.50, t)
		var slope: float = (profile[mini(16, i + 1)] - profile[maxi(0, i - 1)]) / 0.088
		var edge := []
		for j in 33:
			var x := mini(j, 32 - j)
			var a := (0.041 if x == 1 else (x - 1.0) * PI / 14.0 if x > 1 and x < 9 else x * PI / 16.0)
			if j > 16: a = -a
			var top := 0.149 * f if x <= 8 else 0.094 * f
			var width := 0.216 * w
			var p := Vector3(width * sin(a) * radius, 0.157 + top * cos(a) * radius, z)
			if x == 0: p.y -= 0.008 * radius
			if o.has("ribs") and x in [2, 4, 6]: p.y += 0.006 * radius
			var n := Vector3(sin(a) / width, cos(a) / top, -slope).normalized()
			edge.append([p, n])
		if i > 0: for j in 32:
			_insect_band(last, edge, j, _beetle_paint(c, o, i - 1, mini(j, 31 - j)))
		last = edge
	if o.has("hercules"):
		for s: float in [-1.0, 1.0]:
			for dot: Vector3 in [Vector3(4, 0.32, 0.014), Vector3(6, 0.79, 0.021), Vector3(7, 1.14, 0.011), Vector3(10, 0.50, 0.017), Vector3(12, 0.87, 0.012), Vector3(13, 0.22, 0.009)]:
				var r: float = profile[int(dot.x)]
				var center := Vector3(s * 0.216 * w * sin(dot.y) * r, 0.157 + 0.149 * f * cos(dot.y) * r, -0.206 + dot.x * 0.706 / 16)
				ball(center, Vector3(dot.z, dot.z * 0.34, dot.z), c[1], Basis(Vector3.BACK, -s * dot.y), 7)
	if o.has("skirt"):
		var rim: Color = c[1].lerp(c[0], 0.38)
		for i in 32:
			var edge := []
			for j in [i, i + 1]:
				var a: float = TAU * j / 32
				edge.append(Vector3(sin(a) * 0.22, 0.163, cos(a) * 0.36))
				edge.append(Vector3(sin(a) * 0.397, 0.088, cos(a) * 0.50))
			sheet([edge[0], edge[2], edge[3], edge[1]], rim)

func _beetle_horns(o: Dictionary, dark: Color) -> void:
	if o.has("hercules"):
		# The long upper horn belongs to the thorax. Its teeth point down.
		limb([Vector3(0, 0.221, -0.267), Vector3(0, 0.337, -0.38), Vector3(0, 0.38, -0.70), Vector3(0, 0.31, -1.025), Vector3(0, 0.235, -1.154)], 0.082, 0.005, dark, 9)
		limb([Vector3(0, 0.337, -0.54), Vector3(0, 0.255, -0.56)], 0.026, 0.002, dark)
		limb([Vector3(0, 0.17, -0.423), Vector3(0, 0.131, -0.62), Vector3(0, 0.167, -0.844), Vector3(0, 0.25, -0.98)], 0.048, 0.003, dark, 8)
		for i in 3:
			var at := Vector3(0, 0.141 + i * 0.009, -0.69 - i * 0.072)
			limb([at, at + Vector3(0, 0.05, 0.017)], 0.018, 0.002, dark)
	elif o.has("dung") or o.has("rhino"):
		# The scarab has a recurved head horn and a pair of shoulders.
		var height := 0.53 if o.has("dung") else 0.439
		limb([Vector3(0, 0.17, -0.439), Vector3(0, 0.295, -0.507), Vector3(0, 0.393, -0.494), Vector3(0, height, -0.39)], 0.048, 0.003, dark, 8)
		for s: float in [-1.0, 1.0]:
			var at := Vector3(s * 0.092, 0.229, -0.285)
			limb([at, at + Vector3(s * 0.01, 0.086, -0.044), at + Vector3(-s * 0.028, 0.131, -0.114)], 0.053, 0.005, dark, 7)

func _beetle_legs(c: Array, o: Dictionary, s: float, w: float) -> void:
	var shell: Color = c[2]
	var scarab := o.has("dung") or o.has("rhino") or o.has("hercules")
	for i in 3:
		var t := i - 1.0
		var hip := Vector3(s * 0.088 * w, 0.122, -0.256 + i * 0.175)
		var knee := Vector3(s * (0.175 * w + 0.112), 0.139 if o.has("skirt") else 0.205, hip.z + t * 0.126)
		var ankle := Vector3(s * (0.19 * w + 0.171), 0.037, hip.z + t * 0.244)
		var toe := ankle + Vector3(s * 0.066, -0.033, t * 0.088)
		if o.has("harlequin") and i == 0:
			knee = Vector3(s * 0.48, 0.29, -0.707)
			ankle = Vector3(s * 0.456, 0.034, -1.094)
			toe = Vector3(s * 0.329, 0.004, -1.235)
		_hinge(hip,s if i % 2 == 0 else -s)
		var thick := 0.036 if scarab else 0.026
		limb([hip, knee], thick * 1.14, thick * 0.73, shell, 6)
		var shin := thick * (1.0 if scarab else 0.55)
		ball(knee, Vector3.ONE * thick * 0.78, shell, Basis(), 6)
		limb([knee, ankle], thick * 0.72, shin, shell, 6)
		ball(ankle, Vector3.ONE * shin, shell, Basis(), 6)
		limb([ankle, toe], 0.016, 0.005, shell)
		if scarab and i == 0:
			for k in 3:
				var base := knee.lerp(ankle, 0.47 + k * 0.2)
				limb([base, base + Vector3(s * 0.062, 0.024, -0.016)], 0.019, 0.002, shell)
		if o.has("harlequin"):
			limb([hip.lerp(knee, 0.47), hip.lerp(knee, 0.67)], 0.028, 0.026, c[1], 6)
			limb([knee.lerp(ankle, 0.2), knee.lerp(ankle, 0.38)], 0.022, 0.021, c[1], 6)
	_hinge()

func _beetle(c: Array, o: Dictionary) -> void:
	var w: float = o.get("wide", 1.0)
	var f: float = o.get("flat", 1.0)
	var dark: Color = c[2]
	var collar: Color = c[0] if o.has("harlequin") or o.has("skirt") else c[1]
	var shoulder := 0.201 * w
	var high := minf(0.146, 0.132 * f)
	_beetle_case(c, o, w, f)
	ball(Vector3(0, 0.16, -0.242), Vector3(shoulder, high, 0.164), collar, Basis(), 16)
	if o.has("collar"):
		ball(Vector3(0, 0.16 + 0.64 * high, -0.242), Vector3(0.127, 0.034, 0.105), c[0], Basis(), 12)
	var head := 0.118 * minf(w, 1.1)
	ball(Vector3(0, 0.137, -0.39), Vector3(head, 0.082, 0.105), dark if o.has("collar") else collar.darkened(0.24), Basis(), 12)
	_beetle_horns(o, dark)
	if o.has("snout"):
		limb([Vector3(0, 0.14, -0.44), Vector3(0, 0.12, -0.63), Vector3(0, 0.05, -0.756)], 0.044, 0.022, dark, 8)
		ball(Vector3(0, 0.051, -0.754), Vector3(0.03, 0.02, 0.02), dark, Basis(), 8)
	for s: float in [-1.0, 1.0]:
		ball(Vector3(s * 0.89 * head, 0.157, -0.414), Vector3(0.021, 0.035, 0.035), Color("100f14").srgb_to_linear(), Basis(), 9)
		if o.has("lamps") or o.has("eyespots"):
			var mark := Color(0.022, 0.013, 0.02) if o.has("eyespots") else Color(0.66, 1.0, 0.13)
			var at := Vector3(s * 0.58 * shoulder, 0.16 + high * 0.736, -0.295 if o.has("eyespots") else -0.19)
			ball(at, Vector3(0.042, 0.021, 0.044), mark, Basis(Vector3.BACK, -s * 0.43), 10)
		if o.has("jaws"):
			limb([Vector3(s * 0.042, 0.136, -0.45), Vector3(s * 0.074, 0.13, -0.548), Vector3(s * 0.005, 0.136, -0.46 - float(o.jaws))], 0.031, 0.005, dark, 6)
		if o.has("feelers"):
			var base := Vector3(s * 0.071, 0.166, -0.421)
			var length: float = o.feelers
			limb([base, base + Vector3(s * 0.17, 0.14, -0.03) * length, base + Vector3(s * 0.39, 0.195, 0.15) * length, base + Vector3(s * 0.52, 0.15, 0.5) * length, base + Vector3(s * 0.52, 0.017, 0.83) * length], 0.018, 0.004, dark)
			for i in 3:
				if o.has("harlequin") and i != 1: continue
				var spike := Vector3(s * shoulder * 0.81, 0.17, -0.31 + i * 0.066)
				limb([spike, spike + Vector3(s * 0.075, 0.015, 0.038)], 0.022, 0.001, c[1])
		else:
			var root := Vector3(s * 0.022, 0.139, -0.565) if o.has("snout") else Vector3(s * 0.062, 0.14, -0.452)
			var tip := root + Vector3(s * 0.163, -0.053, -0.117)
			limb([root, root + Vector3(s * 0.078, 0.028, -0.087), tip], 0.012, 0.006, dark)
			if not (o.has("lamps") or o.has("eyespots") or o.has("skirt")):
				ball(tip, Vector3(0.017, 0.016, 0.026), dark, Basis(), 7)
		_beetle_legs(c, o, s, w)

func _katydid(c: Array, o: Dictionary) -> void:
	var cricket := o.has("wingless")
	var monkey := o.has("spread")
	var thorn := o.has("thorns")
	var hopper := o.has("hopper")
	var dark: Color = c[0].lerp(Color(0.008, 0.004, 0.002), 0.81)
	var rear := [Vector3(0, 0.268, -0.278), Vector3(0.096, 0.268, -0.172)]
	var paint := [c[0]]
	for i in 7:
		var p := Vector3(0.091 - i * i * 0.00154, 0.261 + 0.0016 * i * i, -0.12 + i * 0.086)
		rear.append(p); rear.append(p + Vector3(0.001, 0, 0.013))
		paint.append(c[0]); paint.append(c[1] if cricket or monkey else dark)
	rear.append(Vector3(0, 0.33, 0.459)); paint.append(c[0])
	_shell_bands(rear, paint, 1.08)
	ball(Vector3(0, 0.31, -0.25), Vector3(0.109, 0.12, 0.139), c[0], Basis(), 12)
	ball(Vector3(0, 0.298, -0.405), Vector3(0.094, 0.124, 0.091), c[0], Basis(Vector3.RIGHT, 0.22), 12)
	eyes(Vector3(0.076, 0.348, -0.438), 0.041 if monkey or cricket else 0.032, Color(0.044, 0.023, 0.009))
	if thorn: limb([Vector3(0, 0.382, -0.422), Vector3(0, 0.583, -0.503)], 0.031, 0.001, c[1], 5)
	if hopper:
		for i in 6:
			var p := Vector3(0, 0.375, -0.347 + i * 0.039)
			limb([p, p + Vector3(0, 0.091 + 0.033 * sin(i * 0.66), 0.032)], 0.031, 0.007, c[1], 5)
	for s: float in [-1, 1]:
		limb([Vector3(s * 0.04, 0.25, -0.45), Vector3(s * 0.036, 0.179, -0.459), Vector3(s * 0.013, 0.173, -0.466)], 0.023, 0.003, dark)
		if o.has("leaf"):
			_leaf_forewing(s, c, o.has("bites"))
			if o.has("eyes"): _peacock_display(s, c)
		elif cricket:
			limb([Vector3(s * 0.013, 0.309, 0.38), Vector3(s * 0.063, 0.355, 0.543), Vector3(s * 0.113, 0.377, 0.665)], 0.014, 0.002, c[1])
		elif monkey:
			limb([Vector3(s * 0.077, 0.381, -0.317), Vector3(s * 0.112, 0.336, -0.256), Vector3(s * 0.081, 0.312, -0.076)], 0.021, 0.009, c[1])
		else:
			_veined_wing(Vector3(s * 0.058, 0.384, -0.205), Vector3(s * 0.017, -0.038, 0.831 if hopper else 0.725), Vector3(s * 0.11, -0.156, 0), dark, c[0], c[2])
		if thorn:
			for i in 6:
				var p := Vector3(s * 0.056, 0.36 + 0.041 * sin(i * 0.6), -0.353 + i * 0.041)
				limb([p, p + Vector3(s * 0.077, 0.119, -0.025)], 0.025, 0.001, c[1], 5)
		var hip := Vector3(s * 0.051, 0.239, -0.05)
		var knee := Vector3(s * 0.30, 0.593, 0.347)
		var heel := Vector3(s * 0.357, 0.029, 0.416 if cricket else 0.541)
		if monkey:
			knee = Vector3(s * 0.68, 0.296, 0.059)
			heel = Vector3(s * 0.56, 0.028, 0.582)
		var thigh := hip.lerp(knee, 0.33) + Vector3(0, 0.022, 0)
		var r := 0.077 if hopper or cricket else 0.046
		limb([hip, thigh, knee], r, 0.017, c[2], 8)
		ball(knee, Vector3.ONE * 0.024, dark, Basis(), 6)
		limb([knee, heel], 0.018, 0.010, c[1] if hopper else c[2])
		limb([heel, heel + Vector3(s * 0.028, -0.024, -0.074), heel + Vector3(s * 0.05, -0.027, -0.152)], 0.013, 0.005, dark)
		for i in 7:
			var at := knee.lerp(heel, 0.16 + i * 0.108)
			limb([at, at + Vector3(s * 0.021, -0.022, 0.052 if thorn else 0.025)], 0.008, 0.0006, c[1] if thorn else dark, 4)
			if thorn or hopper:
				var p := thigh.lerp(knee, i * 0.132)
				limb([p, p + Vector3(s * 0.061, 0.077, -0.016)] if thorn else [p, p + Vector3(s * 0.051, -0.019, -0.015)], 0.014, 0.001, c[1] if thorn else dark, 4)
		var root := Vector3(s * 0.035, 0.382, -0.444)
		var length := 0.29 if monkey or hopper else o.get("feelers", 1.05) as float
		limb([root, root + Vector3(s * 0.17, 0.31, -0.33) * length, root + Vector3(s * 0.36, 0.368, -0.61) * length, root + Vector3(s * 0.512, 0.29, -0.906) * length], 0.009, 0.0016, dark, 4)
	legs(c[2], 2, 0.061, 0.24, -0.271, -0.133, 0.271, 0.019, dark, 1.14)

# A folded pair of leaf blades. The midrib follows the blade right down to its tip.
func _leaf_forewing(s: float, c: Array, bitten: bool) -> void:
	var rib := []
	var top := []
	var base := []
	var vein: Color = c[0].lerp(Color(0.76, 0.54, 0.18), 0.36)
	for i in 21:
		var t := i / 20.0
		var depth := pow(sin(t * PI), 0.73)
		var at := Vector3(s * (0.085 + depth * 0.048), 0.33 + t * 0.037, -0.244 + t * 0.906)
		rib.append(at)
		top.append(at + Vector3(-s * 0.068, 0.232, 0) * depth * (0.54 if bitten and i in [5, 6, 13] else 1.0))
		base.append(at + Vector3(-s * 0.026, -0.168, 0) * depth * (0.58 if bitten and i in [9, 15, 16] else 1.0))
		if i == 0: continue
		for row: Array in [top, base]:
			var panel := [rib[i - 1], rib[i], row[i], row[i - 1]]
			if i == 1: panel.pop_back()
			if i == 20: panel.remove_at(2)
			var up := Vector3(s, 0.28 if row == top else -0.158, 0).normalized()
			if (panel[2] - panel[0]).cross(panel[1] - panel[0]).dot(up) < 0.0: panel.reverse()
			sheet(panel, c[0].lerp(c[2], 0.26 + 0.21 * sin(i * 1.13)), up)
			if i > 2 and i % 2 == 0: limb([rib[i - 2], row[i]], 0.006, 0.001, vein, 3)
	limb(rib, 0.012, 0.002, vein, 5)

func _peacock_display(s: float, c: Array) -> void:
	var root := Vector3(s * 0.05, 0.357, -0.139)
	var span := Vector3(s * 0.565, 0.542, 0.463)
	var chord := Vector3(0, -0.236, 0.493)
	var dark := Color(0.021, 0.009, 0.006)
	_veined_wing(root, span, chord, dark, c[1], c[0])
	var face := chord.cross(span).normalized() * s
	var centre := root + span * 0.645 + chord * 0.088
	var turn := Basis.looking_at(face)
	for i in 4:
		var radius := [0.149, 0.128, 0.101, 0.075][i] as float
		ball(centre, Vector3(radius, radius, 0.009 + i * 0.008), [dark, Color(0.88, 0.59, 0.18), Color(0.17, 0.216, 0.243), dark][i], turn, 14)
	ball(centre + span * 0.045, Vector3(0.021, 0.027, 0.038), Color(0.94, 0.86, 0.62), turn, 8)

## UV.x is zero on the body, 1..2 on the forewing and 3..4 on the hindwing.
## The same geometry and two-sided markings are used at rest and in flight.
func _butterfly(c: Array, o: Dictionary) -> void:
	st.set_uv(Vector2.ZERO)
	var moth := o.has("moth")
	var thick := 1.35 if moth else 0.85 if o.has("long") else 1.0
	ball(Vector3(0, 0.10, 0.065), Vector3(0.035 * thick, 0.04 * thick, 0.25), c[2], Basis(), 8)
	ball(Vector3(0, 0.12, -0.16), Vector3(0.052 * thick, 0.055 * thick, 0.11), c[2], Basis(), 8)
	ball(Vector3(0, 0.12, -0.285), Vector3(0.045, 0.045, 0.045), c[2], Basis(), 8)
	eyes(Vector3(0.035, 0.13, -0.30), 0.025, Color(0.02, 0.01, 0.01))
	legs(c[2], 3, 0.02, 0.09, -0.225, -0.105, 0.12, 0.007)
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(s * 0.155, 0.206, -0.49 if moth else -0.625)
		limb([Vector3(s * 0.02, 0.15, -0.31), Vector3(s * 0.06, 0.20, -0.42), tip], 0.006, 0.003, c[2], 4)
		if not moth: ball(tip, Vector3(0.010, 0.009, 0.025), c[2], Basis(Vector3.UP, -s * 0.42), 6)
	for s: float in [-1.0, 1.0]:
		for w in 2:
			var outline := _outline(o, w)
			var hinge := Vector3(s * 0.025, 0.143 - w * 0.022, -0.18 + w * 0.08)
			var angle: float = o.get("lift", 0.33)
			var up := Vector3(-s * sin(angle), cos(angle), 0)
			var ray := Vector3(s * cos(angle), sin(angle), 0)
			var rim := PackedVector3Array()
			var steps := 40
			for j in steps + 1:
				var v := float(j) / steps
				var f := v * (outline.size() - 1)
				var i := mini(int(f), outline.size() - 2)
				var p := outline[i].cubic_interpolate(outline[i + 1], outline[maxi(0, i - 1)], outline[mini(i + 2, outline.size() - 1)], f - i)
				if o.has("scallops"): p *= 1.0 - 0.024 * sin(v * PI * 9.0)
				# Tails follow the vein, not the camera. Keep their bases broad.
				if w == 1 and o.has("tails"):
					p *= 1.0 + 0.48 * maxf(0, 1.0 - absf(v - 0.675) * 18.0) + 0.13 * maxf(0, 1.0 - absf(v - 0.55) * 22.0)
				if w == 1 and o.has("leaf"): p *= 1.0 + 0.39 * maxf(0, 1.0 - absf(v - 0.75) * 14.0)
				rim.append(ray * p.x + Vector3.BACK * p.y)
			# Two rings let the wing arch gently. Reverse winding on the left so
			# FRONT_FACING always means the upper surface, even at the low camera.
			st.set_color(Color.WHITE)
			for j in steps:
				for i in 2:
					var order := [0, 1, 3] if i == 0 else [0, 1, 3, 0, 3, 2]
					if s < 0: order.reverse()
					for k: int in order:
						var u := (i + k % 2) * 0.5
						var a := j + k / 2
						st.set_uv(Vector2(1.0 + 2.0 * w + u, (a + (0.5 if u == 0 else 0.0)) / steps))
						st.set_normal(up)
						st.add_vertex(hinge + rim[a] * u + Vector3.UP * (0.025 if i + k % 2 == 1 else 0.0))

## Wing edge, leading to trailing, in the plane of a single wing.
func _outline(o: Dictionary, w: int) -> PackedVector2Array:
	if w == 1:
		if o.has("long"): return PackedVector2Array([Vector2(0.60, -0.10), Vector2(0.70, 0.08), Vector2(0.68, 0.24), Vector2(0.52, 0.42), Vector2(0.29, 0.51), Vector2(0.14, 0.46), Vector2(0.02, 0.27)])
		var span := 1.15 if o.has("round") else 0.82 if o.has("wide") else 1.0
		return Transform2D.IDENTITY.scaled(Vector2(1.0, span)) * PackedVector2Array([Vector2(0.65, -0.10), Vector2(0.73, 0.12), Vector2(0.70, 0.30), Vector2(0.56, 0.49), Vector2(0.38, 0.58), Vector2(0.20, 0.55), Vector2(0.08, 0.44), Vector2(0.015, 0.25)])
	if o.has("long"): return PackedVector2Array([Vector2(0.22, -0.23), Vector2(0.56, -0.48), Vector2(0.85, -0.58), Vector2(0.99, -0.53), Vector2(1.02, -0.40), Vector2(0.88, -0.20), Vector2(0.66, 0.03), Vector2(0.45, 0.14)])
	if o.has("wide"): return PackedVector2Array([Vector2(0.32, -0.20), Vector2(0.72, -0.32), Vector2(1.08, -0.36), Vector2(1.0, -0.145), Vector2(0.83, 0.06), Vector2(0.68, 0.18), Vector2(0.40, 0.16)])
	var peak := 0.59 if o.has("point") else 0.51
	return PackedVector2Array([Vector2(0.18, -0.22), Vector2(0.42, -0.4), Vector2(0.72, -0.51), Vector2(0.96,-peak), Vector2(1.01, -0.35), Vector2(0.96, -0.14), Vector2(0.80, 0.075), Vector2(0.61, 0.18), Vector2(0.36, 0.17)])

# Both the bees and the beetles have markings on a continuous shell.
# Each section is a ring of [position, normal] pairs, starting at the top.
func _insect_band(a: Array, b: Array, j: int, color: Color) -> void:
	st.set_color(color.linear_to_srgb())
	if a[j][0] != a[j + 1][0]:
		for q: Array in [a[j], a[j + 1], b[j]]:
			st.set_normal(q[1])
			st.add_vertex(q[0])
	if b[j][0] != b[j + 1][0]:
		for q: Array in [b[j], a[j + 1], b[j + 1]]:
			st.set_normal(q[1])
			st.add_vertex(q[0])

func _bee_abdomen(c: Array, o: Dictionary, f: float) -> void:
	var r := 0.155 * f
	var last := []
	# The broad front of the abdomen tapers into the last three segments.
	var widths := [0.0, 0.68, 0.93, 1.0, 0.99, 0.92, 0.79, 0.54, 0.0]
	for i in widths.size():
		var t: float = [0.0, 0.125, 0.25, 0.375, 0.50, 0.665, 0.81, 0.935, 1.0][i]
		var center := Vector3(0, 0.268 - t * t * 0.04, 0.016 + t * 0.49)
		var edge := []
		var slope: float = (widths[mini(i + 1, 8)] - widths[maxi(i - 1, 0)]) * r / 0.1225
		for j in 15:
			var a := TAU * j / 14.0
			var point := center + Vector3(sin(a), 0.88 * cos(a), 0) * r * float(widths[i])
			var normal := Vector3(sin(a), cos(a) / 0.88, -slope).normalized()
			edge.append([point, normal])
		if i > 0:
			var mark: Color = c[1]
			if o.has("tail"): mark = Color("e3bc65").srgb_to_linear() if i < 6 else c[1]
			elif o.has("gold") and i < 7: mark = c[0]
			var base: Color = c[1] if (o.has("gold") and i < 7) or (o.has("tail") and i >= 6) else c[0]
			var band := 0.34 if o.has("stripes") or o.has("tail") else 0.15
			var seam := []
			for j in 15:
				seam.append([last[j][0].lerp(edge[j][0], 1.0 - band) + Vector3(edge[j][1]) * 0.004, edge[j][1]])
			for j in 14:
				_insect_band(last, seam, j, base)
				_insect_band(seam, edge, j, mark if i in [3, 4, 5, 6] else base.darkened(0.14))
		last = edge

# A broad forewing with a rounded marginal cell; the smaller hindwing
# joins the thorax farther back and below the leading wing.
func _bee_wing(root: Vector3, side: float, fore: bool, tint: Color, carpenter: bool) -> void:
	_hinge(root,3.0 if fore else 4.0)
	var out := Vector3(side * (0.64 if fore else 0.32), 0.22 if fore else 0.15, 0.82).normalized()
	var crosswise := Vector3(-side * out.z, 0, absf(out.x)).normalized()
	crosswise = crosswise.rotated(out, side * (0.29 if fore else 0.2))
	var normal := out.cross(crosswise) * -side
	var length := 0.67 if fore else 0.46
	var width := 0.195 if fore else 0.123
	var edge := []
	for uv: Vector2 in [Vector2.ZERO, Vector2(0.36, -0.24), Vector2(0.78, -0.29), Vector2(0.93, -0.19), Vector2(1, 0.07), Vector2(0.96, 0.38), Vector2(0.79, 0.59), Vector2(0.51, 0.56), Vector2(0.22, 0.34)]:
		edge.append(root + out * length * uv.x + crosswise * width * uv.y)
	# The material is shared with the whole bee. Alpha here exposes the
	# opposite legs through the head in the compatibility renderer.
	if not carpenter: tint = tint.lerp(Color("80776c").srgb_to_linear(), 0.32)
	var membrane := edge.duplicate()
	if side < 0: membrane.reverse()
	sheet(membrane, tint, normal)
	var ink := Color("43332b").srgb_to_linear() if not carpenter else Color("281c44").srgb_to_linear()
	limb([root, edge[1], edge[2], edge[3], edge[4]], 0.006, 0.002, ink, 4)
	limb([edge[4], edge[5], edge[6], edge[7], edge[8], root], 0.0025, 0.002, ink, 3)
	var joint := root + out * length * 0.53 + crosswise * width * 0.09
	limb([root, joint, edge[5]], 0.004, 0.002, ink, 3)
	if fore:
		limb([edge[1], joint, edge[2]], 0.003, 0.002, ink, 3)
		limb([edge[7], joint, edge[6]], 0.0025, 0.002, ink, 3)
		limb([edge[2], edge[3]], 0.008, 0.002, ink, 4)
	_hinge()

func _bee(c: Array, o: Dictionary) -> void:
	var f: float = o.get("fat", 1.0)
	var wing := Color(o.wing).srgb_to_linear()
	var eye := Color("1d191c").srgb_to_linear()
	var face: Color = c[1] if o.has("gold") else c[0]
	ball(Vector3(0, 0.28, -0.12), Vector3(0.165 * f, 0.165 * f, 0.196), c[0], Basis(), 14)
	ball(Vector3(0, 0.256, -0.365), Vector3(0.154 * f, 0.142 * f, 0.114), face, Basis(), 14)
	_bee_abdomen(c, o, f)
	if o.has("tongue"):
		limb([Vector3(0, 0.19, -0.435), Vector3(0, 0.11, -0.34), Vector3(0, 0.085, 0.30)], 0.013, 0.003, Color(0.035, 0.018, 0.01), 5)
	feelers(c[2], Vector3(0.042 * f, 0.28, -0.454), 0.19, 0.012, true)
	for s: float in [-1.0, 1.0]:
		ball(Vector3(s * 0.121 * f, 0.273, -0.396), Vector3(0.049 * f, 0.102 * f, 0.068), eye, Basis(Vector3.BACK, -s * 0.14), 12)
		var jaw := Vector3(s * 0.045 * f, 0.256 - 0.078 * f, -0.43)
		limb([jaw, jaw + Vector3(0, -0.035, -0.04), jaw + Vector3(-s * 0.05 * f, -0.045, -0.052)], 0.025 if o.has("jaws") else 0.016, 0.005, c[2], 5)
		_bee_wing(Vector3(s * 0.091 * f, 0.28 + 0.112 * f, -0.16), s, true, wing, o.has("carpenter"))
		_bee_wing(Vector3(s * 0.085 * f, 0.28 + 0.103 * f, -0.057), s, false, wing, o.has("carpenter"))
		for i in 3:
			var hip := Vector3(s * 0.072 * f, 0.205, -0.223 + 0.098 * i)
			var knee := Vector3(s * (0.171 * f + 0.023 * i), 0.175, -0.268 + 0.181 * i)
			var ankle := Vector3(s * (0.203 * f + 0.018 * i), 0.049, -0.297 + 0.279 * i)
			var foot := ankle + Vector3(s * 0.026, -0.046, 0.093 * (i - 1))
			limb([hip, knee], 0.024, 0.018, c[2])
			ball(knee, Vector3.ONE * 0.019, c[2], Basis(), 6)
			limb([knee, ankle], 0.017, 0.014, c[2])
			ball(ankle, Vector3.ONE * 0.015, c[2], Basis(), 6)
			limb([ankle, foot, foot + Vector3(s * 0.026, 0, 0.017)], 0.015, 0.003, c[2])
			if i == 2:
				var tibia := 0.06 if o.has("tongue") else 0.037
				ball(knee.lerp(ankle, 0.55), Vector3(0.028, tibia, 0.106), c[2], Basis(Vector3.RIGHT, 0.65), 10)

# Build both margins and their veins on the same curve. The tip is a separate colour band.
func _veined_wing(root: Vector3, span: Vector3, chord: Vector3, vein: Color, membrane: Color, tip: Color, spotted := false) -> void:
	if _flier: _hinge(root,3.0)
	var edge := [root]
	var rear := [root]
	var n := span.cross(chord).normalized()
	var widths := [0.0, 0.35, 0.79, 1.0, 1.0, 0.82, 0.54, 0.0]
	var stations := [0.0, 0.14, 0.33, 0.55, 0.73, 0.86, 0.95, 1.0]
	var fine_vein := clampf(span.length() * 0.007, 0.002, 0.005)
	for i in range(1, stations.size()):
		var at: Vector3 = root + span * stations[i]
		edge.append(at - chord * widths[i] * 0.40)
		rear.append(at + chord * widths[i] * 0.60)
		var strip := [edge[i - 1], edge[i], rear[i], rear[i - 1]]
		if i == 1: strip.pop_back()
		if i == stations.size() - 1: strip.remove_at(2)
		if n.y > 0.0: strip.reverse()
		sheet(strip, tip if i >= 6 else membrane, n if n.y > 0.0 else -n)
		if spotted and i % 2 == 0:
			limb([edge[i - 1], edge[i]], 0.009, 0.007, vein, 4)
		if i in [2, 4, 5]:
			limb([edge[i], rear[i]], fine_vein * 0.44, fine_vein * 0.32, vein, 3)
	limb(edge, fine_vein, fine_vein * 0.60, vein, 4)
	limb(rear, fine_vein * 0.66, fine_vein * 0.32, vein, 3)
	for j in [4, 6]:
		limb([root, (edge[2] as Vector3).lerp(rear[2], 0.66 if j == 4 else 0.29), rear[j]], fine_vein * 0.6, fine_vein * 0.33, vein, 3)
	_hinge()

func _fly(c: Array, o: Dictionary) -> void:
	var hover := o.has("shine")
	var stripe: Color = c[0].lerp(Color(0.74, 0.53, 0.27), 0.18 if hover else 0.45)
	ball(Vector3(0, 0.31, -0.113), Vector3(0.164, 0.155, 0.195), c[0], Basis(), 14)
	var shell := [Vector3(0, 0.28, -0.029), Vector3(0.115, 0.28, 0.038)]
	var paint := [c[0]]
	for i in 5:
		var w := (0.171 if hover else 0.151) - 0.011 * (i - 1.24) * (i - 1.24)
		shell.append(Vector3(w, 0.287, 0.079 + 0.084 * i))
		shell.append(Vector3(w * 0.99, 0.287, 0.093 + 0.084 * i))
		paint.append(c[0] if hover else c[1]); paint.append(c[2] if hover else stripe)
	shell.append(Vector3(0, 0.285, 0.479)); paint.append(c[0])
	_shell_bands(shell, paint, 0.82)
	ball(Vector3(0, 0.303, -0.342), Vector3(0.144, 0.129, 0.10), stripe, Basis(), 12)
	for s: float in [-1, 1]:
		var eye := Vector3(s * 0.100, 0.326, -0.374)
		var hue := Color(o.eyes).srgb_to_linear()
		ball(eye, Vector3(0.093, 0.12, 0.103), hue, Basis(), 14)
		if not hover:
			for h: float in [-0.034, 0.034]:
				var line := []
				for i in 10:
					var a := -1.15 + 0.37 * i
					line.append(eye + Vector3(s * 0.088 * cos(a), h, 0.098 * sin(a)))
				limb(line, 0.012, 0.009, Color("572f4d").srgb_to_linear())
			limb([Vector3(s * 0.044, 0.413, -0.253), Vector3(s * 0.068, 0.455, -0.123), Vector3(s * 0.057, 0.428, 0.0)], 0.016, 0.009, stripe)
		limb([Vector3(s * 0.023, 0.328, -0.431), Vector3(s * 0.03, 0.36, -0.492), Vector3(s * 0.048, 0.40, -0.525)], 0.012, 0.002, c[2])
		_veined_wing(Vector3(s * 0.091, 0.419, -0.086), Vector3(s * (0.404 if hover else 0.268), 0.058, 0.595), Vector3(s * 0.183, 0, -0.11), c[2], Color(0.46, 0.45, 0.38), Color(0.39, 0.38, 0.31))
	limb([Vector3(0, 0.23, -0.392), Vector3(0, 0.146 if hover else 0.084, -0.428)], 0.025, 0.013, c[2], 6)
	legs(c[2], 3, 0.068, 0.222, -0.206, -0.014, 0.285, 0.020, stripe, 1.15)

func _mosquito(c: Array, o: Dictionary) -> void:
	var sand := o.has("wings_up")
	var tilted := o.has("tilt")
	var ink: Color = c[0] if tilted else c[2]
	var pale: Color = c[2] if tilted else c[0].lerp(Color(0.76, 0.85, 0.95), 0.48)
	var root := Vector3(0, 0.357, -0.18)
	ball(root, Vector3(0.070, 0.092, 0.10), c[0])
	ball(Vector3(0, 0.31, -0.30), Vector3(0.054, 0.053, 0.054), c[0], Basis(), 8)
	eyes(Vector3(0.034, 0.321, -0.326), 0.034, Color(0.016, 0.032, 0.017))
	var tip := Vector3(0, 0.16, -0.50 if sand else -0.657)
	limb([Vector3(0, 0.294, -0.318), tip], 0.013, 0.003, ink)
	var abdomen := [Vector3(0, 0.357, -0.16)]
	var paint := []
	for i in 8:
		var t := i / 7.0
		var z := -0.113 + t * 0.547
		var w := 0.032 + (0.022 if sand else 0.010) * sin(t * PI) - t * 0.005
		var y := 0.36 + (0.267 if tilted else -0.081) * t
		abdomen.append(Vector3(w, y, z))
		abdomen.append(Vector3(w, y + (0.006 if tilted else -0.002), z + 0.014))
		paint.append(c[1]); paint.append(pale if not sand else c[2])
	abdomen.append(abdomen[-1] + Vector3(-abdomen[-1].x, 0, 0.025)); paint.append(c[1])
	_shell_bands(abdomen, paint, 1.0, 8)
	for s: float in [-1, 1]:
		if tilted:
			limb([Vector3(s * 0.021, 0.31, -0.336), tip + Vector3(s * 0.014, 0.017, 0.013)], 0.009, 0.005, c[1], 4)
		var shoulder := Vector3(s * 0.045, 0.412, -0.169)
		var wing := Vector3(s * 0.26, 0.486, 0.345) if sand else Vector3(s * 0.125, 0.246 if tilted else 0.041, 0.55)
		_veined_wing(shoulder, wing, Vector3(s * 0.058, 0.021, -0.19) if sand else Vector3(s * 0.108, 0.016, -0.02), ink, Color(0.50, 0.50, 0.44), Color(0.38, 0.38, 0.31), tilted)
		if sand:
			for i in 12:
				var at := root + Vector3(s * 0.046, 0.067 * sin(i * 0.28), -0.076 * cos(i * 0.28))
				limb([at, at + (at - root) * 0.65], 0.006, 0.0005, c[1], 3)
		else:
			limb([root + Vector3(s * 0.032, 0.025, -0.07), shoulder, root + Vector3(s * 0.04, 0.021, 0.08)], 0.012, 0.007, pale)
		for i in 3:
			var angle := i - 1.0
			var hip := root + Vector3(s * 0.023, -0.044, angle * 0.047)
			var knee := Vector3(s * (0.188 + i * 0.047), 0.484 + i * 0.043, -0.182 + angle * 0.233)
			var heel := Vector3(s * (0.379 + i * 0.032), 0.103, -0.132 + angle * 0.418)
			var foot := heel + Vector3(s * 0.096, -0.102, angle * 0.157)
			limb([hip, knee, heel, foot], 0.012, 0.004, ink)
			if tilted:
				for j in 3:
					var start := heel.lerp(foot, j * 0.32)
					limb([start, start.lerp(foot, 0.18)], 0.009, 0.007, pale, 4)
	feelers(ink, Vector3(0.018, 0.338, -0.34), 0.235 if sand else 0.154, 0.006, true)

func _spider(c: Array, o: Dictionary) -> void:
	var t: float = o.get("thick", 1.0)
	var span: float = o.legs
	var hairy := o.has("hair")
	var gold := o.has("gold")
	var decoy := o.has("decoy")
	var social := o.has("sheet")
	var hunting := o.has("hunt")
	var leg: Color = c[2]
	var dark := Color("271a1a").srgb_to_linear()
	var cream := Color("efd7a1").srgb_to_linear()
	var chest := Vector3(0, 0.19, -0.172)
	var back := Vector3(0, 0.236 if not social else 0.31, 0.238)
	var size := Vector3(0.213, 0.184, 0.265)
	if gold: size = Vector3(0.117, 0.127, 0.321)
	if decoy: size = Vector3(0.166, 0.17, 0.227)
	if social: size = Vector3(0.242, 0.249, 0.258)
	if hunting: size = Vector3(0.163, 0.139, 0.262)
	var shield := Vector3(0.20, 0.131, 0.214) if hairy or hunting else Vector3(0.157, 0.103, 0.191)
	ball(chest, shield, c[0], Basis(), 14)
	ball(Vector3(0, 0.183, 0.003), Vector3(0.089, 0.082, 0.107), c[0])
	ball(back, size, c[1], Basis(), 16)
	if decoy:
		limb([back + Vector3(0, 0.019, 0.123), back + Vector3(0, 0.161, 0.306)], 0.115, 0.008, c[1], 10)
	if hairy:
		for i in 76:
			var a := i * 2.4
			var h := (i + 1) / 77.0
			var dir := Vector3(cos(a) * sqrt(1 - h*h), h, sin(a) * sqrt(1 - h*h))
			var p := back + size * dir * 0.93
			limb([p, p + dir * 0.052 + Vector3.BACK * 0.026], 0.006, 0.0006, (c[1] as Color).lightened(0.065), 3)
	for s: float in [-1.0, 1.0]:
		var eye := chest + Vector3(s * 0.036, shield.y * 0.68, -shield.z * 0.638)
		ball(eye, Vector3(0.054, 0.024, 0.044), c[0], Basis(), 8)
		for j in 4:
			var p := eye + Vector3(s * (j % 2 - 0.5) * 0.036, 0.02 - (j / 2) * 0.012, -0.006 - 0.026 * (j / 2))
			ball(p, Vector3.ONE * (0.023 if hunting and j == 0 else 0.014), Color(0.004, 0.004, 0.003), Basis(), 6)
		if not hairy:
			for j in 5:
				var a := -0.89 + 0.42 * j
				var p := back + size * Vector3(0.53 * s * cos(a), 0.77 * cos(a), 0.924 * sin(a))
				var mark := cream if gold or hunting and j % 2 else dark
				ball(p, Vector3(0.026, 0.021, 0.022) if gold else Vector3(0.042, 0.02, 0.023), mark, Basis(Vector3.UP, -0.53 * s), 8)
		else:
			for j in 4:
				var a := -0.88 + 0.53 * j
				var d := Vector3(s * cos(a), 0, sin(a))
				limb([chest + Vector3.UP * 0.129, chest + d * 0.105 + Vector3.UP * 0.114, chest + d * 0.173 + Vector3.UP * 0.068], 0.011, 0.004, (c[0] as Color).darkened(0.47))
		var jaw := Vector3(s * 0.053, 0.139, -0.371)
		ball(jaw, Vector3(0.051, 0.065, 0.072), Color("a23b24").srgb_to_linear() if hunting else leg, Basis(), 9)
		limb([jaw, jaw + Vector3(0, -0.083, -0.063), jaw + Vector3(-s * 0.034, -0.112, -0.023)], 0.031, 0.002, dark, 6)
		limb([Vector3(s * 0.099, 0.15, -0.291), Vector3(s * 0.159, 0.20, -0.437), Vector3(s * 0.13, 0.016, -0.536)], 0.021 * t, 0.012 * t, leg, 7)
		if hairy: limb([Vector3(s * 0.048, 0.18, 0.451), Vector3(s * 0.062, 0.187, 0.559)], 0.024, 0.01, c[1])
		for i in 4:
			var a: float = [-1.064, -0.433, 0.295, 1.025][i]
			var d := Vector3(s * cos(a), 0, sin(a))
			var l: float = span * ([1.13, 0.93, 0.52, 1.0] if gold else [0.95, 0.85, 0.74, 1.0])[i]
			var hip := Vector3(s * 0.116, 0.17, -0.264 + i * 0.056)
			_hinge(hip, s if i % 2 == 0 else -s)
			var knee := hip + d * l * 0.39 + Vector3.UP * 0.24 * span
			var shin := hip + d * l * 0.73 - Vector3.UP * 0.061
			var foot := hip + d * l; foot.y = 0.01
			var hue: Color = dark if gold else leg.darkened(0.32)
			var joint: Color = cream if gold else leg.lightened(0.11)
			limb([hip, hip.lerp(knee, 0.52) + Vector3.UP * 0.038, knee], 0.034 * t, 0.027 * t, leg, 7)
			ball(knee, Vector3.ONE * 0.031 * t, hue, Basis(), 7)
			limb([knee, shin], 0.026 * t, 0.019 * t, hue if gold else leg, 7)
			ball(shin, Vector3.ONE * 0.021 * t, hue, Basis(), 6)
			limb([shin, foot], 0.019 * t, 0.009 * t, leg, 6)
			var end := Color(o.toes).srgb_to_linear() if o.has("toes") else hue
			limb([shin.lerp(foot, 0.673), foot], 0.015 * t, 0.012 * t, end, 6)
			ball(foot, Vector3.ONE * 0.012 * t, end, Basis(), 6)
			if gold or hunting or social or decoy:
				for f: float in [0.26, 0.71]:
					var p := hip.lerp(knee, f) + Vector3.UP * 0.021
					limb([p, p.lerp(knee, 0.24)], 0.036 * t, 0.033 * t, hue, 7)
				limb([shin, shin.lerp(foot, 0.22)], 0.021 * t, 0.019 * t, joint, 6)
			if gold and i != 2:
				var brush := Basis(Quaternion(Vector3.BACK, (shin - knee).normalized()))
				ball(knee.lerp(shin, 0.67), Vector3(0.048, 0.048, 0.122), dark, brush, 9)
			if hairy:
				for h in 20:
					var p := knee.lerp(hip if h % 2 else shin, h / 21.0)
					var dir := Vector3.UP * cos(h * 2.4) + d.cross(Vector3.UP) * sin(h * 2.4)
					limb([p, p + dir * 0.084 + d * 0.031], 0.007, 0.0007, leg.lightened(0.095), 3)
	_hinge()
	if o.has("web"): _web(o)

## A web stands under the spider's feet: spokes and a spiral, thin as they are.
func _web(o: Dictionary) -> void:
	var R: float = float(o.web) * 0.5
	var silk := Color(0.62, 0.46, 0.12) if o.has("gold") else Color(0.55, 0.55, 0.55)
	var n := 18
	var w := 0.010 * maxf(1.0, R / 5.0)
	if o.has("sheet"):
		# Use shared vertices for every crossing in the communal sheet.
		var previous := []
		var dice := RandomNumberGenerator.new(); dice.seed = 236
		for i in 17:
			var row := []
			for j in 17:
				var u := (i - 8 + dice.randf_range(-0.43, 0.43)) / 8.0
				var v := (j - 8 + dice.randf_range(-0.43, 0.43)) / 8.0
				var p := Vector3(v * sqrt(1 - 0.5 * u * u), 0, u * sqrt(1 - 0.5 * v * v)) * R
				p.y = -0.013 + 0.75 * (u * u + v * v)
				if i == 8 and j == 8: p = Vector3(0, -0.013, 0)
				row.append(p)
				if i > 0:
					limb([p, previous[j]], w, w, silk, 3)
					if j > 0 and dice.randf() < 0.48: limb([p, previous[j - 1]], w * 0.7, w * 0.7, silk, 3)
			limb(row, w, w, silk, 3)
			previous = row
			if i % 3 == 1:
				var place: Vector3 = row[2 + i * 3 % 13]
				ball(place + Vector3.UP * 0.094, Vector3(0.17, 0.144, 0.205), Color(0.259, 0.123, 0.05), Basis(), 7)
				ball(place + Vector3(0, 0.085, -0.214), Vector3(0.105, 0.085, 0.127), Color(0.115, 0.045, 0.018), Basis(), 7)
				for s: float in [-1.0, 1.0]:
					for k in 4:
						var hip := place + Vector3(s * 0.054, 0.092, -0.243 + k * 0.047)
						limb([hip, hip + Vector3(s * 0.227, 0.092, (k - 1.5) * 0.121), hip + Vector3(s * 0.412, -0.091, (k - 1.5) * 0.212)], 0.019, 0.009, Color(0.153, 0.067, 0.034), 3)
		return
	var rim := func(i: int) -> float: return R * (0.86 + 0.14 * sin(i * 2.7))
	for i in n:
		var d := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		limb([Vector3(0, -0.03, 0), d * float(rim.call(i)) + Vector3(0, -0.03, 0)], w, w, silk, 3)
	for ring in 13:
		var f := 0.14 + ring * 0.063
		for i in n:
			var a: Vector3 = Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * float(rim.call(i)) * f
			var b: Vector3 = Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n)) * float(rim.call((i + 1) % n)) * f
			limb([a + Vector3(0, -0.03, 0), b + Vector3(0, -0.03, 0)], w * 0.6, w * 0.6, silk, 3)
	if o.has("decoy"):
		# Scraps of leaves and prey remains form a larger false spider.
		var scrap := Color(0.134, 0.082, 0.041)
		for i in 7:
			var at := Vector3(0.067 * sin(i * 4.3), 0.033, 0.809 + i * 0.263)
			var size := Vector3(0.29, 0.124, 0.218) * (0.86 + 0.24 * sin(i * 1.9))
			ball(at, size, scrap.lightened(0.046 * (i % 3)), Basis(Vector3.UP, i * 1.53), 6)
		for s: float in [-1.0, 1.0]:
			for i in 4:
				var hip := Vector3(s * 0.068, 0.02, 1.071 + i * 0.141)
				var knee := hip + Vector3(s * (0.616 + 0.196 * sin(i * 2.1)), 0.012, (i - 1.5) * 0.439)
				var tip := knee + Vector3(s * 0.527, -0.04, (i - 1.31) * 0.379)
				limb([hip, knee, tip], 0.078, 0.013, scrap, 4)

func _scorpion(c: Array, _o: Dictionary) -> void:
	var back := [Vector3(0, 0.10, -0.36), Vector3(0.094, 0.10, -0.33), Vector3(0.106, 0.10, -0.19)]
	var paint := [c[0], c[0]]
	for i in 7:
		var w := 0.12 - 0.004 * (i - 2) * (i - 2)
		back.append(Vector3(w, 0.10, -0.176 + i * 0.061))
		back.append(Vector3(w + 0.009, 0.10, -0.132 + i * 0.061))
		paint.append(c[0]); paint.append(c[1])
	back.append(Vector3(0, 0.10, 0.28)); paint.append(c[0])
	_shell_bands(back, paint, 0.59)
	var tail := [Vector3(0, 0.10, 0.235), Vector3(0, 0.137, 0.38), Vector3(0, 0.252, 0.47), Vector3(0, 0.405, 0.47), Vector3(0, 0.52, 0.365), Vector3(0, 0.53, 0.195)]
	for i in 5:
		var a: Vector3 = tail[i]
		var b: Vector3 = tail[i + 1]
		ball(a, Vector3.ONE * 0.036, c[0], Basis(), 8)
		limb([a, a.lerp(b, 0.32), a.lerp(b, 0.83), b], 0.037, 0.031, c[1], 8)
		for s: float in [-1, 1]:
			var ridge := Vector3(s * 0.032, 0, 0)
			limb([a + ridge, a.lerp(b, 0.80) + ridge], 0.008, 0.005, c[2], 4)
	ball(tail[5], Vector3(0.040, 0.046, 0.063), c[0], Basis(Vector3.RIGHT, -0.4), 10)
	limb([tail[5], Vector3(0, 0.507, 0.132), Vector3(0, 0.457, 0.087), Vector3(0, 0.395, 0.08)], 0.027, 0.0004, Color("682f1a").srgb_to_linear(), 6)
	eyes(Vector3(0.017, 0.158, -0.26), 0.013, Color(0.002, 0.002, 0.002))
	for s: float in [-1, 1]:
		ball(Vector3(s * 0.032, 0.09, -0.354), Vector3(0.029, 0.023, 0.042), c[1], Basis(), 7)
		var wrist := Vector3(s * 0.245, 0.105, -0.616)
		limb([Vector3(s * 0.058, 0.09, -0.294), Vector3(s * 0.266, 0.127, -0.365), wrist], 0.035, 0.024, c[1], 7)
		ball(wrist, Vector3(0.048, 0.041, 0.091), c[0], Basis(Vector3.UP, s * 0.26), 10)
		for q: float in [-1, 1]:
			limb([wrist + Vector3(q * 0.019, 0, -0.042), wrist + Vector3(q * 0.043 - s * 0.024, 0, -0.135), wrist + Vector3(q * 0.007 - s * 0.078, 0.009, -0.211)], 0.019, 0.002, c[1])
	legs(c[2], 4, 0.07, 0.092, -0.25, -0.048, 0.27, 0.018)

func _whip(c: Array, _o: Dictionary) -> void:
	var pos := []; var sizes := []; var tones := []
	for i in 19:
		var t := i / 18.0
		var r := 0.21 * sqrt(t * (1.0 - t)) * (1.1 - t * 0.36) * (1.85 if i % 2 else 1.68)
		pos.append(Vector3(0, 0.124, -0.075 + t * 0.57))
		sizes.append(Vector2(r, r * 0.364))
		tones.append(c[i % 2])
	_segmented_back(pos, sizes, tones, 12)
	ball(Vector3(0, 0.126, -0.191), Vector3(0.264, 0.077, 0.216), c[0], Basis(), 14)
	eyes(Vector3(0.029, 0.176, -0.322), 0.022, Color(0.005, 0.005, 0.005))
	var light := (c[2] as Color).lightened(0.16)
	for s: float in [-1.0, 1.0]:
		var elbow := Vector3(s * 0.56, 0.184, -0.43)
		var hand := Vector3(s * 0.231, 0.126, -0.796)
		limb([Vector3(s * 0.131, 0.12, -0.296), elbow, hand, Vector3(s * 0.062, 0.098, -0.685)], 0.057, 0.017, c[0], 8)
		for i in 5:
			var p := elbow.lerp(hand, 0.25 + 0.173 * i)
			limb([p, p + Vector3(-s * 0.117, -0.001, 0.101)], 0.017, 0.001, c[1])
		limb([Vector3(s * 0.193, 0.143, -0.24), Vector3(s * 0.704, 0.33, -0.72), Vector3(s * 1.263, 0.25, -1.12), Vector3(s * 1.826, 0.176, -1.61), Vector3(s * 2.05, 0.044, -2.17)], 0.02, 0.004, c[2], 6)
		for i in 3:
			var a: float = [-0.29, 0.21, 0.783][i]
			var hip := Vector3(s * 0.18, 0.12, -0.234 + i * 0.08)
			var d := Vector3(s * cos(a), 0, sin(a))
			var knee := hip + d * 0.627 + Vector3.UP * 0.179
			var shin := hip + d * 1.09 - Vector3.UP * 0.061
			limb([hip, knee, shin, shin + d * 0.24 - Vector3.UP * 0.053], 0.037, 0.01, c[2], 6)
			ball(knee, Vector3.ONE * 0.037, c[1], Basis(), 6)
			for f: float in [0.41, 0.79]: limb([knee.lerp(shin, f), knee.lerp(shin, f + 0.098)], 0.028, 0.026, light, 6)

## Twenty walking pairs and one long, trailing pair. The poison claws are
## tucked under the head, separate from the first pair of walking legs.
func _centipede(c: Array, _o: Dictionary) -> void:
	var neck := Vector3(0, 0.033, -0.404)
	var joints := []
	for i in 21: joints.append(Vector3(0.034 * sin(i * 0.42), 0.033, -0.38 + i * 0.038))
	limb([neck] + joints, 0.017, 0.014, (c[0] as Color).darkened(0.36), 8)
	for i in 21:
		var at: Vector3 = joints[i]
		var turn := Basis(Vector3.UP, atan(0.376 * cos(i * 0.42)))
		var width := 0.039 - 0.009 * pow((i - 9.0) / 11.0, 2)
		ball(at, Vector3(width, 0.018, 0.023), c[0], turn, 8)
		ball(at + Vector3.UP * 0.009, Vector3(width * 0.95, 0.012, 0.019), c[1], turn, 8)
		for side: float in [-1.0, 1.0]:
			var hip := at + turn * Vector3(side * width * 0.72, -0.003, 0)
			if i == 20:
				var end := at + Vector3(side * 0.063, 0.008, 0.119)
				limb([hip, at + Vector3(side * 0.043, 0.004, 0.042), end, end + Vector3(side * 0.023, -0.026, 0.029)], 0.012, 0.002, c[2], 6)
				continue
			var lean := 0.014 + 0.016 * sin(0.95 * i)
			var knee := at + turn * Vector3(side * 0.065, 0.010, 0.003)
			var foot := at + turn * Vector3(side * 0.090, -0.031, lean)
			limb([hip, knee, foot, foot + turn * Vector3(side * 0.012, -0.002, 0.012)], 0.007, 0.0018, c[2], 4)
	ball(neck, Vector3(0.034, 0.021, 0.032), c[1], Basis(), 10)
	eyes(neck + Vector3(0.027, 0.008, -0.014), 0.005, Color("201709").srgb_to_linear())
	for side: float in [-1.0, 1.0]:
		limb([neck + Vector3(side * 0.014, 0.006, -0.020), neck + Vector3(side * 0.037, 0.022, -0.061), neck + Vector3(side * 0.079, 0.013, -0.11), neck + Vector3(side * 0.105, 0.004, -0.142)], 0.007, 0.002, c[2], 5)
		limb([neck + Vector3(side * 0.023, -0.009, 0.013), neck + Vector3(side * 0.037, -0.013, -0.023), neck + Vector3(side * 0.006, -0.013, -0.044)], 0.011, 0.002, c[0], 6)

func _worm(c: Array, o: Dictionary) -> void:
	var r: float = o.thin
	var pos := []; var sizes := []; var tones := []
	var count: int = o.rings
	for i in count + 1:
		var t := float(i) / count
		var tip := minf(t, 1.0 - t)
		var band: bool = i >= o.belt and i < o.belt + o.span
		var fat := r * (1.20 if band else 0.96 + 0.04 * (i % 2))
		fat *= sqrt(clampf(tip * 14, 0, 1))
		pos.append(Vector3(0.087 * sin(t * float(o.wave)) * smoothstep(0, 0.25, t), maxf(fat, r * 0.82), t - 0.5))
		sizes.append(Vector2(fat, fat))
		tones.append(c[1] if band else (c[0] as Color).lerp(c[2], 0.27 * (i % 2) + 0.25 * t))
	_segmented_back(pos, sizes, tones)

# Weld successive elliptical cross sections, including bends. The end radii
# are zero to close the body at both poles without a separate cap.
func _segmented_back(pos: Array, sizes: Array, tones: Array, sides := 8) -> void:
	var last := []
	for i in pos.size():
		var center: Vector3 = pos[i]
		var along: Vector3 = pos[mini(i + 1, pos.size() - 1)] - pos[maxi(i - 1, 0)]
		var side := Vector3.UP.cross(along).normalized()
		var up := along.normalized().cross(side)
		var size: Vector2 = sizes[i]
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var dir := side * cos(a) * size.x + up * sin(a) * size.y
			var normal := (side * cos(a) * size.y + up * sin(a) * size.x).normalized()
			if i == 0 or i == pos.size() - 1: normal = along.normalized() * (-1 if i == 0 else 1)
			ring.append([center + dir, normal])
		if i > 0:
			st.set_color((tones[i - 1] as Color).linear_to_srgb())
			for j in sides:
				var k := (j + 1) % sides
				var quad := [last[j], ring[j], last[k], ring[k]]
				for h: int in ([2, 1, 3] if i == 1 else [0, 1, 2] if i == pos.size() - 1 else [0, 1, 2, 2, 1, 3]):
					st.set_normal(quad[h][1]); st.add_vertex(quad[h][0])
		last = ring

func _snail(c: Array, o: Dictionary) -> void:
	var disc := o.has("disc")
	var land := o.has("lip")
	var foot: Color = c[2]
	var width := 0.115 if disc else 0.16
	ball(Vector3(0, 0.057, -0.02), Vector3(width, 0.058, 0.50), foot.lightened(0.08), Basis(), 16)
	ball(Vector3(0, 0.114, -0.098), Vector3(width * 0.91, 0.092, 0.355), foot, Basis(), 14)
	ball(Vector3(0, 0.128, -0.398), Vector3(0.112, 0.096, 0.141), foot, Basis(Vector3.RIGHT, 0.22), 12)
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * 0.064, 0.184, -0.451)
		var tip := Vector3(s * 0.143, 0.358 if land else 0.27, -0.581 if land else -0.653)
		limb([base, base.lerp(tip, 0.53) + Vector3(s * 0.012, 0.027, 0), tip], 0.022, 0.012 if land else 0.003, foot, 7)
		# Pulmonate land snails carry eyes on the tips, pond snails at the base.
		var eye := tip if land else base + Vector3(s * 0.018, 0, -0.007)
		ball(eye, Vector3.ONE * 0.023, foot, Basis(), 8)
		ball(eye + Vector3(s * 0.008, 0.007, -0.017), Vector3.ONE * 0.012, Color(0.008, 0.006, 0.005), Basis(), 7)
		if not disc:
			limb([Vector3(s * 0.057, 0.105, -0.49), Vector3(s * 0.127, 0.095, -0.576)], 0.017, 0.005, foot)
	if o.has("bands"):
		limb([Vector3(-0.10, 0.12, -0.21), Vector3(-0.205, 0.169, -0.289), Vector3(-0.251, 0.355, -0.315)], 0.052, 0.032, foot, 9)

	# Wind from the aperture towards the apex. Each turn meets its neighbour.
	var axis := Basis(Vector3.RIGHT, 0.96 if land else 0.52)
	var last := []
	var n := 16
	var steps := 112
	for i in steps + 1:
		var t := i / 28.0
		var a := TAU * t
		var g := exp(-t * 0.83) if disc else exp(-maxf(0.0, t - 0.68) * (0.74 if land else 0.96))
		var out := Vector3(0, -cos(a), sin(a)) if disc else axis * Vector3(cos(a), 0, sin(a))
		var up := Vector3.RIGHT if disc else axis.y
		var mid := Vector3(0, 0.343, 0.036) + out * (0.233 * g)
		if not disc:
			var climb := 0.093 * minf(t, 0.68) + (0.557 if land else 0.402) * (1.0 - g)
			mid = Vector3(0, 0.345, 0.055) + out * ((0.118 if land else 0.143) * g) + up * (climb - 0.091)
		var radius := (0.10 if disc else 0.177 if land else 0.197) * g
		if land and i < 2: radius *= 1.06
		var aspect := 1.15 if disc else 1.32 if land else 1.0
		var ring := []
		for j in n:
			var b := TAU * j / n
			var pos := mid + radius * (out * cos(b) + up * sin(b) * aspect)
			var normal := (out * cos(b) + up * sin(b) / aspect).normalized()
			ring.append([pos, normal])
		if i == 0:
			# The mantle covers the shell opening and joins the foot.
			ball(mid, Vector3(radius * 1.023, radius * aspect * 1.027, radius * (1.11 if disc else 0.467)), foot, Basis(Vector3.BACK, PI / 2) if disc else axis, 14)
		else:
			for j in n:
				var col: Color = c[0]
				if o.has("bands") and j in [1, 3, 13, 14]: col = c[1]
				if i % 4 == 0 or land and i % 7 == 0: col = col.lerp(c[1], 0.34)
				if land and i < 3: col = Color("e68d85").srgb_to_linear()
				st.set_color(col.linear_to_srgb())
				var k := (j + 1) % n
				for q: Array in [last[j], ring[j], last[k], last[k], ring[j], ring[k]]:
					st.set_normal(q[1]); st.add_vertex(q[0])
		last = ring
		if i == steps: ball(mid, Vector3.ONE * radius * 1.35, c[0], Basis(), 6)

func _crab(c: Array, o: Dictionary) -> void:
	var red := o.has("teeth")
	var width := 0.43 if red else 0.48
	var belly: Color = c[1].lerp(Color(0.65, 0.49, 0.27), 0.52)
	var body := [Vector3(0, 0.25, -0.38), Vector3(0.245, 0.24, -0.349), Vector3(0.356, 0.245, -0.265), Vector3(width, 0.255, -0.11), Vector3(width * 0.98, 0.24, 0.09), Vector3(0.34, 0.218, 0.27), Vector3(0.215, 0.21, 0.34), Vector3(0, 0.20, 0.37)]
	_shell_bands(body, [c[1], c[0], c[0], c[0], c[0], c[0], c[2]], 0.42 if red else 0.32, 16)
	ball(Vector3(0, 0.17, 0), Vector3(0.36, 0.102, 0.32), belly, Basis(), 12)
	for s: float in [-1, 1]:
		var socket := Vector3(s * 0.215, 0.28, -0.306)
		var eye := Vector3(s * 0.237, 0.344, -0.366)
		limb([socket, eye], 0.045, 0.031, c[1], 7)
		ball(eye, Vector3.ONE * 0.036, Color(0.006, 0.003, 0.002), Basis(), 8)
		ball(Vector3(s * 0.067, 0.206, -0.332), Vector3(0.067, 0.062, 0.034), c[1], Basis(), 8)
		for i in (7 if red else 10):
			var t := i / (6.0 if red else 9.0)
			var edge := Vector3(s * (width - 0.024 - 0.068 * pow(1.0 - t, 3)), 0.255, -0.247 + t * 0.29)
			limb([edge, edge + Vector3(s * (0.067 if red else 0.039), 0.016, -0.036)], 0.025 if red else 0.016, 0.001, c[1], 5)
		for i in 4:
			var t := i / 3.0
			var hip := Vector3(s * 0.298, 0.215, -0.133 + 0.315 * t)
			var knee := Vector3(s * (0.581 + 0.10 * sin(PI * t)), 0.317, -0.22 + 0.624 * t)
			var heel := Vector3(s * (0.78 - t * 0.09), 0.129, -0.285 + 0.86 * t)
			var toe := heel + Vector3(s * 0.081, -0.129, -0.081 + 0.225 * t)
			limb([hip, knee, heel], 0.058, 0.031, c[2], 7)
			ball(knee, Vector3.ONE * 0.046, c[1], Basis(), 6)
			ball(heel, Vector3.ONE * 0.031, c[1], Basis(), 6)
			limb([heel, toe], 0.030, 0.002, c[1])
		var big := 1.16 if s > 0 else 0.87
		var palm := Vector3(s * 0.375, 0.202, -0.577)
		limb([Vector3(s * 0.261, 0.21, -0.192), Vector3(s * 0.59, 0.246, -0.325), Vector3(s * 0.527, 0.20, -0.508), palm], 0.065 * big, 0.078 * big, c[1], 8)
		ball(palm, Vector3(0.104, 0.117, 0.175) * big, c[1], Basis(Vector3.UP, s * 0.94), 12)
		for q: float in [-1, 1]:
			var bend := palm + Vector3(-s * 0.199, q * 0.085, -0.109) * big
			var end := palm + Vector3(-s * 0.289, q * 0.02, -0.141) * big
			limb([palm + Vector3(-s * 0.060, q * 0.038, -0.055), bend, end], 0.054 * big, 0.006, c[1].lerp(belly, 0.42 if q < 0 else 0.13), 7)

func _shell_bands(profile: Array, colours: Array, height := 1.0, sides := 12) -> void:
	var last := []
	for i in profile.size():
		var p: Vector3 = profile[i]
		var slope: Vector3 = profile[mini(i + 1, profile.size() - 1)] - profile[maxi(0, i - 1)]
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var v := Vector3(cos(a), sin(a) * height, 0)
			var norm := Vector3(cos(a), sin(a) / height, -(slope.x + slope.y * sin(a) / height) / slope.z).normalized()
			if p.x == 0.0: norm = Vector3.FORWARD if i == 0 else Vector3.BACK
			ring.append([Vector3(0, p.y, p.z) + v * p.x, norm])
		if i > 0:
			st.set_color((colours[i - 1] as Color).linear_to_srgb())
			for j in sides:
				var k := (j + 1) % sides
				var quad := [last[j], ring[j], ring[k], last[k]]
				for t: int in ([0, 1, 2] if i == 1 else [0, 1, 3] if p.x == 0.0 else [0, 1, 2, 0, 2, 3]):
					st.set_normal(quad[t][1]); st.add_vertex(quad[t][0])
		last = ring

func _prawn(c: Array, o: Dictionary) -> void:
	var main: Color = c[0]
	var seam: Color = main.lerp(c[1], 0.90 if o.has("stripes") else 0.65)
	if o.has("clear"): main.a = 0.36; seam.a = 0.53
	var f: float = o.get("fat", 1.0)
	var shell := [Vector3(0, 0.17, -0.40), Vector3(0.06, 0.18, -0.355), Vector3(0.081, 0.18, -0.25), Vector3(0.08, 0.18, -0.12)]
	var paint := [main, main, main]
	var joints := []
	for i in 7:
		var t := i / 6.0
		var p := Vector3(0.076 - 0.046 * t * t, 0.18 + 0.036 * sin(PI * t) - 0.07 * t * t, -0.08 + 0.45 * t)
		joints.append(p)
		shell.append(p); shell.append(p + Vector3(0.003, 0, 0.010))
		paint.append(main); paint.append(seam)
	shell.append(Vector3(0, 0.10, 0.41)); paint.append(main)
	for i in shell.size(): shell[i].x *= f
	_shell_bands(shell, paint, 1.12 / f)
	if o.has("clear"):
		ball(Vector3(0, 0.17, -0.18), Vector3(0.028, 0.03, 0.07), c[1], Basis(), 8)
		limb([Vector3(0, 0.17, -0.15), Vector3(0, 0.20, 0.10), Vector3(0, 0.11, 0.37)], 0.011, 0.003, c[1], 5)
	var fan := Vector3(0, 0.11, 0.37)
	for i in range(-2, 3):
		var end := fan + Vector3(i * 0.052, -0.048 + absf(i) * 0.008, 0.17 - i * i * 0.012)
		ball(fan.lerp(end, 0.5), Vector3(0.030, 0.009, fan.distance_to(end) * 0.53), main, Basis.looking_at(fan - end), 8)
		limb([fan, end], 0.009, 0.002, seam, 4)
	var beak: float = o.beak
	var tip := Vector3(0, 0.23 + 0.23 * beak, -0.38 - beak)
	var base := Vector3(0, 0.224, -0.33)
	limb([Vector3(0, 0.22, -0.23), base, tip], 0.025, 0.002, c[0], 6)
	for i in 7:
		var p := base.lerp(tip, i * 0.12)
		limb([p, p + Vector3(0, 0.034 - 0.003 * i, -0.012)], 0.009, 0.0005, seam, 4)
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.025, 0.19, -0.35), Vector3(s * 0.057, 0.212, -0.41)], 0.017, 0.012, c[0])
		ball(Vector3(s * 0.058, 0.214, -0.415), Vector3.ONE * 0.023, Color(0.009, 0.006, 0.004), Basis(), 8)
		var nose := Vector3(s * 0.025, 0.17, -0.36)
		limb([nose, Vector3(s * 0.09, 0.20, -0.54), Vector3(s * 0.22, 0.26, -0.64), Vector3(s * 0.37, 0.26, -0.57), Vector3(s * 0.48, 0.16, -0.30), Vector3(s * 0.50, 0.08, 0.11)], 0.006, 0.0015, c[2], 4)
		limb([nose, Vector3(s * 0.05, 0.16, -0.52), Vector3(s * 0.16, 0.23, -0.86)], 0.006, 0.001, c[2], 4)
		var reach: float = o.claw * (0.43 if o.has("one") and s < 0 else 1.0)
		var r := (0.009 + reach * 0.018) * f
		var palm := Vector3(s * (0.12 + reach * 0.06), 0.105, -0.26 - reach * 0.74)
		limb([Vector3(s * 0.03, 0.13, -0.26), Vector3(s * 0.14, 0.085, -0.30 - reach * 0.20), Vector3(s * 0.23, 0.16, -0.26 - reach * 0.42), palm], r * 0.7, r, c[2], 6)
		ball(palm, Vector3(r * 1.55, r * 1.26, reach * 0.108), c[2], Basis(), 8)
		for q: float in [-1, 1]:
			limb([palm, palm + Vector3(q * r * 1.32, 0, -reach * 0.14), palm + Vector3(q * r * 0.4, 0, -reach * 0.26)], r * 0.8, 0.001, seam, 5)
		limb([Vector3(0, 0.13, -0.30), Vector3(s * 0.06, 0.06, -0.38), Vector3(s * 0.05, 0.02, -0.49)], 0.010, 0.002, c[2])
		for i in 5:
			var v: Vector3 = joints[i]
			var root := Vector3(s * v.x * 0.48 * f, v.y - 0.45 * v.x, v.z + 0.025)
			limb([root, root + Vector3(s * 0.02, -0.068, 0.01), root + Vector3(s * 0.005, -0.105, 0.063)], 0.017, 0.002, c[2])
	legs(c[2], 3, 0.04, 0.125, -0.21, -0.09, 0.15, 0.010)

func _waterbug(c: Array, _o: Dictionary) -> void:
	ball(Vector3(0, 0.113, 0.106), Vector3(0.216, 0.076, 0.384), c[1], Basis(), 18)
	ball(Vector3(0, 0.131, -0.227), Vector3(0.177, 0.083, 0.145), c[2], Basis(), 14)
	ball(Vector3(0, 0.115, -0.368), Vector3(0.098, 0.061, 0.086), c[0], Basis(), 12)
	eyes(Vector3(0.081, 0.135, -0.387), 0.039, Color(0.016, 0.012, 0.006))
	limb([Vector3(0, 0.088, -0.426), Vector3(0, 0.029, -0.36), Vector3(0, 0.028, -0.29)], 0.022, 0.004, c[1], 6)
	var edge := (c[2] as Color).lightened(0.119)
	for s: float in [-1.0, 1.0]:
		var wing := Vector3(s * 0.069, 0.149 + 0.004 * s, 0.097)
		ball(wing, Vector3(0.122, 0.054, 0.335), c[0], Basis(Vector3.UP, -s * 0.131), 16)
		limb([Vector3(s * 0.138, 0.18, -0.165), Vector3(s * 0.104, 0.201, -0.064), Vector3(0, 0.195, 0.09), Vector3(-s * 0.067, 0.191, 0.278), Vector3(-s * 0.056, 0.168, 0.41)], 0.008, 0.003, c[1])
		for j in 6:
			var a := -0.491 + j * 0.29
			ball(Vector3(s * 0.208 * cos(a), 0.121, 0.106 + 0.372 * sin(a)), Vector3(0.015, 0.015, 0.022), edge, Basis(), 6)
		var knee := Vector3(s * 0.257, 0.115, -0.469)
		var claw := Vector3(s * 0.116, 0.052, -0.588)
		limb([Vector3(s * 0.088, 0.097, -0.237), knee, claw, Vector3(s * 0.073, 0.052, -0.475)], 0.05, 0.006, c[2], 8)
		ball(knee, Vector3.ONE * 0.04, c[0], Basis(), 8)
		ball(Vector3(s * 0.194, 0.109, -0.382), Vector3(0.063, 0.063, 0.14), c[0], Basis(Vector3.UP, -s * 0.587), 12)
		for i in 2:
			var joint := Vector3(s * (0.347 + 0.061 * i), 0.057, 0.012 + i * 0.195)
			var foot := Vector3(s * (0.428 - 0.114 * i), 0.016, 0.211 + i * 0.314)
			limb([Vector3(s * 0.115, 0.082, -0.069 + i * 0.17), joint, foot], 0.029, 0.011, c[2], 6)
			ball(joint.lerp(foot, 0.62), Vector3(0.033, 0.016, 0.113 + 0.052 * i), c[0], Basis(Vector3.UP, s * (0.396 - 0.681 * i)), 10)
		limb([Vector3(s * 0.019, 0.105, 0.449), Vector3(s * 0.012, 0.115, 0.563)], 0.016, 0.006, c[1])

func _damselfly(c: Array, _o: Dictionary) -> void:
	ball(Vector3(0, 0.119, -0.378), Vector3(0.034, 0.046, 0.081), c[0])
	ball(Vector3(0, 0.132, -0.465), Vector3(0.044, 0.022, 0.022), c[0], Basis(), 8)
	eyes(Vector3(0.036, 0.14, -0.468), 0.023, Color(0.043, 0.085, 0.108))
	var shell := [Vector3(0, 0.115, -0.342)]
	var paint := []
	for i in 10:
		var p := Vector3(0.014 - i * 0.00059, 0.117 + 0.017 * sin(i * 0.38), -0.308 + i * 0.089)
		shell.append(p); shell.append(p + Vector3(0, 0, 0.007))
		paint.append(c[0]); paint.append(c[1])
	shell.append(Vector3(0, 0.11, 0.525)); paint.append(c[0])
	_shell_bands(shell, paint, 1.0, 7)
	for s: float in [-1, 1]:
		limb([Vector3(s * 0.022, 0.142, -0.418), Vector3(s * 0.035, 0.133, -0.383), Vector3(s * 0.023, 0.108, -0.328)], 0.009, 0.005, c[1])
		for w: float in [-1, 1]:
			_veined_wing(Vector3(s * 0.012, 0.151, -0.37 + w * 0.019), Vector3(s * 0.554, 0.102 + w * 0.047, 0.054 + w * 0.126), Vector3(0, -0.025, 0.084), c[2], Color(0.35, 0.39, 0.394), Color(0.83, 0.85, 0.81))
		limb([Vector3(0, 0.113, 0.498), Vector3(s * 0.012, 0.105, 0.523), Vector3(s * 0.004, 0.104, 0.538)], 0.006, 0.002, c[0], 4)
	legs(c[2], 3, 0.012, 0.097, -0.423, -0.352, 0.071, 0.005)

func _whirligig(c: Array, _o: Dictionary) -> void:
	var shell: Color = c[0]
	ball(Vector3(0, 0.103, 0.092), Vector3(0.268, 0.167, 0.402), shell, Basis(), 18)
	ball(Vector3(0, 0.115, -0.203), Vector3(0.239, 0.149, 0.173), shell.lightened(0.014), Basis(), 16)
	ball(Vector3(0, 0.11, -0.355), Vector3(0.176, 0.112, 0.145), shell, Basis(), 12)
	for y: float in [0.171, 0.054]: eyes(Vector3(0.132, y, -0.387), 0.054, Color(0.013, 0.011, 0.008))
	for s: float in [-1.0, 1.0]:
		var rim := []
		for i in 12:
			var a := -0.644 + 0.188 * i
			rim.append(Vector3(s * 0.25 * cos(a), 0.159, 0.092 + 0.376 * sin(a)))
		limb(rim, 0.014, 0.006, c[1], 6)
		limb([Vector3(s * 0.112, 0.074, -0.274), Vector3(s * 0.271, 0.046, -0.468), Vector3(s * 0.224, 0.022, -0.604)], 0.029, 0.011, c[2], 7)
		for z: float in [0.007, 0.18]:
			limb([Vector3(s * 0.146, 0.05, z), Vector3(s * 0.326, 0.04, z + 0.046)], 0.031, 0.027, c[2], 6)
			ball(Vector3(s * 0.364, 0.038, z + 0.093), Vector3(0.117, 0.024, 0.063), c[2], Basis(Vector3.UP, -s * 0.63), 10)
	var seam := []
	for i in 10:
		var a := -0.506 + 0.212 * i
		seam.append(Vector3(0, 0.103 + 0.167 * cos(a), 0.092 + 0.402 * sin(a)))
	limb(seam, 0.008, 0.003, Color(0.001, 0.001, 0.001))

func _strider(c: Array, _o: Dictionary) -> void:
	ball(Vector3(0, 0.16, 0.136), Vector3(0.113, 0.093, 0.349), c[0], Basis(), 12)
	ball(Vector3(0, 0.176, -0.122), Vector3(0.148, 0.103, 0.203), c[0], Basis(), 12)
	ball(Vector3(0, 0.174, -0.36), Vector3(0.111, 0.076, 0.112), c[0])
	eyes(Vector3(0.088, 0.193, -0.388), 0.048, Color(0.077, 0.024, 0.012))
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.048, 0.188, -0.432), Vector3(s * 0.213, 0.27, -0.643), Vector3(s * 0.358, 0.186, -0.721)], 0.02, 0.006, c[2])
		limb([Vector3(s * 0.064, 0.14, -0.256), Vector3(s * 0.214, 0.166, -0.434), Vector3(s * 0.127, 0.012, -0.592)], 0.027, 0.011, c[2])
		limb([Vector3(s * 0.061, 0.251, -0.219), Vector3(s * 0.086, 0.261, -0.122), Vector3(s * 0.065, 0.241, 0.036), Vector3(s * 0.043, 0.231, 0.316)], 0.023, 0.007, c[1], 6)
		for i in 2:
			var hip := Vector3(s * 0.085, 0.158, -0.012 + i * 0.124)
			var knee := Vector3(s * 0.701, 0.263, -0.277 + i * 0.857)
			var ankle := Vector3(s * (1.157 - 0.286 * i), 0.023, -0.715 + i * 1.801)
			var foot := ankle + Vector3(s * (0.242 - i * 0.236), -0.018, -0.128 + i * 0.386)
			limb([hip, knee, ankle, foot], 0.025, 0.007, c[2], 6)
			limb([hip, hip.lerp(knee, 0.213)], 0.027, 0.024, c[1], 6)
			ball(knee, Vector3.ONE * 0.028, c[0], Basis(), 6)

func _mayfly(c: Array, _o: Dictionary) -> void:
	var ochre := Color("9b7342").srgb_to_linear()
	ball(Vector3(0, 0.22, -0.252), Vector3(0.069, 0.083, 0.143), c[0])
	var shell := [Vector3(0, 0.215, -0.214)]
	var paint := []
	for i in 9:
		var p := Vector3(0.052 - 0.004 * i, 0.216 + i * i * 0.00156, -0.154 + 0.073 * i)
		shell.append(p); shell.append(p + Vector3(0, 0.002, 0.012))
		paint.append(c[1]); paint.append(ochre)
	shell.append(Vector3(0, 0.346, 0.454)); paint.append(c[0])
	_shell_bands(shell, paint, 1.0, 8)
	ball(Vector3(0, 0.22, -0.404), Vector3(0.057, 0.052, 0.054), ochre, Basis(), 10)
	eyes(Vector3(0.043, 0.246, -0.421), 0.034, Color(0.035, 0.018, 0.009))
	for s: float in [-1, 1]:
		limb([Vector3(s * 0.009, 0.316, 0.42), Vector3(s * 0.11, 0.407, 0.83), Vector3(s * 0.31, 0.456, 1.43)], 0.009, 0.001, c[2], 4)
		limb([Vector3(s * 0.024, 0.20, -0.34), Vector3(s * 0.079, 0.159, -0.491), Vector3(s * 0.11, 0.181, -0.721), Vector3(s * 0.15, 0.207, -0.806)], 0.009, 0.003, ochre)
		_veined_wing(Vector3(s * 0.026, 0.275, -0.284), Vector3(s * 0.277, 0.717, 0.175), Vector3(0, -0.049, 0.355), ochre, Color(0.6, 0.56, 0.45), c[1])
		_veined_wing(Vector3(s * 0.024, 0.271, -0.23), Vector3(s * 0.181, 0.236, 0.198), Vector3(0, -0.035, 0.189), ochre, Color(0.5, 0.46, 0.37), c[0])
	legs(c[2], 2, 0.025, 0.176, -0.293, -0.192, 0.16, 0.010, ochre, 1.08)

func _waterflea(c: Array, o: Dictionary) -> void:
	var net := o.has("net")
	var trunk := o.has("trunk")
	var shell: Color = c[0]; shell.a = 0.35
	var rim: Color = c[0]; rim.a = 0.72
	var body := Vector3(0, 0.451, 0.072)
	var radii := Vector3(0.169, 0.315, 0.403)
	if net: radii = Vector3(0.205, 0.366, 0.371)
	if trunk: radii = Vector3(0.236, 0.36, 0.382)
	ball(body, radii, shell, Basis(), 20)
	var head := Vector3(0, 0.579, -0.253)
	var dome := Vector3(0.141, 0.171, 0.163)
	if not (net or trunk): dome = Vector3(0.138, 0.152, 0.255)
	ball(head, dome, shell, Basis(Vector3.RIGHT, 0.33), 16)
	ball(Vector3(0, 0.613, -0.341), Vector3.ONE * (0.073 if net else 0.054), Color(0.009, 0.006, 0.005), Basis(), 12)
	ball(Vector3(0, 0.661, 0.019), Vector3(0.032, 0.04, 0.068), c[1], Basis(), 9)
	# Gut under the brood pouch, feeding limbs inside the two valves.
	limb([Vector3(0, 0.521, -0.263), Vector3(0, 0.543, -0.154), Vector3(0, 0.511, -0.059), Vector3(0, 0.485, 0.153), Vector3(0, 0.415, 0.284), Vector3(0, 0.294, 0.252), Vector3(0, 0.268, 0.159)], 0.031, 0.02, c[2], 7)
	for i in 3:
		var at := Vector3(0.042 * sin(i * 3.9), 0.617 - i * 0.026, 0.141 + 0.078 * i)
		ball(at, Vector3.ONE * 0.055, (c[2] as Color).lightened(0.19), Basis(), 9)
	if not net:
		var end := Vector3(0, 0.241, 0.487) if trunk else Vector3(0, 0.324, 0.712)
		limb([body + Vector3(0, -0.111, 0.305), end], 0.032, 0.002, rim, 7)
	for s: float in [-1.0, 1.0]:
		if net:
			# Follow the curved valves on both sides.
			for i in 5:
				var line := []
				var a := -0.858 + i * 0.423
				for j in 11:
					var b := -1.571 + j * 0.3142
					line.append(body + radii * Vector3(s * cos(a) * cos(b), sin(a), cos(a) * sin(b)))
				limb(line, 0.004, 0.003, rim, 4)
			for i in 5:
				var cross_line := []
				var b := -1.1 + i * 0.55
				for j in 9:
					var a := -0.858 + j * 0.2115
					cross_line.append(body + radii * Vector3(s * cos(a) * cos(b), sin(a), cos(a) * sin(b)))
				limb(cross_line, 0.003, 0.003, rim, 4)
		if trunk or net:
			var tip := Vector3(s * 0.055, 0.135, -0.314) if trunk else Vector3(s * 0.119, 0.289, -0.371)
			limb([Vector3(s * 0.043, 0.505, -0.358), Vector3(s * 0.062, 0.411, -0.443), Vector3(s * 0.066, 0.288 if trunk else 0.359, -0.412), tip], 0.032 if trunk else 0.014, 0.006, rim, 6)
		for j in 5:
			var p := Vector3(s * 0.027, 0.513 - j * 0.008, -0.162 + 0.062 * j)
			limb([p, p + Vector3(s * 0.033, -0.082, 0.01), p + Vector3(s * 0.022, -0.141, 0.075)], 0.021, 0.006, rim, 6)
		var joint := Vector3(s * 0.275, 0.837 if not trunk else 0.719, -0.219)
		limb([Vector3(s * 0.063, 0.589, -0.205), joint], 0.033, 0.019, c[0], 7)
		for branch in 2:
			var tip := joint + Vector3(s * 0.157, 0.124 - branch * 0.178, -0.037 + branch * 0.221)
			limb([joint, tip], 0.017, 0.009, c[0], 6)
			for j in 3:
				var start := joint.lerp(tip, 1.0 - j * 0.207)
				var offset := Vector3(s * 0.213, 0.136 - j * 0.056 - 0.17 * branch, 0.034 + 0.091 * j)
				limb([start, start + offset * (0.59 if trunk else 1.0)], 0.008, 0.001, c[0], 4)

func _copepod(c: Array, _o: Dictionary) -> void:
	var body := c[0] as Color; body.a = 0.49
	var seam := c[2] as Color; seam.a = 0.79
	var profile := [Vector3(0, 0.25, -0.47), Vector3(0.098, 0.25, -0.40), Vector3(0.143, 0.25, -0.22)]
	var paint := [body, body]
	for i in 6:
		var p := Vector3(0.134 - 0.017 * i, 0.25, -0.118 + 0.078 * i)
		profile.append(p); profile.append(p + Vector3(-0.006, 0, 0.015))
		paint.append(body); paint.append(seam)
	profile.append(Vector3(0, 0.25, 0.335)); paint.append(body)
	_shell_bands(profile, paint, 0.86)
	limb([Vector3(0, 0.25, 0.25), Vector3(0, 0.25, 0.44)], 0.035, 0.022, seam, 6)
	ball(Vector3(0, 0.292, -0.426), Vector3.ONE * 0.027, Color(0.52, 0.012, 0.006), Basis(), 8)
	ball(Vector3(0, 0.25, -0.062), Vector3(0.044, 0.044, 0.178), c[1], Basis(), 10)
	for s: float in [-1, 1]:
		var antenna := []
		for i in 11:
			var t := i * 0.1
			var at := Vector3(s * (0.062 + 0.734 * t), 0.26 + 0.065 * sin(t * PI), -0.388 - t * 0.22 + 0.546 * t * t)
			antenna.append(at)
			if i > 0: limb([at, at + Vector3(s * 0.055, 0.021, -0.089)], 0.004, 0.001, c[2], 3)
		limb(antenna, 0.017, 0.005, c[2])
		var fork := Vector3(s * 0.036, 0.25, 0.503)
		limb([Vector3(0, 0.25, 0.419), fork], 0.019, 0.013, seam)
		for i in 4: limb([fork, fork + Vector3(s * i * 0.041, 0.011, 0.22 - i * 0.033)], 0.007, 0.0015, c[2], 4)
		for i in 5:
			var root := Vector3(s * (0.061 - i * 0.007), 0.216, -0.159 + 0.075 * i)
			var bend := root + Vector3(s * 0.07, -0.106, 0.034)
			for j in 2: limb([root, bend + Vector3(s * 0.017 * j, 0, 0), bend + Vector3(s * 0.065 * j, -0.053, 0.104)], 0.013 if j == 0 else 0.009, 0.002, c[2], 4)

func _rotifer(c: Array, _o: Dictionary) -> void:
	var shell := c[0] as Color; shell.a = 0.38
	var rim := c[2] as Color; rim.a = 0.63
	_shell_bands([Vector3(0, 0.45, -0.336), Vector3(0.182, 0.45, -0.298), Vector3(0.192, 0.45, -0.28), Vector3(0.238, 0.45, -0.112), Vector3(0.262, 0.45, 0.042), Vector3(0.224, 0.443, 0.19), Vector3(0.115, 0.433, 0.27), Vector3(0, 0.412, 0.314)], [shell, rim, shell, shell, shell, shell, rim], 0.82, 16)
	ball(Vector3(0, 0.45, -0.155), Vector3(0.078, 0.07, 0.095), c[1], Basis(), 10)
	ball(Vector3(0, 0.445, 0.049), Vector3(0.113, 0.106, 0.145), c[2], Basis(), 10)
	ball(Vector3(0, 0.545, -0.222), Vector3.ONE * 0.024, Color(0.5, 0.02, 0.01), Basis(), 8)
	var foot := Vector3(0, 0.285, 0.555)
	limb([Vector3(0, 0.40, 0.245), Vector3(0.028, 0.338, 0.42), foot], 0.053, 0.022, rim, 8)
	for s: float in [-1, 1]:
		limb([foot, foot + Vector3(s * 0.041, -0.036, 0.096)], 0.014, 0.001, c[0])
		ball(Vector3(s * 0.09, 0.45, -0.302), Vector3(0.09, 0.086, 0.087), rim, Basis(), 10)
		for i in 3:
			var a := 0.192 + i * 0.526
			var at := Vector3(s * 0.163 * sin(a), 0.45 + 0.136 * cos(a), -0.291)
			limb([at, at + Vector3(s * 0.043, 0.044, -0.128 + 0.02 * i)], 0.026, 0.001, c[0], 5)
		for i in 20:
			var a := TAU * i / 20
			var at := Vector3(s * 0.09 + cos(a) * 0.069, 0.45 + sin(a) * 0.069, -0.343)
			limb([at, at + Vector3(cos(a) * 0.025, sin(a) * 0.025, -0.043), at + Vector3(cos(a + 0.44) * 0.052, sin(a + 0.44) * 0.052, -0.085)], 0.007, 0.001, c[2], 4)

func _threads(c: Array, _o: Dictionary) -> void:
	# A mat of bent filaments. Show the spiral chloroplast on the closest
	# few in relief, with paler transverse walls between neighbouring cells.
	for i in 14:
		var a := 2.4 * i
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var pts := []; var spiral := []
		var r := 0.026 if i < 6 else 0.014
		var height := 0.717 + 0.146 * cos(1.47 * i)
		for j in 49:
			var t := j / 48.0
			var p := d * (0.079 + 0.24 * t + 0.094 * sin(t * 6 + a)) + Vector3.UP * (height * t) + side * (0.183 * sin(t * 4.31 + a * 1.63))
			if j % 4 == 0: pts.append(p)
			if i < 6:
				var angle := t * 6 * TAU
				spiral.append(p + r * (d * cos(angle) + side * sin(angle)))
		limb(pts, r, r, c[0] if i < 6 else c[2], 7 if i < 6 else 4)
		if i < 6:
			limb(spiral, 0.009, 0.009, c[1], 4)
			for j: int in [3, 6, 9]:
				limb([pts[j], (pts[j] as Vector3).lerp(pts[j + 1], 0.078)], 0.029, 0.029, c[2], 7)

func _scum(c: Array, _o: Dictionary) -> void:
	# A floating patch seen at game scale, with beaded filaments along its surface.
	for i in 12:
		var a := i * 2.4
		var radius := 0.34 * sqrt(i / 12.0)
		var at := Vector3(cos(a) * radius, 0.012 + i * 0.0017, sin(a) * radius * 0.78)
		var thread := []
		for j in 18:
			var t := j / 17.0
			var p := Vector3((t - 0.5) * 0.367, 0.012 * cos(t * 10.0), 0.061 * sin(i + t * 8.0))
			thread.append(at + p.rotated(Vector3.UP, a + 1.25))
		limb(thread, 0.014, 0.012, c[i % 3], 4)
		for j in [0, 2 + i % 7, 10 + i % 6, 17]:
			var special: bool = j != 0 and j != 17
			var tint: Color = Color("b4b969").srgb_to_linear() if special else c[i % 3]
			ball(thread[j], Vector3.ONE * (0.021 if special else 0.015), tint, Basis(), 5)

## A chain of cylindrical silica shells. Each joins its neighbour at a
## narrow collar. Long separation spines project from the terminal valves.
func _chain(c: Array, _o: Dictionary) -> void:
	for i in 8:
		var start := Vector3(0, 0.30, -0.48 + i * 0.12)
		var end := start + Vector3.BACK * 0.12
		limb([start, end], 0.052, 0.052, c[0], 14)
		var mid := (start + end) * 0.5
		limb([mid - Vector3.BACK * 0.009, mid + Vector3.BACK * 0.009], 0.054, 0.054, c[1], 14)
		ball(start, Vector3(0.056, 0.056, 0.012), c[1], Basis(), 10)
		for j in 14:
			var a := TAU * j / 14
			var edge := Vector3(cos(a), sin(a), 0) * 0.051
			limb([start + edge, mid + edge.rotated(Vector3.BACK, 0.10), end + edge.rotated(Vector3.BACK, 0.20)], 0.0026, 0.0026, c[2], 3)
	ball(Vector3(0, 0.30, 0.48), Vector3(0.055, 0.055, 0.013), c[1], Basis(), 10)
	for side: float in [-1.0, 1.0]:
		for j in 5:
			var a := TAU * j / 5
			var at := Vector3(0.046 * cos(a), 0.30 + 0.046 * sin(a), side * 0.48)
			limb([at, at + Vector3.BACK * side * (0.118 if j < 2 else 0.032)], 0.005, 0.0006, c[2], 4)

func _star(c: Array, _o: Dictionary) -> void:
	ball(Vector3(0, 0.427, 0), Vector3(0.094, 0.114, 0.094), c[2], Basis(), 12)
	for h: float in [-1.0, 1.0]:
		var center := Vector3(0, 0.427 + h * 0.122, 0)
		ball(center, Vector3(0.192, 0.117, 0.192), c[0], Basis(), 16)
		for i in 3:
			var a := TAU * i / 3 + h * 0.188
			var d := Vector3(cos(a), h * 0.34, sin(a))
			var side := Vector3(sin(a), 0, -cos(a))
			var tip := center + d * 0.449
			limb([center + d * 0.103, center + d * 0.223, tip], 0.083, 0.023, c[0], 9)
			for j in 4:
				var p := center + d * (0.193 + 0.065 * j)
				ball(p, Vector3.ONE * (0.066 - j * 0.01), c[1], Basis(), 8)
			for j in 4:
				var angle := PI * j / 2
				var off := side * cos(angle) + Vector3.UP * sin(angle)
				limb([tip - d * 0.016 + off * 0.013, tip + d * 0.078 + off * 0.061], 0.016, 0.001, c[2], 5)
		for i in 9:
			var a := TAU * i / 9
			ball(center + Vector3(0.112 * cos(a), h * 0.086, 0.112 * sin(a)), Vector3.ONE * 0.022, c[1], Basis(), 6)

## Eunotia has a convex back, a shallower belly and transverse rows of
## pores. The lines are part of the valve surface, not loose ribs above it.
func _bow(c: Array, _o: Dictionary) -> void:
	var prev := []
	for i in 73:
		var t := i / 72.0
		var arch := sin(PI * t)
		var center := Vector3(0, 0.3 + 0.122 * arch, t - 0.5)
		var h := 0.045 + 0.038 * arch
		var ring := []
		for j in 12:
			var a := TAU * j / 12
			ring.append(center + Vector3(0.044 * cos(a), h * sin(a), 0))
		if i > 0:
			for j in 12:
				var k := (j + 1) % 12
				var edge := j in [2, 3, 8, 9]
				var color: Color = c[1] if edge else c[0] if i % 2 else (c[0] as Color).lerp(c[2], 0.65)
				var a := TAU * (j + 0.5) / 12
				sheet([prev[j], ring[j], ring[k], prev[k]], color, Vector3(cos(a), sin(a), 0))
		prev = ring
		if i == 0 or i == 72: ball(center, Vector3(0.046, 0.048, 0.046), c[1], Basis(), 10)

func _colony(c: Array, _o: Dictionary) -> void:
	# Pear-shaped cells sit in grape-like bunches embedded in a common oil matrix.
	var hub := Vector3(0, 0.47, 0)
	ball(hub, Vector3.ONE * 0.157, c[1], Basis(), 10)
	for i in 7:
		var a := i * 2.40
		var y := (i - 3) / 3.5
		var axis := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var centre := hub + axis * (0.235 + 0.035 * sin(i * 4.3))
		ball(centre, Vector3.ONE * 0.148, c[1].lerp(c[0], 0.42), Basis(), 9)
		for j in 11:
			var h := 1.0 - 1.44 * (j + 0.5) / 11.0
			var d := Basis.looking_at(-axis) * Vector3(cos(j * 2.4) * sqrt(1 - h * h), sin(j * 2.4) * sqrt(1 - h * h), h)
			ball(centre + d * 0.145, Vector3(0.057, 0.054, 0.092), c[j % 2 * 2].lerp(c[1], 0.17 * (i % 3)), Basis.looking_at(d), 7)

func _spore(c: Array, o: Dictionary) -> void:
	var bent := o.has("bent")
	var center := Vector3(0, 0.407, 0)
	if bent:
		# Campylospora has a curved cluster of cells with slender appendages.
		for i in 5:
			var a := (i - 2) * 0.658
			var p := center + Vector3(0, 0.113 * (1 - cos(a)), 0.154 * sin(a))
			ball(p, Vector3(0.067, 0.069, 0.066), c[i % 2], Basis(), 10)
		for i in 4:
			var s := 1.0 if i < 2 else -1.0
			var h := 1.0 if i % 2 else -1.0
			var p := center + Vector3(0, 0.053 + h * 0.028, s * 0.124)
			var d := Vector3(s * h * 0.198, h * 0.313, s * 0.31)
			limb([p, p + d * 0.49, p + d * 0.81 + Vector3(0, 0.041, 0), p + d + Vector3(0, 0.067, -s * 0.024)], 0.027, 0.004, c[1], 8)
		return
	# Triscelophorus has a main axis and three diverging lateral branches.
	ball(center, Vector3.ONE * 0.057, c[2], Basis(), 9)
	for i in 4:
		var a := TAU * i / 3 + 0.248
		var d := Vector3(0, 1, 0.075) if i == 0 else Vector3(cos(a), -0.51, sin(a))
		var p := center - d * 0.029
		var end := center + d * (0.512 if i == 0 else 0.407)
		limb([p, end], 0.046, 0.018, c[0], 9)
		ball(end, Vector3.ONE * 0.018, c[0], Basis(), 7)
		for j in range(1, 5):
			var f := j * 0.2
			var r := lerpf(0.046, 0.018, f) + 0.002
			limb([p.lerp(end, f), p.lerp(end, f + 0.023)], r, r, c[1], 9)

func _mould(c: Array, _o: Dictionary) -> void:
	for i in 13:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var top := d * 0.366 + Vector3.UP * (0.58 + 0.253 * sin(i * 1.3))
		var bend := top * 0.44 + d * 0.035
		var fork := top * 0.76 + d.cross(Vector3.UP) * 0.036
		limb([d * 0.033, bend, fork, top], 0.013, 0.008, c[0])
		for j in 3:
			var base := bend.lerp(fork, j * 0.45)
			var side := d.rotated(Vector3.UP, 1.32 + j * 2.2)
			var end := base + side * 0.169 + Vector3.UP * 0.235
			limb([base, base.lerp(end, 0.5) + side * 0.034, end], 0.008, 0.002, c[0], 4)
		var up := (top - fork).normalized()
		if i % 3 != 0:
			ball(top + up * 0.061, Vector3(0.033, 0.033, 0.112), c[1], Basis.looking_at(up), 8)
			for j in 5:
				var at := top + up * (0.186 + j * 0.019) + Vector3(sin(j * 2.0), cos(j * 3.0), cos(j * 1.0)) * 0.038
				ball(at, Vector3.ONE * 0.011, c[2], Basis(), 5)
		else:
			ball(top, Vector3.ONE * 0.046, c[1], Basis(), 9)
			for j in 4:
				var at := top + Vector3(sin(j * 2.1), cos(j * 1.7), cos(j * 2.1)) * 0.023
				ball(at, Vector3.ONE * 0.018, c[2], Basis(), 6)

func _rods(c: Array, o: Dictionary) -> void:
	var curved := o.has("curved")
	var dice := RandomNumberGenerator.new(); dice.seed = 6
	for i in 12:
		var at := Vector3(dice.randf_range(-0.43, 0.43), 0.183 + (i / 4) * 0.291, -0.387 + (i % 4) * 0.258)
		at.y += dice.randf_range(-0.06, 0.06)
		at.z += dice.randf_range(-0.055, 0.055)
		var dir := Vector3(dice.randfn(0, 1), dice.randfn(0, 0.6), dice.randfn(0, 1)).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		var across := side.cross(dir)
		var half := dice.randf_range(0.064, 0.109)
		var rod := []
		for j in 7:
			var t := (j - 3) / 3.0
			rod.append(at + dir * (t * half) + side * ((1.0 - t * t) * (0.053 if curved else 0.0)))
		var tint: Color = c[i % 2].lerp(c[2], i % 4 * 0.10)
		var r := 0.034 if curved else 0.042
		limb(rod, r, r, tint, 8)
		for j in [0, 6]: ball(rod[j], Vector3.ONE * r, tint, Basis(), 8)
		if not curved:
			var thread := []
			for j in 15:
				var phase := i + j * 0.83
				thread.append(rod[6] + dir * (0.024 * j) + (side * sin(phase) + across * cos(phase)) * 0.018)
			limb(thread, 0.005, 0.0015, c[2], 4)
