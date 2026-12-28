class_name PlantLibrary
extends RefCounted
## Gives every plant and fungus species its own body: size, shape, bark, colour and place to grow.
## looks[species id] = {variants: [[ [mesh, material, basis], ... ], ...], scale, likes, patchy, ...}

var looks: Dictionary = {}
var litter: Array = []        ## things that are not one species: fallen branches, roots, dead leaves
var grain: ImageTexture
var _f: TreeFactory
var _painted: ShaderMaterial
var _bark: Dictionary = {}
var _color := load("res://assets/trees/leaf_cards_color.png")
var _normal := load("res://assets/trees/leaf_cards_normal.png")

## How thickly each group covers the ground (tries per m2), and how far away it is drawn.
const GROUND := {
	"grass": [4.2, 30.0], "leaves": [5.0, 48.0], "flowers": [0.22, 44.0], "fungi": [0.16, 15.0],
	"fruit": [0.35, 16.0], "waterplants": [0.45, 55.0],
}
const PLANT := preload("res://world/plant.gdshader")
const TRUNK := preload("res://world/trunk.gdshader")
const TEX := "res://assets/textures/%s.jpg"
const SHADE := Vector3(1.0, 0.9, 0.3)   ## likes: forest, flooded forest, clearing

func _init(web: FoodWeb, world_seed: int) -> void:
	_f = TreeFactory.new(world_seed)
	var n := FastNoiseLite.new()
	n.seed = world_seed
	n.frequency = 0.012
	n.fractal_octaves = 5
	var img := n.get_seamless_image(512, 512)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	_painted = _leaf_material(_color, _normal, 0.6)
	_painted.set_shader_parameter("painted", true)
	var saplings := []
	for i in 7: saplings.append(_f.tree(_f.rng.randf_range(0.03, 0.09), _f.rng.randf_range(4, 11), 0.0, _f.rng.randf_range(1.0, 2.2), 40, 1.25))
	for g: String in ["canopy", "treefruit"]:
		for k: Dictionary in web.kinds_of(g): _tree_species(k, saplings[_f.rng.randi() % saplings.size()])
	for k: Dictionary in web.kinds_of("grass"): _grass_species(k)
	for k: Dictionary in web.kinds_of("leaves"): _leaf_species(k)
	for k: Dictionary in web.kinds_of("flowers"): _flower_species(k)
	for k: Dictionary in web.kinds_of("waterplants"): _water_species(k)
	for k: Dictionary in web.kinds_of("fungi"): _fungus_species(k)
	for k: Dictionary in web.kinds_of("fruit"):
		var c := Color.from_hsv(k.hue, 0.78, 0.42).srgb_to_linear()
		var s: float = k.size
		var v := []
		for i in 3: v.append([[_f.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.006) * s, Vector2(0.025, 0.022) * s, Vector2(0.019, 0.040) * s, Vector2(0.0, 0.048) * s], 12, 0.25), _solid(c, 0.35), Basis.IDENTITY]])
		_look(k.id, v, Vector2(0.75, 1.3), Vector3(1.0, 0.8, 0.2), 0.95, {"tilt": 1.0, "sink": 0.012})
	_litter()

func _look(id: String, variants: Array, sc: Vector2, likes: Vector3, patchy: float, more := {}) -> Dictionary:
	var l := {"variants": variants, "scale": sc, "likes": likes, "patchy": patchy, "tilt": 0.14, "sink": 0.0, "bank": false, "age": 0.0, "on_trees": false, "noise": absi(hash(id)) % 5000}
	l.merge(more, true)
	if id != "": looks[id] = l
	return l

func green(hue: float, value := 0.42, sat := 0.62) -> Color:
	return Color.from_hsv(hue - 0.035, sat, value).srgb_to_linear()

func _tone(hue: float) -> Vector3:
	var a := Color.from_hsv(hue, 0.45, 1.0).srgb_to_linear()
	var b := Color.from_hsv(0.28, 0.45, 1.0).srgb_to_linear()
	return Vector3(a.r / b.r, a.g / b.g, a.b / b.b)

func _tree_species(k: Dictionary, sap: Dictionary) -> void:
	var r: float = k.get("r", 0.3)
	var h: float = minf(k.h, 38.0)
	var crown: Material
	var t: Dictionary
	if k.has("palm"):
		t = _f.palm(h, r, k.has("fan"), k.has("stilt"), green(k.hue, 0.40, 0.66))
		crown = _painted.duplicate()
		crown.set_shader_parameter("height_m", 2.0)
		crown.set_shader_parameter("canopy", true)
	else:
		var card := _f.rng.randf_range(2.3, 4.1) * clampf(h / 24.0, 0.45, 1.15)
		var spread := clampf(h * _f.rng.randf_range(0.17, 0.27), 1.6, 9.0)
		t = _f.tree(r, h, k.get("butt", 0.2) * 0.9, spread, clampi(int(150.0 * spread * spread / (card * card * 3.4)), 70, 240), card)
		crown = _leaf_material(_color, _normal, 1.0)
		crown.set_shader_parameter("canopy", true)
		var tone := _tone(k.hue) * _f.rng.randf_range(0.82, 1.15)
		if k.get("flower", "") == "pink": tone = Vector3(7.0, 1.5, 7.5)
		elif k.get("flower", "") == "red": tone *= Vector3(1.9, 0.9, 0.9)
		crown.set_shader_parameter("tone", tone)
	var bark := _bark_material(k.get("bark", "grey"))
	var l := _look(k.id, [[[t.trunk, bark, Basis.IDENTITY], [t.crown, crown, Basis.IDENTITY]]], Vector2(0.72, 1.25), Vector3.ONE, 0.0)
	l.merge({"radius": r, "height": h, "buttress": k.get("butt", 0.0), "palm": k.has("palm"), "perches": t.perches})
	if not k.has("palm"): l["young"] = [[sap.trunk, bark, Basis.IDENTITY], [sap.crown, crown, Basis.IDENTITY]]; l["young_radius"] = sap.radius; l["young_perches"] = sap.perches

func _bark_material(kind: String) -> ShaderMaterial:
	if not _bark.has(kind):
		var set: Array = {"grey": ["japanese_camphor_bark", Color(0.74, 0.72, 0.68)], "pale": ["japanese_camphor_bark", Color(1.02, 0.98, 0.88)], "dark": ["bark_brown_02", Color(0.55, 0.50, 0.45)],
			"red": ["bark_brown_02", Color(0.95, 0.68, 0.52)], "green": ["japanese_camphor_bark", Color(0.72, 0.80, 0.50)]}[kind]
		var m := ShaderMaterial.new()
		m.shader = TRUNK
		m.set_shader_parameter("bark", load(TEX % (set[0] + "_diff")))
		m.set_shader_parameter("bark_n", load(TEX % (set[0] + "_nor")))
		m.set_shader_parameter("moss", load(TEX % "moss_wood_diff"))
		m.set_shader_parameter("grain", grain)
		m.set_shader_parameter("bark_tint", set[1])
		_bark[kind] = m
	return _bark[kind]

func _paint(height: float, shine := 0.0) -> ShaderMaterial:
	var m := _painted.duplicate()
	m.set_shader_parameter("height_m", height)
	m.set_shader_parameter("shine", shine)
	return m

func _grass_species(k: Dictionary) -> void:
	var v := []
	var m := _paint(k.h)
	for i in 3: v.append([[_f.grass(k.h * _f.rng.randf_range(0.88, 1.0) if i > 0 else k.h, k.w, green(k.hue, 0.44)), m, Basis.IDENTITY]])
	var shade: bool = k.id in ["olyra_latifolia", "pariana_radiciflora", "scleria_secans"]
	var bank: bool = k.id in ["gynerium_sagittatum", "paspalum_repens", "oryza_glumaepatula", "guadua_weberbaueri"]
	_look(k.id, v, Vector2(0.6, 1.35), Vector3(0.28, 0.22, 0.6) if shade else Vector3(0.05, 0.14, 1.5), 0.75, {"bank": bank, "thin": clampf(0.5 / k.h, 0.05, 1.0)})

func _leaf_species(k: Dictionary) -> void:
	# [source scan or drawn body, size beside the source, patchiness, how often it takes hold]
	var body: Array = {
		"dieffenbachia_seguine": ["calathea_orbifolia_01", 1.7, 0.7, 0.5], "monstera_adansonii": ["anthurium_botany_01", 1.7, 0.7, 0.5],
		"goeppertia_lutea": ["banana", 1.8, 0.8, 0.12], "goeppertia_orbifolia": ["calathea_orbifolia_01", 1.1, 0.8, 0.6],
		"syngonium_podophyllum": ["anthurium_botany_01", 0.8, 0.6, 1.0], "piper_aduncum": ["candles", 2.2, 0.6, 0.18],
		"anthurium_clavigerum": ["anthurium_botany_01", 2.4, 0.5, 0.25], "anthurium_ernestii": ["nest", 0.9, 0.5, 0.3],
		"cyathea_microdonta": ["treefern", 3.0, 0.6, 0.05], "adiantum_latifolium": ["fern_02", 0.8, 0.5, 1.0],
		"selaginella_exaltata": ["weed_plant_02", 1.6, 0.8, 1.0], "duroia_hirsuta": ["candles", 3.4, 0.9, 0.06],
		"miconia_crenata": ["shrub_03", 1.5, 0.7, 0.6], "renealmia_alpinia": ["banana", 2.4, 0.7, 0.1],
		"pachira_aquatica": ["pachira_aquatica_01", 1.4, 0.5, 0.2],
	}.get(k.id, ["fern_02", 1.0, 0.5, 0.5])
	var v := []
	var size := Vector2(0.6, 1.5) * float(body[1])
	if body[0] is String and ResourceLoader.exists("res://assets/plants/%s/%s.gltf" % [body[0], body[0]]): v = _scan(body[0], 0.45, false, _tone(k.hue))
	elif body[0] == "treefern":
		for i in 2:
			var t := _f.palm(_f.rng.randf_range(1.2, 2.6), 0.07, false, false, green(k.hue, 0.42))
			v.append([[t.trunk, _bark_material("dark"), Basis.IDENTITY], [t.crown, _paint(3.0), Basis.IDENTITY]])
		size = Vector2(0.7, 1.4)
	else:
		for i in 3: v.append([[_f.herb(body[0], body[1], green(k.hue, 0.40), green(0.16, 0.7, 0.4)), _paint(body[1]), Basis.IDENTITY]])
		size = Vector2(0.6, 1.25)
	_look(k.id, v, size, SHADE if k.id != "miconia_crenata" else Vector3(0.4, 0.4, 1.0), body[2], {"thin": body[3]})

func _flower_species(k: Dictionary) -> void:
	var style: String = {"heliconia_rostrata": "heliconia_down", "heliconia_bihai": "heliconia_up", "palicourea_elata": "lips", "passiflora_coccinea": "star", "aristolochia_gigantea": "pipe",
		"cattleya_violacea": "orchid", "vanilla_pompona": "orchid", "coryanthes_speciosa": "orchid", "aechmea_bromeliifolia": "rosette", "lutheria_splendens": "rosette", "costus_scaber": "spire",
		"brugmansia_suaveolens": "trumpet", "combretum_rotundifolium": "brush", "pachystachys_coccinea": "spire"}.get(k.id, "star")
	var v := []
	for i in 3: v.append([[_f.herb(style, k.h, green(0.29, 0.38), Color.from_hsv(k.hue, 0.90, 0.68).srgb_to_linear()), _paint(k.h), Basis.IDENTITY]])
	_look(k.id, v, Vector2(0.7, 1.25), Vector3(0.7, 1.0, 1.0), 0.5, {"on_trees": style in ["orchid", "rosette"]})

func _water_species(k: Dictionary) -> void:
	var style: String = {"victoria_amazonica": "pad", "pontederia_crassipes": "hyacinth", "pistia_stratiotes": "lettuce", "salvinia_auriculata": "mat", "limnobium_laevigatum": "mat", "azolla_filiculoides": "mat"}.get(k.id, "sword")
	var v := []
	for i in 3: v.append([[_f.water_plant(style, k.size, green(k.hue, 0.45)), _paint(maxf(k.size, 0.4)), Basis.IDENTITY]])
	_look(k.id, v, Vector2(0.7, 1.4), Vector3.ONE, 0.96, {"tilt": 0.0, "thin": 0.12 if style == "pad" else 1.0})

func _fungus_species(k: Dictionary) -> void:
	var style: String = {"cookeina_speciosa": "cup", "phallus_indusiatus": "veil", "ophiocordyceps_camponoti-atricipis": "spike", "pleurotus_djamor": "shelf", "trametes_versicolor": "shelf", "ramaria_cyanocephala": "coral", "marasmius_crinis-equi": "hair"}.get(k.id, "cap")
	var glow := 0.35 if k.id == "mycena_lacrimans" else 0.0
	var v := []
	for i in 3: v.append([[_f.mushroom(style, k.size, Color.from_hsv(k.hue, 0.68, 0.72).srgb_to_linear()), _paint(9.0, glow), Basis.IDENTITY]])
	_look(k.id, v, Vector2(0.7, 1.5), Vector3(1.0, 0.8, 0.1), 0.9)

func _litter() -> void:
	#             density, reach
	for q: Array in [["dry_branches_medium_01", 0.05, 30.0, Vector2(0.5, 1.3), 0.05], ["root_cluster_02", 0.014, 26.0, Vector2(0.7, 1.7), 0.05], ["dead_tree_trunk_02", 0.0016, 70.0, Vector2(0.7, 1.4), 0.08]]:
		var l := _look("", _scan(q[0], 9.0, true, Vector3.ONE), q[3], Vector3(1.0, 0.8, 0.6), 0.3, {"tilt": 0.35, "sink": q[4]})
		l.merge({"density": q[1], "reach": q[2]})
		litter.append(l)
	var dry := []
	var m := _leaf_material(_color, _normal, 9.0)
	m.set_shader_parameter("cut", 0.02)
	for i in 6: dry.append([[_f.dead_leaf(), m, Basis.IDENTITY]])
	litter.append(_look("", dry, Vector2(0.7, 2.1), Vector3(1.0, 0.7, 0.5), 0.2, {"age": 0.92, "density": 2.4, "reach": 15.0, "tilt": 0.3}))
	var mound := []
	for i in 3: mound.append([[_f.lathe([Vector2(0.42, -0.1), Vector2(0.38, 0.15), Vector2(0.30, 0.45), Vector2(0.20, 0.75), Vector2(0.08, 0.95), Vector2(0.0, 1.0)], 22, 1.1), _solid(Color(0.10, 0.055, 0.03), 0.95), Basis.IDENTITY]])
	litter.append(_look("", mound, Vector2(0.4, 1.2), Vector3(0.8, 0.0, 1.5), 0.4, {"density": 0.003, "reach": 50.0}))
	litter[-1]["needs"] = "termites"

func _leaf_material(color: Texture2D, normal: Texture2D, height: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLANT
	m.set_shader_parameter("tex", color)
	m.set_shader_parameter("nor", normal)
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("height_m", height)
	return m

func _solid(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.linear_to_srgb()
	m.roughness = rough
	return m

func _scan(name: String, height: float, wood: bool, tone: Vector3) -> Array:
	var scene: Node = (load("res://assets/plants/%s/%s.gltf" % [name, name]) as PackedScene).instantiate()
	var groups := {}
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var key := str(mi.transform.origin.snapped(Vector3.ONE * 0.05))
		if not groups.has(key): groups[key] = []
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mat: Material = src
		if not wood and "bark" not in mi.name:
			mat = _leaf_material(src.albedo_texture, src.normal_texture, height)
			mat.set_shader_parameter("tone", tone)
		groups[key].append([mi.mesh, mat, mi.transform.basis])
	scene.free()
	return groups.values()
