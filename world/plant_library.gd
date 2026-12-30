class_name PlantLibrary
extends RefCounted
## Gives every plant and fungus species its own body: size, shape, bark, colour and place to grow.
## looks[species id] = {variants, far, scale, likes, patchy, ...}
## variants[i] = parts of one body seen close by: [mesh, material, basis]
## far[i] = the same body, lighter, as mesh arrays: [arrays, kind]. The forest melts these into a few large
## meshes per square, one for each kind of surface (see Bake), so the computer has little to draw.
## Trees have trees[i] = {levels, rings, ...} from TreeFactory instead.

var looks: Dictionary = {}
var litter: Array = []        ## things that are not one species: fallen branches, roots, dead leaves
var grain: ImageTexture
var _f: TreeFactory
var surfaces: Dictionary = {}  ## kind -> material of the melted meshes
var _scans: ScanSet = load("res://assets/plants/scans.res")
var _made: Dictionary = {}

## How thickly each group covers the ground (tries per m2), and how far away it is drawn.
const GROUND := {
	"grass": [4.2, 30.0], "leaves": [5.0, 48.0], "flowers": [0.22, 44.0], "fungi": [0.16, 15.0],
	"fruit": [0.35, 16.0], "waterplants": [0.45, 55.0],
}
const PAINTED := preload("res://world/plant_painted.gdshader")
## Which leaves a tree carries: [row in sprays.png, columns, flat crown, twig length m]
## What the fruit trees bear: colour, radius in metres, how many, where
const FRUIT := {"euterpe_precatoria": [Color(0.030, 0.010, 0.040), 0.010], "mauritia_flexuosa": [Color(0.22, 0.045, 0.015), 0.026], "bactris_gasipaes": [Color(0.50, 0.13, 0.015), 0.022],
	"oenocarpus_bataua": [Color(0.045, 0.012, 0.045), 0.017], "astrocaryum_murumuru": [Color(0.20, 0.11, 0.035), 0.024],
	"pourouma_cecropiifolia": [Color(0.12, 0.04, 0.22), 0.028, 60, "twig"], "theobroma_cacao": [Color(0.81, 0.27, 0.018), 0.050, 12, "trunk"], "theobroma_grandiflorum": [Color(0.32, 0.138, 0.054), 0.070, 14, "twig"],
	"spondias_mombin": [Color(0.89, 0.48, 0.02), 0.026, 70, "twig"], "ficus_insipida": [Color(0.58, 0.21, 0.065), 0.028, 70, "twig"], "pouteria_caimito": [Color(0.89, 0.55, 0.036), 0.042, 34, "twig"], "annona_montana": [Color(0.30, 0.50, 0.12), 0.075, 14, "twig"]}
const LEAVES := {
	"ceiba_pentandra": [2, [0, 2], true, 1.5], "cecropia_sciadophylla": [2, [1, 3], true, 1.7], "ochroma_pyramidale": [2, [3], false, 1.6], "pourouma_cecropiifolia": [2, [1, 3], false, 1.6],
	"swietenia_macrophylla": [1, [0, 2], false, 1.4], "copaifera_langsdorffii": [1, [1, 3], false, 1.2], "dipteryx_odorata": [1, [2], false, 1.4], "carapa_guianensis": [1, [2, 0], false, 1.6],
	"inga_edulis": [1, [2, 3], true, 1.4], "protium_heptaphyllum": [1, [3, 0], false, 1.3], "hymenaea_courbaril": [1, [3], false, 1.3], "spondias_mombin": [1, [0, 1], true, 1.4],
	"dinizia_excelsa": [3, [0, 1], true, 1.3], "bertholletia_excelsa": [0, [2], false, 1.5], "ficus_nymphaeifolia": [0, [0, 1], true, 1.5], "ficus_insipida": [0, [2, 0], true, 1.4],
	"theobroma_cacao": [0, [2], false, 1.5], "theobroma_grandiflorum": [0, [2, 0], false, 1.6], "virola_surinamensis": [0, [2, 3], true, 1.3],
}
const TEX := "res://assets/textures/%s.jpg"
const SHADE := Vector3(1.0, 0.9, 0.3)   ## likes: forest, flooded forest, clearing

static var _ready_made: Dictionary = {}
## The same forest needs its plants only once, however often a world is built.
static func of(web: FoodWeb, world_seed: int) -> PlantLibrary:
	var l := start(web, world_seed)
	while l.work(): pass
	return l
## The same, but made in small steps with work(), so a loading picture can move meanwhile.
static func start(web: FoodWeb, world_seed: int) -> PlantLibrary:
	if not _ready_made.has(world_seed): _ready_made = {world_seed: PlantLibrary.new(web, world_seed)}
	return _ready_made[world_seed]
static func forget() -> void: _ready_made = {}

var _todo: Array = []
var _all := 1
var _seed := 0
func done() -> float: return 1.0 - float(_todo.size()) / _all
## One more species. False when nothing is left to do.
func work() -> bool:
	if not _todo.is_empty(): (_todo.pop_front() as Callable).call()
	return not _todo.is_empty()

func _init(web: FoodWeb, world_seed: int) -> void:
	_f = TreeFactory.new(world_seed)
	_seed = world_seed
	_todo.append(_first)
	for g: String in ["canopy", "treefruit"]: for k: Dictionary in web.kinds_of(g): _todo.append(_tree_species.bind(k))
	for x: Array in [["grass", _grass_species], ["leaves", _leaf_species], ["flowers", _flower_species], ["waterplants", _water_species], ["fungi", _fungus_species], ["fruit", _fruit_species]]:
		for k: Dictionary in web.kinds_of(x[0]): _todo.append((x[1] as Callable).bind(k))
	_todo.append(_litter)
	_all = _todo.size()

func _first() -> void:
	var n := FastNoiseLite.new()
	n.seed = _seed
	n.frequency = 0.012
	n.fractal_octaves = 5
	var img := n.get_seamless_image(512, 512)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	surfaces["painted"] = _stuff("plant_painted_far")
	surfaces["crown"] = _stuff("crown", {"tex": load("res://assets/trees/sprays.png")})
	surfaces["fronds"] = _stuff("crown_painted")

func _fruit_species(k: Dictionary) -> void:
	var v := []
	for i in 3: v.append(_drawn(func() -> ArrayMesh: return _f.fallen_fruit(k.id, k.size, i), 0.05))
	_look(k.id, v, Vector2(0.75, 1.3), Vector3(1.0, 0.8, 0.2), 0.95, {"tilt": 1.0, "sink": 0.012})

func _look(id: String, variants: Array, sc: Vector2, likes: Vector3, patchy: float, more := {}) -> Dictionary:
	var l := {"variants": variants.map(func(v: Array) -> Array: return v.map(func(p: Dictionary) -> Array: return [p.mesh, p.mat, p.basis])),
		"far": variants.map(func(v: Array) -> Array: return v.map(func(p: Dictionary) -> Array: return [p.far, p.kind])), "tone": Color(0.5, 0.5, 0.5), "tall": 1.0, "grows": "", "solid": false, "flat": false,
		"scale": sc, "likes": likes, "patchy": patchy, "tilt": 0.14, "sink": 0.0, "bank": false, "age": 0.0, "on_trees": false, "noise": absi(hash(id)) % 5000}
	# from a few steps away the heaviest plants lose corners nobody can see
	l["mid"] = l.far.map(func(v: Array) -> Array: return v.map(func(p: Array) -> Array: return [_coarse(p[0], 0.026, 900), p[1]]))
	l["sparse"] = l.far.map(func(v: Array) -> Array: return v.map(func(p: Array) -> Array: return [_thin(p[0]), p[1]]))
	if not variants.is_empty():
		var box := AABB()
		for p: Dictionary in variants[0]: box = box.merge(p.mesh.get_aabb())
		l["box"] = box
		l.tall = box.end.y
	l.merge(more, true)
	if id != "": looks[id] = l
	return l

## For plants more than 24 m away: every third leaf, but larger, so the plant keeps its body and its colour.
static func _thin(a: Array) -> Array:
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if ix.size() < 300: return a
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	# which corners hang together: one leaf, one stem
	var root := PackedInt32Array()
	root.resize(v.size())
	for i in root.size(): root[i] = i
	for i in range(0, ix.size(), 3):
		var r := [0, 0, 0]
		for c in 3:
			var x := ix[i + c]
			while root[x] != x:
				root[x] = root[root[x]]
				x = root[x]
			r[c] = x
		var low: int = mini(r[0], mini(r[1], r[2]))
		for x: int in r: root[x] = low
	var number := {}             # piece -> its number
	var of := PackedInt32Array()
	of.resize(v.size())
	for i in v.size():
		var x := i
		while root[x] != x: x = root[x]
		of[i] = number.get_or_add(x, number.size())
	if number.size() < 6: return _coarse(a)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var mid := PackedVector3Array(); mid.resize(number.size())
	var many := PackedInt32Array(); many.resize(number.size())
	var all := AABB(v[0], Vector3.ZERO)
	var boxes := {}
	for i in v.size():
		# Enlarge a blade about its petiole, so the base remains where it
		# joined the stem. Other pieces still expand around their centres.
		if uv[i].x < 18.0 or uv[i].y == 0.0:
			mid[of[i]] += v[i]
			many[of[i]] += 1
		all = all.expand(v[i])
		boxes[of[i]] = (boxes[of[i]] as AABB).expand(v[i]) if boxes.has(of[i]) else AABB(v[i], Vector3.ZERO)
	# small leaves grow by 1.62; a blade or stem nearly as long as the plant stays as it is
	var tall := all.get_longest_axis_size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var take := PackedInt32Array()
	var j := PackedInt32Array()
	var nv := PackedVector3Array()
	var now := PackedInt32Array(); now.resize(v.size()); now.fill(-1)
	for i in ix:
		var piece: AABB = boxes[of[i]]
		var long := piece.get_longest_axis_size() / tall
		# the outermost leaves stay, so the plant is as wide and as high as before
		var rim := piece.position.x <= all.position.x or piece.position.z <= all.position.z or piece.end.x >= all.end.x or piece.end.y >= all.end.y or piece.end.z >= all.end.z
		var support := uv[i].x == TreeFactory.SUPPORT_U
		if not support and of[i] % 3 != 0 and long < 0.75 and not rim: continue
		if now[i] < 0:
			now[i] = take.size()
			take.append(i)
			if support or many[of[i]] == 0 or (uv[i].x >= 18.0 and uv[i].y == 0.0):
				nv.append(v[i])
			else:
				var m: Vector3 = mid[of[i]] / many[of[i]]
				var growth := clampf(0.5 / maxf(long, 0.01), 1.0, 1.62)
				if uv[i].x >= 18.0: growth = minf(growth, 1.24)
				nv.append(m + (v[i] - m) * growth)
		j.append(now[i])
	out[Mesh.ARRAY_VERTEX] = nv
	out[Mesh.ARRAY_INDEX] = j
	for what: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var from: Variant = a[what]
		if from == null: continue
		var to: Variant = from.duplicate()
		to.resize(take.size())
		for i in take.size(): to[i] = from[take[i]]
		out[what] = to
	return _coarse(out)

## Corners that lie close together become one; what is left without a surface goes away.
static func _coarse(a: Array, size := 0.055, from := 750) -> Array:
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if ix.size() < from: return a
	var box := AABB(v[0], Vector3.ZERO)
	for p in v: box = box.expand(p)
	var cell := box.get_longest_axis_size() * size
	var at := {}
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var first := PackedInt32Array()
	var to := PackedInt32Array(); to.resize(v.size())
	for i in v.size():
		# A twig can be thinner than one cell. Welding its rim into one
		# point would erase the entire link between a branch and its leaf.
		if uv[i].x == TreeFactory.SUPPORT_U:
			to[i] = first.size()
			first.append(i)
			continue
		var k := Vector3i((v[i] / cell).round())
		if not at.has(k):
			at[k] = first.size()
			first.append(i)
		to[i] = at[k]
	var j := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var x := to[ix[i]]; var y := to[ix[i + 1]]; var z := to[ix[i + 2]]
		if x != y and y != z and x != z: j.append_array([x, y, z])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_INDEX] = j
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		if a[what] == null: continue
		var few: Variant = a[what].duplicate()
		few.resize(first.size())
		for i in first.size(): few[i] = a[what][first[i]]
		out[what] = few
	return out

func green(hue: float, value := 0.42, sat := 0.62) -> Color:
	return Color.from_hsv(hue - 0.035, sat, value).srgb_to_linear()

func _tone(hue: float) -> Color:
	var a := Color.from_hsv(hue, 0.45, 1.0).srgb_to_linear()
	var b := Color.from_hsv(0.28, 0.45, 1.0).srgb_to_linear()
	return Color(minf(a.r / b.r, 2.0), minf(a.g / b.g, 2.0), minf(a.b / b.b, 2.0))

func _tree_species(k: Dictionary) -> void:
	var r: float = k.get("r", 0.3)
	var h: float = minf(k.h, 38.0)
	var bark: Array = {"grey": ["japanese_camphor_bark", Color(0.74, 0.72, 0.68)], "pale": ["japanese_camphor_bark", Color(1.02, 0.98, 0.88)], "dark": ["bark_brown_02", Color(0.55, 0.50, 0.45)],
		"red": ["bark_brown_02", Color(0.95, 0.68, 0.52)], "green": ["japanese_camphor_bark", Color(0.72, 0.80, 0.50)]}[k.get("bark", "grey")]
	var kind := "bark:" + str(bark[0])
	if not surfaces.has(kind): surfaces[kind] = _stuff("trunk", {"bark": load(TEX % (bark[0] + "_diff")), "bark_n": load(TEX % (bark[0] + "_nor")), "moss": load(TEX % "moss_wood_diff")})
	var grown := []; var young := []
	if k.has("palm"):
		for i in 2: grown.append(_f.palm(h * _f.rng.randf_range(0.9, 1.05), r, k.has("fan"), k.has("stilt"), green(k.hue, 0.40, 0.66), FRUIT.get(k.id, []), k.id))
	else:
		var way: Array = LEAVES.get(k.id, [0, [0, 1, 3], false, 1.35])
		var tone := _tone(k.hue) * _f.rng.randf_range(0.86, 1.14)
		var flower: String = k.get("flower", "")
		var how := {"r": r, "H": h, "butt": k.get("butt", 0.0) * 0.9 if k.get("butt", 0.0) > 0.2 else 0.0, "leaf": way[0], "cols": way[1], "flat": way[2], "twig": way[3], "tint": tone,
			"bloom": {"pink": 0.8, "red": 0.16}.get(flower, 0.0), "bloom_tint": Color(1.0, 0.45, 0.85) if flower == "pink" else Color(1.1, 0.16, 0.10)}
		if TreeFactory.CANOPY.has(k.id):
			how["species"] = k.id
			how["bark_tint"] = bark[1] * 0.5
		if FRUIT.has(k.id):
			how["fruit"] = FRUIT[k.id] + [k.id]
			how["spray"] = {
				"pourouma_cecropiifolia": Vector3(1.36, 0.18, 1.31),
				"theobroma_cacao": Vector3(1.38, 0.24, 1.18),
				"theobroma_grandiflorum": Vector3(1.38, 0.22, 1.34),
				"spondias_mombin": Vector3(1.38, 0.16, 1.19),
				"ficus_insipida": Vector3(1.72, 0.29, 1.42),
				"pouteria_caimito": Vector3(1.46, 0.21, 1.23),
				"annona_montana": Vector3(1.54, 0.22, 1.30),
			}[k.id]
		for i in 2:
			how["spread"] = clampf(h * _f.rng.randf_range(0.17, 0.27), 1.6, 8.5)
			how["clear"] = _f.rng.randf_range(0.48, 0.66)
			grown.append(_f.tree(how))
		how.erase("fruit")
		if FRUIT.has(k.id): how.erase("spray")
		how.merge({"r": _f.rng.randf_range(0.03, 0.08), "H": _f.rng.randf_range(4, 10), "butt": 0.0, "spread": _f.rng.randf_range(0.9, 1.7), "clear": 0.3, "bloom": 0.0, "twig": 0.62}, true)
		young.append(_f.tree(how))
	var l := _look(k.id, [], Vector2(0.72, 1.25), Vector3.ONE, 0.0)
	l.merge({"radius": r, "height": h, "buttress": k.get("butt", 0.0), "palm": k.has("palm"), "stilt": k.has("stilt"), "trees": grown, "young": young, "bark": kind, "bark_tint": bark[1] * 0.5, "crown": "fronds" if k.has("palm") else "crown"})

## One of the forest's own materials.
func _stuff(shader: String, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/%s.gdshader" % shader)
	m.set_shader_parameter("grain", grain)
	for k: String in more: m.set_shader_parameter(k, more[k])
	return m

func _paint(height: float, shine := 0.0) -> ShaderMaterial:
	var key := "%.2f %.2f" % [height, shine]
	if not _made.has(key): _made[key] = _stuff("plant_painted", {"height_m": height, "shine": shine})
	return _made[key]

## A body made by the plant maker, twice from the same dice: full, and with fewer pieces for far away.
func _drawn(make: Callable, height: float, shine := 0.0) -> Array:
	var dice := _f.rng.state
	var near: ArrayMesh = make.call()
	var after := _f.rng.state
	_f.rng.state = dice
	_f.detail = 0.3
	var st := SurfaceTool.new()
	st.create_from(make.call(), 0)
	st.index()
	_f.detail = 1.0
	_f.rng.state = after
	var far := st.commit_to_arrays()
	var c: PackedColorArray = far[Mesh.ARRAY_COLOR]
	for i in c.size(): c[i].a = 1.0 - shine      # the melted mesh carries the glow in its alpha
	far[Mesh.ARRAY_COLOR] = c
	return [{"mesh": near, "mat": _paint(height, shine), "basis": Basis.IDENTITY, "far": far, "kind": "painted"}]

const Understory := preload("res://world/understory.gd")

func _grass_species(k: Dictionary) -> void:
	var v := []
	var tuft := Understory.new(_f, green(k.hue, 0.545))
	for i in 3:
		var h: float = k.h * _f.rng.randf_range(0.88, 1.0) if i > 0 else k.h
		v.append(_drawn(func() -> ArrayMesh: return tuft.grass(k, h), k.h))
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
		"pachira_aquatica": ["sapling", 1.4, 0.5, 0.2],
	}.get(k.id, ["fern_02", 1.0, 0.5, 0.5])
	var v := []
	var size := Vector2(0.6, 1.5) * float(body[1])
	var colour := green(k.hue, 0.555)
	if k.id == "pachira_aquatica":
		# A wild sapling has a single trunk. Keep the four sizes and the scan's scale.
		for i in 4: v.append(_drawn(func() -> ArrayMesh: return _f.money_tree(i), 1.3))
	elif _scans.sets.has(body[0]):
		# Reuse the scan's individual height and variant count so the forest
		# keeps the same plant in each spot, even for a new shape.
		var variants: Array = _scans.sets[body[0]]
		if k.id == "goeppertia_orbifolia": v = _scan(body[0], 0.45)
		for i in variants.size():
			var tall := 0.0
			for p: Dictionary in variants[i]: tall = maxf(tall, p.near.get_aabb().end.y)
			var plant := Understory.new(_f, colour, 0.43 + i * 2.4)
			var parts := _drawn(func() -> ArrayMesh: return plant.foliage(k.id, tall), tall)
			if k.id == "goeppertia_orbifolia": v[i].append_array(parts)
			else: v.append(parts)
	elif body[0] == "treefern":
		var fern := Understory.new(_f, colour)
		for i in 2:
			var tall := _f.rng.randf_range(1.2, 2.6)
			v.append(_drawn(func() -> ArrayMesh: return fern.tree_fern(tall), 3.0))
		size = Vector2(0.7, 1.4)
	else:
		for i in 3:
			var plant := Understory.new(_f, colour, 0.55 + i * 2.4)
			if body[0] == "banana":
				v.append(_drawn(func() -> ArrayMesh: return plant.clump(k.id, body[1]), body[1]))
			elif body[0] == "nest":
				v.append(_drawn(func() -> ArrayMesh: return plant.foliage(k.id, body[1]), body[1]))
			else:
				v.append(_drawn(func() -> ArrayMesh: return plant.shrub(k.id, body[1]), body[1]))
		size = Vector2(0.6, 1.25)
	_look(k.id, v, size, SHADE if k.id != "miconia_crenata" else Vector3(0.4, 0.4, 1.0), body[2], {"thin": body[3], "tone": _tone(k.hue) * 0.5})

func _flower_species(k: Dictionary) -> void:
	var style: String = {"heliconia_rostrata": "heliconia_down", "heliconia_bihai": "heliconia_up", "palicourea_elata": "lips", "passiflora_coccinea": "star", "aristolochia_gigantea": "pipe",
		"cattleya_violacea": "orchid", "vanilla_pompona": "orchid", "coryanthes_speciosa": "orchid", "aechmea_bromeliifolia": "rosette", "lutheria_splendens": "rosette", "costus_scaber": "spire",
		"brugmansia_suaveolens": "trumpet", "combretum_rotundifolium": "brush", "pachystachys_coccinea": "spire"}.get(k.id, "star")
	var v := []
	for i in 3: v.append(_drawn(func() -> ArrayMesh: return _f.herb(style, k.h, green(0.29, 0.43), Color.from_hsv(k.hue, 0.90, 0.75).srgb_to_linear(), k.id), k.h))
	_look(k.id, v, Vector2(0.7, 1.25), Vector3(0.7, 1.0, 1.0), 0.5, {"on_trees": style in ["orchid", "rosette"]})

func _water_species(k: Dictionary) -> void:
	var style: String = {"victoria_amazonica": "pad", "pontederia_crassipes": "hyacinth", "pistia_stratiotes": "lettuce", "salvinia_auriculata": "fern", "limnobium_laevigatum": "sponge", "azolla_filiculoides": "azolla", "cabomba_aquatica": "fan"}.get(k.id, "sword")
	var v := []
	for i in 3: v.append(_drawn(func() -> ArrayMesh: return _f.water_plant(style, k.size, green(k.hue, 0.45)), maxf(k.size, 0.4)))
	_look(k.id, v, Vector2(0.7, 1.4), Vector3.ONE, 0.96, {"tilt": 0.0, "rooted": style in ["fan", "sword"], "thin": 0.12 if style == "pad" else 1.0})

func _fungus_species(k: Dictionary) -> void:
	var style: String = {"cookeina_speciosa": "cup", "phallus_indusiatus": "veil", "ophiocordyceps_camponoti-atricipis": "zombie", "pleurotus_djamor": "oyster", "mycena_lacrimans": "bell", "leucoagaricus_gongylophorus": "garden", "trametes_versicolor": "shelf", "ramaria_cyanocephala": "coral", "marasmius_crinis-equi": "hair"}.get(k.id, "cap")
	var glow := 0.35 if k.id == "mycena_lacrimans" else 0.0
	var v := []
	for i in 4: v.append(_drawn(func() -> ArrayMesh: return _f.mushroom(style, k.size, Color.from_hsv(k.hue, 0.68, 0.72).srgb_to_linear()), 9.0, glow))
	# these eat wood: shelves only ever grow on it, cups mostly
	_look(k.id, v, Vector2(0.7, 1.4), Vector3(1.0, 0.8, 0.1), 0.0 if style in ["shelf", "oyster"] else 0.9, {"grows": {"shelf": "wood", "oyster": "wood", "cup": "log"}.get(style, ""), "tilt": 0.05})

func _litter() -> void:
	#             density, reach
	for q: Array in [["dry_branches_medium_01", 0.05, 30.0, Vector2(0.5, 1.3), 0.10], ["root_cluster_02", 0.014, 26.0, Vector2(0.7, 1.7), 0.16], ["dead_tree_trunk_02", 0.0016, 70.0, Vector2(0.7, 1.4), 0.14]]:
		var l := _look("", _scan(q[0], 9.0), q[3], Vector3(1.0, 0.8, 0.6), 0.3, {"sink": q[4], "solid": true, "name": q[0]})
		l.merge({"density": q[1], "reach": q[2]})
		if q[0] != "dry_branches_medium_01": l["tops"] = l.variants.map(func(v: Array) -> Dictionary: return _top_of(v[0][0]))
		litter.append(l)
	var dry := []
	var fallen := _stuff("litter", {"broad": true})
	for i in 6:
		var part := _drawn(_f.dead_leaf, 9.0)
		part[0].mat = fallen
		dry.append(part)
	litter.append(_look("", dry, Vector2(0.7, 2.1), Vector3(1.0, 0.7, 0.5), 0.2, {"age": 0.02, "density": 2.4, "reach": 15.0, "tilt": 0.10, "name": "dead leaf", "flat": true}))
	var mound := []
	for i in 3: mound.append(_drawn(func() -> ArrayMesh: return _f.lathe([Vector2(0.46, -0.3), Vector2(0.42, -0.1), Vector2(0.38, 0.15), Vector2(0.30, 0.45), Vector2(0.20, 0.75), Vector2(0.08, 0.95), Vector2(0.0, 1.0)], 22 if _f.detail >= 1.0 else 9, 1.1, Color(0.10, 0.055, 0.03)), 9.0))
	var l := _look("", mound, Vector2(0.4, 1.2), Vector3(0.8, 0.0, 1.5), 0.4, {"density": 0.003, "reach": 50.0, "solid": true, "name": "mound"})
	l["needs"] = "termites"
	l["tops"] = l.variants.map(func(v: Array) -> Dictionary: return _top_of(v[0][0]))
	litter.append(l)

## The upper side of a solid thing as a small height map, so animals can climb over it and see from it.
func _top_of(m: Mesh) -> Dictionary:
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := m.get_aabb()
	var nx := clampi(int(box.size.x / 0.09), 6, 46); var nz := clampi(int(box.size.z / 0.09), 6, 46)
	var h := PackedFloat32Array()
	h.resize((nx + 1) * (nz + 1))
	h.fill(-9.0)
	for p in v:
		var q := roundi((p.z - box.position.z) / box.size.z * nz) * (nx + 1) + roundi((p.x - box.position.x) / box.size.x * nx)
		h[q] = maxf(h[q], p.y)
	return {"box": box, "nx": nx, "nz": nz, "h": h}

func _scan(name: String, height: float) -> Array:
	var out := []
	for v: Array in _scans.sets[name]:
		var parts := []
		for p: Dictionary in v:
			var kind := "%s:%s" % [p.kind, p.color]
			if not surfaces.has(kind):
				var pics := {"tex": load(p.color), "nor": load(p.normal), "height_m": height}
				surfaces[kind] = _stuff("plant_far" if p.kind == "leaf" else "wood_far", pics)
				_made[kind] = _stuff("plant" if p.kind == "leaf" else "wood", pics)
			parts.append({"mesh": p.near, "mat": _made[kind], "basis": Basis.IDENTITY, "far": p.far.surface_get_arrays(0), "kind": kind})
		out.append(parts)
	return out
