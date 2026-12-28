class_name PlantLibrary
extends RefCounted
## Every kind of thing that grows, with where it likes to grow.
## Each kind: {parts: [[mesh, material, basis], ...] per variant, density, scale, reach, ...}

var kinds: Array = []
var trees: Array = []
var saplings: Array = []
var palms: Array = []
var grain: ImageTexture
var leaf_material: ShaderMaterial
var trunk_materials: Array = []

const PLANT := preload("res://world/plant.gdshader")
const TRUNK := preload("res://world/trunk.gdshader")
const TEX := "res://assets/textures/%s.jpg"

func _init(world_seed: int) -> void:
	var f := TreeFactory.new(world_seed)
	var n := FastNoiseLite.new()
	n.seed = world_seed
	n.frequency = 0.012
	n.fractal_octaves = 5
	var img := n.get_seamless_image(512, 512)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	leaf_material = _leaf(load("res://assets/trees/leaf_cards_color.png"), load("res://assets/trees/leaf_cards_normal.png"), 1.0)
	leaf_material.set_shader_parameter("canopy", true)
	var frond := _leaf(load("res://assets/trees/leaf_cards_color.png"), load("res://assets/trees/leaf_cards_normal.png"), 2.0)
	frond.set_shader_parameter("canopy", true)
	frond.set_shader_parameter("cut", 0.02)
	for q: Array in [["japanese_camphor_bark", Color(0.80, 0.76, 0.70)], ["bark_brown_02", Color(0.78, 0.72, 0.64)], ["japanese_camphor_bark", Color(0.62, 0.52, 0.44)]]:
		var m := ShaderMaterial.new()
		m.shader = TRUNK
		m.set_shader_parameter("bark", load(TEX % (q[0] + "_diff")))
		m.set_shader_parameter("bark_n", load(TEX % (q[0] + "_nor")))
		m.set_shader_parameter("moss", load(TEX % "moss_wood_diff"))
		m.set_shader_parameter("grain", grain)
		m.set_shader_parameter("bark_tint", q[1])
		trunk_materials.append(m)
	for i in 9:
		var r := f.rng.randf_range(0.28, 0.72)
		trees.append(_tree(f.tree(r, f.rng.randf_range(20, 32), r * f.rng.randf_range(0.6, 2.3), f.rng.randf_range(4.5, 7.5), 170, 3.3), leaf_material, i))
	for i in 9:
		saplings.append(_tree(f.tree(f.rng.randf_range(0.03, 0.10), f.rng.randf_range(4, 12), 0.0, f.rng.randf_range(1.0, 2.2), 40, 1.25), leaf_material, i))
	for i in 5: palms.append(_tree(f.palm(f.rng.randf_range(1.2, 9.0), f.rng.randf_range(0.05, 0.10)), frond, 1))
	#      source, density per m2, scale, reach m, height, likes (forest, flooded, clearing), patchiness
	_scan("fern_02", 0.95, Vector2(0.6, 1.9), 46, 0.45, Vector3(1.0, 0.7, 0.3), 0.5)
	_scan("calathea_orbifolia_01", 0.30, Vector2(0.8, 2.1), 46, 0.45, Vector3(1.0, 0.9, 0.3), 0.8)
	_scan("anthurium_botany_01", 0.34, Vector2(0.8, 2.2), 46, 0.5, Vector3(1.0, 1.0, 0.2), 0.8)
	_scan("pachira_aquatica_01", 0.13, Vector2(0.7, 2.8), 60, 1.6, Vector3(0.7, 1.5, 0.5), 0.6)
	_scan("shrub_03", 0.20, Vector2(0.8, 1.8), 34, 0.45, Vector3(0.6, 0.4, 1.0), 0.7)
	_scan("nettle_plant", 0.09, Vector2(1.0, 2.3), 34, 0.3, Vector3(0.6, 0.8, 1.2), 0.8)
	_scan("weed_plant_02", 0.40, Vector2(0.8, 1.7), 24, 0.12, Vector3(1.0, 0.6, 1.0), 0.6)
	_scan("dry_branches_medium_01", 0.05, Vector2(0.5, 1.3), 30, 9.0, Vector3(1.0, 0.7, 0.6), 0.3, true)
	_scan("root_cluster_02", 0.014, Vector2(0.7, 1.7), 26, 9.0, Vector3(1.0, 1.0, 0.0), 0.6, true)
	_scan("dead_tree_trunk_02", 0.0016, Vector2(0.7, 1.4), 70, 9.0, Vector3(1.0, 1.0, 2.2), 0.0, true)
	var grass := []; var leaf := []
	for i in 6: grass.append([[f.grass_tuft(), _flat_leaf(0.45, 2.1), Basis.IDENTITY]])
	for i in 6: leaf.append([[f.dead_leaf(), _flat_leaf(9.0), Basis.IDENTITY]])
	_add(grass, 4.0, Vector2(0.7, 1.9), 30, Vector3(0.05, 0.12, 1.6), 0.35)
	_add(leaf, 2.4, Vector2(0.7, 2.1), 15, Vector3(1.0, 0.7, 0.5), 0.2, 0.92)
	# things that show the web at work: fungi, fallen fruit, termite mounds
	var caps := []
	for i in 4:
		var h := f.rng.randf_range(0.03, 0.07); var w := f.rng.randf_range(0.018, 0.045)
		caps.append([[f.lathe([Vector2(0.005, 0), Vector2(0.004, h * 0.8), Vector2(w * 0.5, h * 0.82), Vector2(w, h * 0.86), Vector2(w * 0.8, h), Vector2(w * 0.35, h * 1.12), Vector2(0.0, h * 1.15)], 12, 0.3), _solid(Color.from_hsv(f.rng.randf_range(0.04, 0.12), f.rng.randf_range(0.2, 0.75), f.rng.randf_range(0.5, 0.85)), 0.5), Basis.IDENTITY]])
	_add(caps, 0.35, Vector2(0.7, 1.8), 14, Vector3(1.0, 0.8, 0.1), 0.95)
	var fruit := []
	for c: Color in [Color(0.45, 0.13, 0.05), Color(0.62, 0.36, 0.06), Color(0.17, 0.06, 0.12), Color(0.30, 0.17, 0.08)]:
		fruit.append([[f.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.006), Vector2(0.025, 0.022), Vector2(0.019, 0.040), Vector2(0.0, 0.048)], 12, 0.25), _solid(c, 0.35), Basis.IDENTITY]])
	_add(fruit, 0.16, Vector2(0.7, 1.7), 16, Vector3(1.0, 0.8, 0.2), 0.95)
	kinds[-1].tilt = 1.0
	kinds[-1].sink = 0.012
	var mound := []
	for i in 3: mound.append([[f.lathe([Vector2(0.42, -0.1), Vector2(0.38, 0.15), Vector2(0.30, 0.45), Vector2(0.20, 0.75), Vector2(0.08, 0.95), Vector2(0.0, 1.0)], 22, 1.1), _solid(Color(0.26, 0.17, 0.10), 0.95), Basis.IDENTITY]])
	_add(mound, 0.004, Vector2(0.4, 1.2), 50, Vector3(1.0, 0.0, 1.5), 0.4)

func _tree(t: Dictionary, crown_mat: Material, i: int) -> Dictionary:
	t["parts"] = [[t.trunk, trunk_materials[i % trunk_materials.size()], Basis.IDENTITY], [t.crown, crown_mat, Basis.IDENTITY]]
	return t

func _leaf(color: Texture2D, normal: Texture2D, height: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLANT
	m.set_shader_parameter("tex", color)
	m.set_shader_parameter("nor", normal)
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("height_m", height)
	return m

func _flat_leaf(height: float, gain := 1.0) -> ShaderMaterial:
	var m := _leaf(load("res://assets/trees/leaf_cards_color.png"), load("res://assets/trees/leaf_cards_normal.png"), height)
	m.set_shader_parameter("cut", 0.02)
	m.set_shader_parameter("gain", gain)
	return m

func _solid(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _add(variants: Array, density: float, sc: Vector2, reach: float, likes: Vector3, patchy: float, age := 0.0) -> void:
	kinds.append({"variants": variants, "density": density, "scale": sc, "reach": reach, "likes": likes, "patchy": patchy, "age": age, "tilt": 0.14, "sink": 0.0})

func _scan(name: String, density: float, sc: Vector2, reach: float, height: float, likes: Vector3, patchy: float, wood := false) -> void:
	var scene: Node = (load("res://assets/plants/%s/%s.gltf" % [name, name]) as PackedScene).instantiate()
	var groups := {}
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var key := str(mi.transform.origin.snapped(Vector3.ONE * 0.05))
		if not groups.has(key): groups[key] = []
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mat: Material = src
		if not wood and "bark" not in mi.name: mat = _leaf(src.albedo_texture, src.normal_texture, height)
		groups[key].append([mi.mesh, mat, mi.transform.basis])
	scene.free()
	_add(groups.values(), density, sc, reach, likes, patchy)
	kinds[-1].tilt = 0.35 if wood else 0.16
	kinds[-1].sink = 0.03 if not wood else 0.05
