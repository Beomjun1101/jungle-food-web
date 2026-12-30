extends RefCounted
## The trees own the nests. Birds can go out to forage, or disappear from view,
## without taking the nest with them. No extra adults are added to the forest.
const Builder := preload("res://world/nest_mesh.gd")
const RADII := {"moss": 0.032, "cup": 0.103, "platform": 0.277, "eyrie": 0.69, "hollow": 0.105}

class Site extends RefCounted:
	var style: String
	var shell: MeshInstance3D
	var clutch: MeshInstance3D
	var offset: int
	var owner := 0
	var low_water := false
	var stage := ""
	var attached := true
	var scale := 1.0

	# Scene coordinates, also when the chunk is recentered or the river rises.
	func centre() -> Vector3:
		return shell.get_parent().position + shell.position

	func rim() -> Vector3:
		var seat := Vector3(0, -1.22, 1.22) if style == "hollow" else Vector3(0, 0.43 if style in ["platform", "eyrie"] else 0.95, 0.83)
		return centre() + shell.basis * seat

	func accepts(group: String, kind: String) -> bool:
		match style:
			"moss": return group == "hummingbird" and kind not in ["phaethornis_malaris", "glaucis_hirsutus"]
			"cup": return group == "antbird"
			"hollow": return (group in ["macaw", "toucan", "owl"] and kind != "nyctibius_grandis") or kind == "psophia_crepitans"
			"eyrie": return group == "harpy"
			"platform":
				if group == "hoatzin" or kind in ["agamia_agami", "eurypyga_helias"]: return low_water
				return kind in ["mitu_tuberosum", "penelope_jacquacu"]
		return false

	func tend(raised: float) -> void:
		if stage == "chicks":
			clutch.scale.y = scale * (1.0 + raised * 0.22)
			clutch.rotation.x = -raised * 0.14

var sites: Array[Site] = []
var _models := {}
var _day := -1

func _model(style: String) -> ArrayMesh:
	if not _models.has(style): _models[style] = Builder.new().make(style)
	return _models[style]

func _brood(site: Site) -> void:
	if site.style == "hollow": return   # eggs lie out of sight inside the trunk
	# A compressed breeding cycle. These are visible stages, not extra births:
	# individuals still enter the food web through Ecosystem._arrive_and_breed.
	var phase := posmod(site.offset + _day, 9)
	var stage := "eggs" if phase < 3 else ("chicks" if phase < 7 else "empty")
	if site.stage == stage: return
	site.tend(0.0)
	site.stage = stage
	site.clutch.visible = stage != "empty"
	if stage == "empty": return
	var eagle := site.style == "eyrie"
	var brood := "eaglet" if eagle else "chicks"
	if stage == "eggs":
		brood = "eagle_egg" if eagle else ("eggs" if site.style == "moss" else "speckled")
	site.scale = 0.8 if stage == "chicks" else 0.78
	if site.style == "platform": site.scale = 0.64 if stage == "chicks" else 0.44
	if eagle: site.scale = 0.48 if stage == "chicks" else 0.30
	site.clutch.scale = Vector3.ONE * site.scale
	site.clutch.mesh = _model(brood)

func advance(hour: float) -> void:
	var day := floori(hour / 24.0)
	if _day == day: return
	_day = day
	for site in sites: _brood(site)

func remove(chunk: Dictionary) -> void:
	for site: Site in chunk.get("nests", []):
		site.attached = false
		site.shell.queue_free()
		sites.erase(site)
	chunk.erase("nests")

func _add(chunk: Dictionary, style: String, xf: Transform3D, rng: RandomNumberGenerator) -> Site:
	var site := Site.new()
	site.style = style
	site.offset = rng.randi_range(0, 8)
	var r: float = RADII[style] * rng.randf_range(0.87, 1.13)
	var shell := MeshInstance3D.new()
	shell.mesh = _model(style)
	shell.transform = xf.scaled_local(Vector3.ONE * r)
	shell.visibility_range_end = clampf(16.0 + r * 95.0, 20.0, 48.0)
	chunk.node.add_child(shell)
	site.shell = shell
	if style != "hollow":
		var clutch := MeshInstance3D.new()
		shell.add_child(clutch)
		clutch.position.y = 0.18 if style in ["platform", "eyrie"] else 0.39
		clutch.visibility_range_end = shell.visibility_range_end * 0.7
		site.clutch = clutch
		_brood(site)
	sites.append(site)
	chunk.nests.append(site)
	return site

# Only the nearby squares have their own nests. Choosing a tree here never
# advances any of the random streams for food, animals, or forest generation.
func grow(world, chunk: Dictionary, rng: RandomNumberGenerator) -> void:
	chunk.nests = []
	var trees: Array = chunk.solid
	if trees.is_empty(): return
	var start := rng.randi_range(0, trees.size() - 1)
	var cup := "moss" if rng.randf() < 0.38 else "cup"
	var hollow := rng.randf() < 0.53
	var eyrie := rng.randf() < 0.10
	var platform := rng.randf() < 0.54
	for i in trees.size():
		if cup == "" and not hollow and not eyrie and not platform: break
		var t: Dictionary = trees[(start + i) % trees.size()]
		if t.palm or t.perches.is_empty(): continue
		if hollow and t.r >= 0.26 and not t.tree.rings.is_empty():
			var h := minf(t.tree.height * t.s * 0.35, rng.randf_range(2.3, 5.8))
			if h > 2.0:
				var xf: Transform3D = world.bark_at(t, rng.randf() * TAU, h)
				_add(chunk, "hollow", xf, rng)
				hollow = false
				continue
		for q: Vector3 in t.perches:
			var reach: Vector3 = q - t.at
			var h := reach.y
			if h < 1.35: continue
			var style := ""
			if h < 3.3 and cup != "": style = cup
			elif h > 10.0 and h < 19.0 and eyrie and t.r >= 0.34: style = "eyrie"
			elif h < 5.8 and platform and t.r > 0.068: style = "platform"
			if style == "": continue
			reach.y = 0.0
			if reach.length() < t.r + RADII[style] * 1.35: continue
			# Each of these perches sits on a real bough in both near tree meshes.
			var xf := Transform3D(Basis.looking_at(-reach.normalized()), q)
			var site := _add(chunk, style, xf, rng)
			if style == "platform":
				platform = false
				site.low_water = t.at.y < 1.5 and q.y < 5.5
			elif style == "eyrie": eyrie = false
			else: cup = ""
			break

func claim(group: String, kind: String, id: int, p: Vector3) -> Site:
	var best: Site
	var near := 36.0 * 36.0
	for site in sites:
		if site.owner != 0 or site.stage == "empty" or not site.accepts(group, kind): continue
		var d := site.rim().distance_squared_to(p)
		if d < near:
			best = site
			near = d
	if best != null: best.owner = id
	return best
