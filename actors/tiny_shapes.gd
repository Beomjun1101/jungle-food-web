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
	"cornitermes_cumulans": ["termite", 0.007, "soil", ["b0661f", "e0cfa6", "cfb682"], {"jaws": 0.28}],
	"neocapritermes_taracua": ["termite", 0.006, "soil", ["c98a3a", "e8dcc0", "d3bd90"], {"jaws": 0.40, "bend": true, "blue": true}],
	"labiotermes_labralis": ["termite", 0.007, "soil", ["9a5a20", "b7a07a", "bfa678"], {"jaws": 0.2}],
	"scheloribates": ["mite", 0.0010, "soil", ["6e2f10", "8a4318", "8a4a20"], {}],
	"galumna": ["mite", 0.0012, "soil", ["2a1108", "431b0b", "5c2c12"], {"shield": true}],
	"sminthuridae": ["springtail", 0.0018, "soil", ["b9a23a", "6d4e7a", "9c8a50"], {}],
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
	"theraphosa_blondi": ["spider", 0.110, "soil", ["4a2c1a", "3a2114", "56341f"], {"thick": 1.7, "hair": true, "legs": 1.0}],
	"avicularia_avicularia": ["spider", 0.055, "trunk", ["16181c", "22242a", "1a1c20"], {"thick": 1.7, "hair": true, "legs": 0.95, "toes": "e08a92"}],
	"trichonephila_clavipes": ["spider", 0.040, "trunk", ["b8842a", "d8c9a0", "7a4a14"], {"thick": 0.7, "legs": 1.4, "long": true, "web": 9.0, "gold": true, "tufts": true}],
	"phoneutria_reidyi": ["spider", 0.042, "soil", ["6a5238", "4c3a28", "7a6044"], {"thick": 1.0, "legs": 1.5}],
	"anelosimus_eximius": ["spider", 0.005, "trunk", ["7a3a1c", "c9a070", "8a4a24"], {"legs": 1.0, "web": 70.0, "sheet": true}],
	"cyclosa": ["spider", 0.007, "trunk", ["6a6256", "a89e8a", "7a7264"], {"legs": 0.7, "web": 14.0, "decoy": true}],
	"tityus_obscurus": ["scorpion", 0.090, "trunk", ["130f0e", "261f22", "261a17"], {}],
	"heterophrynus_longicornis": ["whip", 0.040, "trunk", ["3a2a1c", "2a1d14", "4a3624"], {}],
	"scolopendra_gigantea": ["centipede", 0.240, "soil", ["6a2214", "8a3018", "d8a02a"], {}],
	"lethocerus_maximus": ["waterbug", 0.110, "bed", ["5a4426", "4a3820", "6a5230"], {}],
	"mecistogaster_linearis": ["damselfly", 0.110, "air", ["1f2a3a", "e8d890", "161c26"], {}],
	"gyretes": ["whirligig", 0.006, "top", ["10141a", "8a7a3a", "3a2c18"], {}],
	"rheumatobates": ["strider", 0.004, "top", ["2a2620", "d8c890", "2a2620"], {}],
	"campsurus": ["mayfly", 0.016, "air", ["d8c8a0", "e8e0cc", "c0ae84"], {}],
	"pomacea_maculata": ["snail", 0.090, "bed", ["7a6a2a", "3a2a14", "4a463c"], {"tall": 0.55, "bands": true}],
	"biomphalaria": ["snail", 0.018, "bed", ["6a4c2a", "4a341c", "3a322a"], {"disc": true}],
	"megalobulimus": ["snail", 0.110, "soil", ["a8763e", "7a4e26", "6a5a4a"], {"tall": 1.35, "lip": true}],
	"fredius_denticulatus": ["crab", 0.070, "soil", ["6a3420", "8a4a2c", "5a2c1c"], {}],
	"dilocarcinus_pagei": ["crab", 0.050, "bed", ["a83018", "c44a26", "8a2814"], {"teeth": true}],
	"macrobrachium_amazonicum": ["prawn", 0.080, "bed", ["b8b49a", "7a8a90", "a8a890"], {"claw": 0.5, "beak": 0.24}],
	"macrobrachium_brasiliense": ["prawn", 0.080, "bed", ["5a4630", "3a2c1e", "6a5238"], {"claw": 1.05, "one": true, "beak": 0.1}],
	"macrobrachium_surinamicum": ["prawn", 0.060, "bed", ["6a5a3c", "a89a70", "5a4a30"], {"claw": 0.7, "stripes": true, "beak": 0.13}],
	"euryrhynchus_amazoniensis": ["prawn", 0.018, "bed", ["7a4a2a", "9a6a40", "8a5a34"], {"claw": 0.5, "beak": 0.05, "fat": 1.3}],
	"palaemon_carteri": ["prawn", 0.028, "bed", ["c8d4cc", "4a7a3a", "c0ccc4"], {"claw": 0.3, "clear": true, "beak": 0.24}],
	"rhinodrilus_priollii": ["worm", 1.200, "soil", ["6a3a3a", "8a5550", "4a2a2c"], {"thin": 0.011}],
	"pontoscolex_corethrurus": ["worm", 0.090, "soil", ["b87a6e", "d89a50", "9a5a52"], {"thin": 0.024}],
	"dichogaster_bolaui": ["worm", 0.035, "soil", ["a85a54", "c87a6a", "8a4642"], {"thin": 0.030}],
	"daphnia_gessneri": ["waterflea", 0.0020, "drift", ["d8dcc0", "c02a1a", "7a9a3a"], {"helmet": 0.3}],
	"moina_reticulata": ["waterflea", 0.0012, "drift", ["d8c8b0", "a83a24", "a08a50"], {"helmet": 0.0, "net": true}],
	"notodiaptomus_amazonicus": ["copepod", 0.0014, "drift", ["c8d4d8", "d06a2a", "9ab0c0"], {}],
	"bosmina_hagmanni": ["waterflea", 0.0006, "drift", ["d0d8d0", "3a2a20", "9aa86a"], {"trunk": true}],
	"brachionus_zahniseri": ["rotifer", 0.0004, "drift", ["c8d4c0", "8a3a2a", "a8c090"], {}],
	"spirogyra": ["threads", 0.140, "bed", ["2f7a18", "58a82a", "1f5a10"], {}],
	"dolichospermum": ["scum", 0.400, "top", ["4a8a6a", "6aa87a", "2f6a5a"], {}],
	"aulacoseira_granulata": ["chain", 0.00015, "lens", ["b8953a", "d8c480", "8a6a20"], {}],
	"staurastrum": ["star", 0.00005, "lens", ["3a9a2a", "8ad05a", "2a7a1c"], {}],
	"eunotia": ["bow", 0.00008, "lens", ["b08a30", "d8c078", "7a5a1c"], {}],
	"botryococcus_braunii": ["colony", 0.00010, "lens", ["5a9a2a", "c8862a", "3a7a1c"], {}],
	"triscelophorus_monosporus": ["spore", 0.00006, "lens", ["c8c8d8", "a8a8c0", "8a8aa8"], {"arms": 4}],
	"campylospora_chaetocladia": ["spore", 0.00005, "lens", ["d8d0c0", "b8ae98", "988e78"], {"arms": 4, "bent": true}],
	"saprolegnia": ["mould", 0.00040, "lens", ["dcdcd4", "b8b8a8", "a8a898"], {}],
	"chromobacterium_violaceum": ["rods", 0.000002, "lens", ["6a2a9a", "8a4ac0", "4a1a7a"], {}],
	"polynucleobacter": ["rods", 0.0000006, "lens", ["9ab8a8", "b8d0c4", "7a9a8a"], {"curved": true}]}

static var _made: Dictionary = {}
static var _mats: Dictionary = {}
var st := SurfaceTool.new()
var fine := 1.0

static func has(id: String) -> bool: return KINDS.has(id)
static func size_of(id: String) -> float: return KINDS[id][1]
static func place_of(id: String) -> String: return KINDS[id][2]

## bare: without its web, for the field guide.
static func of(id: String, bare := false) -> Mesh:
	var key := id + ("*" if bare and KINDS[id][4].has("web") else "")
	if not _made.has(key): _made[key] = TinyShapes.new()._make(id, bare)
	return _made[key]

static func forget() -> void: _made = {}; _mats = {}

func _make(id: String, bare: bool) -> Mesh:
	var k: Array = KINDS[id].duplicate()
	if bare: k[4] = k[4].duplicate(); k[4].erase("web")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := []
	for h: String in k[3]: c.append(Color(h).srgb_to_linear())
	call("_" + str(k[0]), c, k[4])
	if k[0] == "butterfly":
		var wings := ShaderMaterial.new()
		wings.shader = preload("res://world/flutter.gdshader")
		wings.set_shader_parameter("pattern", k[4].pattern)
		wings.set_shader_parameter("base", Color(k[3][0]))
		wings.set_shader_parameter("mark", Color(k[3][1]))
		st.set_material(wings)
		return st.commit()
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
		limb([h, knee], thick, thick * 0.85, c, 5)
		limb([knee, shin], thick * 0.8, thick * 0.5, c, 5)
		limb([shin, foot], thick * 0.55, thick * 0.3, c if toe.a == 0.0 else toe, 4)

func feelers(c: Color, at: Vector3, long: float, thick: float, bent := false) -> void:
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * at.x, at.y, at.z)
		if bent: limb([a, a + Vector3(s * 0.45, 0.35, -0.45) * long, a + Vector3(s * 0.40, 0.05, -1.05) * long], thick, thick * 0.8, c, 4)
		else: limb([a, a + Vector3(s * 0.30, 0.22, -0.32) * long, a + Vector3(s * 0.62, 0.26, -0.35) * long, a + Vector3(s * 0.95, 0.10, 0.0) * long], thick, thick * 0.35, c, 4)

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

func _ant(c: Array, o: Dictionary) -> void:
	var h: float = o.get("head", 1.0)
	var f: float = o.get("flat", 1.0)
	var t: float = 0.75 if o.has("thin") else 1.0
	var g: float = o.get("gaster", 1.0)
	var trap := o.has("trap")
	ball(Vector3(0, 0.25, -0.35), Vector3(0.115 * h * (0.86 if trap else 1.0), 0.095 * f * minf(h, 1.3), 0.135 * minf(h, 1.35) * (1.2 if trap else 1.0)), c[1], Basis(), 14)
	# a heart-shaped head: two lobes behind, full of jaw muscle
	if o.has("lobes"): for s: float in [-1.0, 1.0]: ball(Vector3(s * 0.058 * h, 0.262, -0.29), Vector3(0.066 * h, 0.088 * minf(h, 1.3), 0.12) * lerpf(0.8, 1.0, o.lobes), c[1], Basis(Vector3.UP, s * 0.25), 12)
	if trap: ball(Vector3(0, 0.245, -0.44), Vector3(0.105, 0.070, 0.06), c[1], Basis(), 12)
	ball(Vector3(0, 0.27, -0.14), Vector3(0.075 * t, 0.075 * f, 0.09), c[0], Basis(), 8)
	ball(Vector3(0, 0.24, -0.02), Vector3(0.06 * t, 0.06 * f, 0.10), c[0], Basis(), 8)
	ball(Vector3(0, 0.23, 0.09), Vector3(0.032, 0.055, 0.035), c[0], Basis(), 6)
	if o.has("nodes"): ball(Vector3(0, 0.235, 0.135), Vector3(0.048, 0.050, 0.034), c[0], Basis(), 8)
	if trap: limb([Vector3(0, 0.26, 0.09), Vector3(0, 0.35, 0.115)], 0.024, 0.002, c[0], 6)
	if o.has("stout"):      # broad shoulders, one big scale on the waist, and a long abdomen pinched after its first ring
		for s: float in [-1.0, 1.0]: ball(Vector3(s * 0.050, 0.305, -0.18), Vector3(0.030, 0.032, 0.034), c[0], Basis(), 8)
		ball(Vector3(0, 0.255, 0.085), Vector3(0.052, 0.085, 0.045), c[0], Basis(), 8)
		ball(Vector3(0, 0.25, 0.185), Vector3(0.108, 0.108, 0.092), c[0], Basis(), 14)
		ball(Vector3(0, 0.245, 0.34), Vector3(0.112, 0.108, 0.150), (c[1] as Color).lerp(c[0], 0.5), Basis(), 14)
	else:
		var back := 0.09 + 0.20 * g + (0.05 if o.has("nodes") else 0.0)
		ball(Vector3(0, 0.25, back), Vector3(0.14 * t, 0.13 * f, 0.20) * g, (c[1] as Color).lerp(c[0], 0.5), Basis(), 14)
		for i in 3: ball(Vector3(0, 0.25, back + (i * 0.075 - 0.09) * g), Vector3(0.142 * t * g, 0.132 * f * g, 0.012) * [0.93, 0.98, 0.84][i], (c[0] as Color) * 0.6, Basis(), 14)
	if not o.has("blind"): eyes(Vector3(0.10 * h, 0.27, -0.37), 0.020, Color(0.01, 0.01, 0.01))
	var j: float = o.get("jaws", 0.09)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.045 * h, 0.22, -0.46)
		if trap:            # cocked: held wide open, straight, with a hooked end
			a = Vector3(s * 0.05, 0.235, -0.475)
			limb([a, a + Vector3(s * 0.55, 0, -0.35) * o.trap, a + Vector3(s, 0, -0.42) * o.trap, a + Vector3(s * 1.02, -0.02, -0.66) * o.trap], 0.018, 0.007, (c[0] as Color) * 0.8, 6)
		else: limb([a, a + Vector3(s * (0.10 if o.has("hook") else 0.03), 0, -j * 0.6), a + Vector3(-s * 0.03, -0.01, -j)], 0.020, 0.006, (c[0] as Color) * 0.7, 4)
		for i in int(o.get("spines", 0)): limb([Vector3(s * 0.05, 0.31 * lerpf(1.0, f, 0.4), -0.20 + i * 0.07), Vector3(s * 0.10, 0.40 * lerpf(1.0, f, 0.4), -0.19 + i * 0.09)], 0.012, 0.001, c[0], 4)
	if o.has("sting"): limb([Vector3(0, 0.22, 0.46), Vector3(0, 0.17, 0.56)], 0.014, 0.001, c[0], 4)
	feelers(c[2], Vector3(0.04, 0.29, -0.45), 0.26, 0.012, true)
	legs(c[2], 3, 0.05, 0.24, -0.17, 0.02, 0.40 * float(o.get("legs", 1.0)), 0.020)
	if o.has("leaf"):       # a cut piece of leaf, held upright in the jaws and leaning back over the body
		var cut := []
		for i in 12: cut.append(Vector3(0.012 * sin(i * 2.0), 0.56 + sin(TAU * i / 12) * 0.25, -0.40 + cos(TAU * i / 12) * (0.36 if i in [10, 11, 0, 1, 2] else 0.27)))
		cut.append_array([cut[0]])
		sheet([Vector3(0.03, 0.56, -0.40)] + cut, Color(0.05, 0.17, 0.025), Vector3(0.8, 0.6, 0))
		limb([Vector3(0.0, 0.30, -0.53), Vector3(0.022, 0.56, -0.40), Vector3(0.0, 0.78, -0.30)], 0.010, 0.004, Color(0.14, 0.30, 0.06), 4)
		limb([Vector3(0, 0.215, -0.52), Vector3(0, 0.33, -0.50)], 0.012, 0.010, Color(0.05, 0.17, 0.025), 4)

func _termite(c: Array, o: Dictionary) -> void:
	ball(Vector3(0, 0.17, -0.33), Vector3(0.11, 0.10, 0.15), c[0])
	if o.has("nose"): limb([Vector3(0, 0.18, -0.42), Vector3(0, 0.17, -0.62)], 0.055, 0.008, c[0], 6)
	else:
		for s: float in [-1.0, 1.0]: limb([Vector3(s * 0.05, 0.15, -0.44), Vector3(s * (0.09 if not o.has("bend") else 0.03 + s * 0.06), 0.15, -0.50), Vector3(s * 0.02, 0.14, -0.46 - float(o.jaws))], 0.018, 0.004, (c[0] as Color) * 0.3, 4)
	for i in 3: ball(Vector3(0, 0.15, -0.17 + i * 0.07), Vector3(0.08 + 0.01 * i, 0.065, 0.045), c[1], Basis(), 8)
	for i in 6: ball(Vector3(0, 0.15, 0.06 + i * 0.075), Vector3(0.14, 0.12, 0.055) * (1.0 - 0.06 * absf(i - 2.0)), (c[1] as Color).lerp(c[2], 0.5 * (i % 2)), Basis(), 9)
	if o.has("blue"): for s: float in [-1.0, 1.0]: ball(Vector3(s * 0.06, 0.24, 0.05), Vector3(0.035, 0.03, 0.05), Color(0.05, 0.12, 0.45), Basis(), 6)
	feelers(c[2], Vector3(0.05, 0.20, -0.44), 0.2, 0.012, true)
	legs(c[2], 3, 0.05, 0.13, -0.18, 0.0, 0.24, 0.016)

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
	ball(Vector3(0, 0.36, 0.12), Vector3(0.30, 0.30, 0.34), c[0], Basis(), 12)
	for i in 5: ball(Vector3(0.20 * sin(i * 2.4), 0.50 + 0.06 * cos(i * 3.0), 0.02 + i * 0.07), Vector3.ONE * 0.05, c[1], Basis(), 6)
	ball(Vector3(0, 0.36, -0.28), Vector3(0.15, 0.17, 0.14), c[1])
	eyes(Vector3(0.10, 0.43, -0.36), 0.04, Color(0.01, 0.01, 0.02))
	feelers(c[1], Vector3(0.05, 0.46, -0.36), 0.40, 0.020, true)
	legs(c[2], 3, 0.08, 0.22, -0.14, 0.10, 0.20, 0.024)
	limb([Vector3(0, 0.14, 0.34), Vector3(0, 0.05, 0.12), Vector3(0, 0.05, -0.05)], 0.030, 0.012, c[1], 4)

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
	var t: float = o.get("thick", 1.0); var L: float = o.get("legs", 1.0)
	ball(Vector3(0, 0.17, -0.18), Vector3(0.18, 0.11, 0.21), c[0], Basis(), 12)
	ball(Vector3(0, 0.20, 0.27), Vector3(0.12, 0.12, 0.29) if o.has("long") else Vector3(0.20, 0.17, 0.25), c[1], Basis(), 12)
	for i in 4: ball(Vector3(0, 0.27 if not o.has("long") else 0.25, 0.13 + i * 0.09), Vector3(0.11, 0.09, 0.018) * (0.8 if o.has("long") else 1.0), (c[0] as Color) * 0.7, Basis(), 8)
	for i in 8: ball(Vector3((i % 4 - 1.5) * 0.035, 0.235 + 0.025 * (i / 4), -0.345 + 0.03 * (i / 4)), Vector3.ONE * 0.014, Color(0.005, 0.005, 0.005), Basis(), 5)
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.055, 0.15, -0.36), Vector3(s * 0.05, 0.11, -0.45), Vector3(s * 0.03, 0.03, -0.42)], 0.045 * sqrt(t), 0.008, (c[0] as Color) * 0.6, 6)
		limb([Vector3(s * 0.11, 0.14, -0.32), Vector3(s * 0.18, 0.20, -0.50), Vector3(s * 0.13, 0.02, -0.62)], 0.020 * t, 0.012 * t, c[2], 5)
		limb([Vector3(s * 0.03, 0.17, 0.52), Vector3(s * 0.05, 0.19, 0.62)], 0.016, 0.006, c[1], 4)
		for i in 4:
			var a: float = [-1.05, -0.35, 0.35, 1.05][i]
			var d := Vector3(s * cos(a), 0, sin(a))
			var l: float = L * [0.95, 0.85, 0.72, 1.0][i]
			var hip := Vector3(s * 0.12, 0.16, -0.20 + i * 0.045)
			var knee := hip + d * l * 0.38 + Vector3(0, 0.24 * L, 0)
			var shin := hip + d * l * 0.74 + Vector3(0, 0.02, 0)
			var foot := hip + d * l; foot.y = 0.0
			limb([hip, hip.lerp(knee, 0.5) + Vector3(0, 0.05, 0), knee], 0.030 * t, 0.026 * t, c[2], 6)
			limb([knee, shin], 0.026 * t, 0.018 * t, c[2], 6)
			limb([shin, foot], 0.017 * t, 0.012 * t, Color(o.toes).srgb_to_linear() if o.has("toes") else c[2], 5)
			if o.has("tufts") and i != 2: ball(knee.lerp(shin, 0.55), Vector3(0.045, 0.045, 0.045), Color(0.02, 0.015, 0.01), Basis(), 6)
			if o.has("hair"): for h in 5:
				var q := hip.lerp(knee, h / 5.0) if h < 3 else knee.lerp(shin, (h - 2) / 3.0)
				limb([q, q + Vector3(0, 0.07, 0.05 * sin(h * 2.0)) + d.cross(Vector3.UP) * 0.05 * (1 if h % 2 == 0 else -1)], 0.005, 0.001, (c[2] as Color) * 1.6, 3)
	if o.has("hair"): for i in 26: 
		var a := i * 2.4; var z := 0.05 + (i % 9) * 0.05
		var at := Vector3(0.17 * sin(a), 0.22 + 0.13 * absf(cos(a)), z)
		limb([at, at + Vector3(sin(a), absf(cos(a)), 0.4) * 0.09], 0.005, 0.001, (c[1] as Color) * 2.0, 3)
	if o.has("web"): _web(o)

## A web stands under the spider's feet: spokes and a spiral, thin as they are.
func _web(o: Dictionary) -> void:
	var R: float = float(o.web) * 0.5
	var silk := Color(0.62, 0.46, 0.12) if o.has("gold") else Color(0.55, 0.55, 0.55)
	var n := 18
	var w := 0.010 * maxf(1.0, R / 5.0)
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
	if o.has("decoy"): for i in 9: ball(Vector3(0.12 * sin(i * 3.0), 0.05, 0.9 + i * 0.55), Vector3(0.22, 0.16, 0.30), Color(0.16, 0.13, 0.09) * (1.0 + 0.3 * (i % 2)), Basis(), 6)
	if o.has("sheet"): for i in 8: ball(Vector3(cos(i * 2.4) * R * 0.5, 0.15, sin(i * 2.4) * R * (0.2 + 0.07 * i)), Vector3(0.18, 0.15, 0.24), Color(0.15, 0.06, 0.03), Basis(), 6)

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
	ball(Vector3(0, 0.12, -0.18), Vector3(0.24, 0.05, 0.16), c[0])
	for i in 7: ball(Vector3(0, 0.12, 0.02 + i * 0.065), Vector3(0.16, 0.05, 0.036) * (1.0 - 0.018 * i * i), c[i % 2], Basis(), 9)
	eyes(Vector3(0.03, 0.17, -0.30), 0.02, Color(0.005, 0.005, 0.005))
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.13, 0.12, -0.30), Vector3(s * 0.55, 0.16, -0.40), Vector3(s * 0.30, 0.12, -0.78)], 0.040, 0.022, c[0], 6)
		for i in 5: limb([Vector3(s * (0.50 - i * 0.045), 0.14, -0.47 - i * 0.065), Vector3(s * (0.38 - i * 0.05), 0.13, -0.42 - i * 0.065)], 0.012, 0.001, c[0], 4)
		limb([Vector3(s * 0.18, 0.12, -0.24), Vector3(s * 0.75, 0.32, -0.70), Vector3(s * 1.5, 0.22, -1.2), Vector3(s * 2.4, 0.05, -0.9)], 0.014, 0.004, c[2], 4)
		for i in 3:
			var a: float = [-0.35, 0.10, 0.60][i]
			limb([Vector3(s * 0.19, 0.12, -0.17 + i * 0.05), Vector3(s * (0.19 + 0.55 * cos(a)), 0.26, -0.17 + 0.55 * sin(a)), Vector3(s * (0.19 + 1.25 * cos(a)), 0.0, -0.17 + 1.25 * sin(a))], 0.022, 0.009, c[2], 5)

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
	var pts := []
	for i in 41:
		var t := i / 40.0
		pts.append(Vector3(0.10 * sin(t * 9.0) * minf(1.0, t * 4.0), r * 0.85, t - 0.5))
	for i in 40:
		var fat := func(t: float) -> float: return r * minf(1.0, 0.35 + 6.0 * minf(t, 1.0 - t)) * (1.0 + 0.07 * (int(t * 40.0) % 2))
		var ring: bool = i > 6 and i < 11
		limb([pts[i], pts[i + 1]], fat.call(i / 40.0), fat.call((i + 1) / 40.0), c[1] if ring else (c[0] if i % 2 == 0 else (c[0] as Color).lerp(c[2], 0.5)), 8)

func _snail(c: Array, o: Dictionary) -> void:
	# foot and head
	ball(Vector3(0, 0.055, -0.02), Vector3(0.13, 0.060, 0.46), c[2], Basis(), 12)
	ball(Vector3(0, 0.11, -0.40), Vector3(0.09, 0.085, 0.11), c[2])
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.04, 0.16, -0.45), Vector3(s * 0.10, 0.28, -0.56)], 0.018, 0.010, c[2], 5)
		ball(Vector3(s * 0.10, 0.285, -0.565), Vector3.ONE * 0.016, Color(0.01, 0.01, 0.01), Basis(), 6)
		limb([Vector3(s * 0.04, 0.09, -0.49), Vector3(s * 0.07, 0.07, -0.56)], 0.012, 0.006, c[2], 4)
	# the shell is one tube that winds and grows
	var turns := 4.2; var n := 74; var tall: float = o.get("tall", 0.0)
	var rings := []
	var tilt := Basis(Vector3.BACK, PI * 0.5) if o.has("disc") else Basis(Vector3(1, 0, 0), 1.15) * Basis(Vector3.BACK, -0.25)
	for i in n + 1:
		var t := float(i) / n
		var g := pow(t, 1.7) if o.has("disc") else pow(t, 1.45)
		var a := t * turns * TAU
		var r := (0.125 if o.has("disc") else 0.165) * g + 0.006
		var way := (0.24 if o.has("disc") else 0.155 * (1.0 if tall < 1.0 else 0.72)) * g
		var mid := Vector3(cos(a) * way, 0.0 if o.has("disc") else (0.30 + 0.20 * tall) * (1.0 - g) - 0.10, sin(a) * way)
		var out := Vector3(cos(a), 0, sin(a))
		var ring := []
		for j in 11:
			var b := TAU * j / 10
			var d := out * cos(b) + Vector3.UP * sin(b) * (1.0 + 0.45 * tall)
			ring.append([tilt * (mid + d * r) + Vector3(0, 0.31, 0.06), (tilt * d).normalized()])
		rings.append(ring)
	for i in n: for j in 10:
		var col: Color = c[0]
		if o.has("bands") and j in [1, 3, 9]: col = c[1]
		if (i % 5) == 0: col = col.lerp(c[1], 0.45)
		if o.has("lip") and i > n - 3: col = Color(0.75, 0.32, 0.30)
		st.set_color(col.linear_to_srgb())
		for q: Array in [rings[i][j], rings[i + 1][j], rings[i][j + 1], rings[i][j + 1], rings[i + 1][j], rings[i + 1][j + 1]]: st.set_normal(q[1]); st.add_vertex(q[0])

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
	ball(Vector3(0, 0.10, 0.10), Vector3(0.20, 0.065, 0.38), c[0], Basis(), 14)
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.12, 0.155, -0.14), Vector3(0.0, 0.166, 0.10), Vector3(-s * 0.05, 0.150, 0.36)], 0.010, 0.005, (c[1] as Color) * 0.5, 4)
		limb([Vector3(s * 0.09, 0.09, -0.24), Vector3(s * 0.24, 0.11, -0.46), Vector3(s * 0.09, 0.09, -0.62), Vector3(s * 0.05, 0.08, -0.56)], 0.050, 0.010, c[2], 7)
	ball(Vector3(0, 0.11, -0.22), Vector3(0.155, 0.060, 0.11), c[1])
	ball(Vector3(0, 0.10, -0.34), Vector3(0.080, 0.045, 0.055), c[1])
	eyes(Vector3(0.065, 0.115, -0.36), 0.030, Color(0.03, 0.02, 0.01))
	limb([Vector3(0, 0.08, -0.38), Vector3(0, 0.03, -0.34)], 0.014, 0.003, c[1], 4)
	for s: float in [-1.0, 1.0]: for i in 2: limb([Vector3(s * 0.12, 0.08, -0.05 + i * 0.16), Vector3(s * 0.34, 0.10, 0.02 + i * 0.22), Vector3(s * 0.42, 0.02, 0.22 + i * 0.30)], 0.026, 0.012, c[2], 5)
	limb([Vector3(0, 0.09, 0.46), Vector3(0, 0.09, 0.56)], 0.016, 0.006, c[1], 4)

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
	ball(Vector3(0, 0.10, 0), Vector3(0.27, 0.16, 0.50), c[0], Basis(), 14)
	limb([Vector3(0, 0.262, -0.18), Vector3(0, 0.262, 0.16), Vector3(0, 0.215, 0.40)], 0.008, 0.005, c[1], 4)
	for y: float in [0.16, 0.05]: eyes(Vector3(0.10, y, -0.42), 0.04, Color(0.02, 0.02, 0.02))
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.12, 0.06, -0.30), Vector3(s * 0.28, 0.05, -0.62)], 0.022, 0.010, c[2], 4)
		for z: float in [0.05, 0.25]: sheet([Vector3(s * 0.20, 0.03, z), Vector3(s * 0.40, 0.02, z + 0.02), Vector3(s * 0.42, 0.02, z + 0.12), Vector3(s * 0.22, 0.03, z + 0.10)], c[2])

func _strider(c: Array, _o: Dictionary) -> void:
	ball(Vector3(0, 0.16, 0), Vector3(0.12, 0.08, 0.38), c[0])
	ball(Vector3(0, 0.20, -0.08), Vector3(0.06, 0.05, 0.14), c[1])
	ball(Vector3(0, 0.17, -0.38), Vector3(0.08, 0.06, 0.08), c[0])
	eyes(Vector3(0.07, 0.18, -0.40), 0.035, Color(0.10, 0.02, 0.02))
	feelers(c[2], Vector3(0.04, 0.18, -0.44), 0.4, 0.014, true)
	for s: float in [-1.0, 1.0]:
		limb([Vector3(s * 0.06, 0.14, -0.28), Vector3(s * 0.16, 0.16, -0.44), Vector3(s * 0.12, 0.0, -0.62)], 0.020, 0.010, c[2], 4)
		limb([Vector3(s * 0.09, 0.15, 0.02), Vector3(s * 0.75, 0.26, -0.40), Vector3(s * 1.35, 0.0, -0.85)], 0.018, 0.007, c[2], 4)
		limb([Vector3(s * 0.09, 0.15, 0.14), Vector3(s * 0.70, 0.26, 0.70), Vector3(s * 1.05, 0.0, 1.30)], 0.018, 0.007, c[2], 4)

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
	var shell := c[0] as Color; shell.a = 0.38
	ball(Vector3(0, 0.45, 0.08), Vector3(0.17, 0.33, 0.36), shell, Basis(), 14)
	ball(Vector3(0, 0.60, -0.28), Vector3(0.12, 0.16, 0.16 + float(o.get("helmet", 0.1)) * 0.4), shell, Basis(), 10)
	ball(Vector3(0, 0.62, -0.36), Vector3.ONE * 0.050, Color(0.01, 0.01, 0.01), Basis(), 8)
	ball(Vector3(0, 0.62, 0.14), Vector3(0.05, 0.06, 0.07), c[1], Basis(), 8)       # its heart
	limb([Vector3(0, 0.55, -0.22), Vector3(0, 0.36, -0.10), Vector3(0, 0.26, 0.10), Vector3(0, 0.36, 0.30)], 0.035, 0.028, c[2], 6)
	for i in 4: ball(Vector3(0.05 * sin(i * 2.0), 0.58 - 0.05 * (i % 2), 0.20 + i * 0.045), Vector3.ONE * 0.050, (c[2] as Color) * 1.3, Basis(), 6)
	if o.has("net"): for i in 6: limb([Vector3(0.10, 0.24 + i * 0.07, -0.18 + 0.03 * i), Vector3(0.175, 0.30 + i * 0.05, 0.08), Vector3(0.10, 0.24 + i * 0.07, 0.34 - 0.03 * i)], 0.005, 0.005, c[1], 3)
	limb([Vector3(0, 0.36, 0.40), Vector3(0, 0.32, 0.72)], 0.018, 0.002, shell, 4)
	for s: float in [-1.0, 1.0]:
		if o.has("trunk"): limb([Vector3(s * 0.03, 0.52, -0.42), Vector3(s * 0.04, 0.32, -0.52), Vector3(s * 0.05, 0.12, -0.42)], 0.030, 0.008, c[0], 5)
		limb([Vector3(s * 0.10, 0.62, -0.20), Vector3(s * 0.32, 0.86, -0.28)], 0.032, 0.020, c[0], 5)
		for i in 5: limb([Vector3(s * 0.32, 0.86, -0.28), Vector3(s * (0.42 + 0.06 * i), 1.10 - 0.07 * i, -0.38 + 0.12 * i)], 0.010, 0.002, c[0], 3)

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
	var dice := RandomNumberGenerator.new(); dice.seed = 4
	for i in 46:
		var a := dice.randf() * TAU; var l := dice.randf_range(0.35, 0.95)
		var d := Vector3(cos(a), 0, sin(a)) * dice.randf_range(0.10, 0.45)
		limb([Vector3(d.x * 0.2, 0, d.z * 0.2), Vector3(d.x * 0.5, l * 0.5, d.z * 0.6), Vector3(d.x * 1.1 + 0.1 * sin(i), l * 0.8, d.z), Vector3(d.x * 1.5, l * 0.72, d.z * 1.4 + 0.1)], 0.010, 0.005, (c[i % 3] as Color) * dice.randf_range(0.8, 1.2), 3)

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
	for h: float in [-1.0, 1.0]:
		ball(Vector3(0, 0.4 + h * 0.11, 0), Vector3(0.17, 0.10, 0.17), c[0], Basis(), 12)
		for i in 3:
			var a := TAU * i / 3 + h * 0.25
			var d := Vector3(cos(a), h * 0.32, sin(a))
			limb([Vector3(0, 0.4 + h * 0.12, 0) + d * 0.12, Vector3(0, 0.4 + h * 0.12, 0) + d * 0.46], 0.065, 0.018, c[1], 7)
			for j in 3: limb([Vector3(0, 0.4 + h * 0.12, 0) + d * 0.45, Vector3(0, 0.4 + h * 0.12, 0) + d * 0.52 + Vector3(0, 0.04 * (j - 1), 0)], 0.008, 0.001, c[2], 3)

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
	for i in 4:
		var d: Vector3 = [Vector3(0, 1, 0.1), Vector3(0.9, -0.35, 0.2), Vector3(-0.55, -0.35, 0.75), Vector3(-0.45, -0.35, -0.8)][i].normalized()
		var bend := Vector3(d.z, 0.3, -d.x) * (0.28 if o.has("bent") else 0.0)
		var pts := []
		for j in 7: pts.append(Vector3(0, 0.45, 0) + d * 0.5 * j / 6.0 + bend * pow(j / 6.0, 2.0) * 0.6)
		limb(pts, 0.050, 0.020, c[0], 8)
		for j in range(1, 6): ball(pts[j], Vector3.ONE * lerpf(0.054, 0.028, j / 6.0), c[1], Basis(), 7)
	ball(Vector3(0, 0.45, 0), Vector3.ONE * 0.07, c[2], Basis(), 9)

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
