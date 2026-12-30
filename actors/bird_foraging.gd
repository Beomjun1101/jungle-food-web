extends RefCounted
## Hungry birds travel to a food source. No nutrition is transferred until
## they arrive and the food is still available in their own ecosystem.
const HABITS := {
	"hummingbird": ["flowers"], "hoatzin": ["canopy", "leaves"],
	"toucan": ["treefruit"], "macaw": ["treefruit", "canopy"],
	"kingfisher": ["smallfish", "prawns", "aquatic"],
	"curassow": ["fruit", "beetles", "crickets"], "antbird": ["crickets", "beetles", "spiders"]}

static func choose(w: World, n) -> Vector3:
	if n.a.energy >= 0.92 or n.feeding > 0.0 or n.cool > 0.0 or n.hunting or n.brain.state != AnimalBrain.CALM: return Vector3.INF
	var group: String = n.a.species
	for food: String in HABITS.get(group, []):
		if n.eco.pools.get(food, 0.0) < 0.0001: continue
		var link: Dictionary = n.eco.web.link(group, food)
		if link.is_empty() or not n.eco.web.takes(n.a.kind, link): continue
		var destination := Vector3.INF
		match group:
			"hummingbird": destination = _bloom(w, n)
			"toucan", "macaw", "hoatzin": destination = _canopy(w, n, food)
			_: destination = _below(w, n, group == "kingfisher")
		if destination == Vector3.INF or destination.distance_squared_to(n.pos) <= 1.44: continue
		n.deed = "forage"
		n.crop = food
		return destination
	return Vector3.INF

# Limit the search to the loaded square. The plant transforms are the same
# ones used by the renderer, including orchids growing on trunks.
static func _bloom(w: World, n) -> Vector3:
	var p: Vector3 = n.pos
	var key := Vector2i(floori(w.gx(p.x) / World.CHUNK), floori(w.gz(p.z) / World.CHUNK))
	if not w._chunks.has(key): return Vector3.INF
	var chunk: Dictionary = w._chunks[key]
	var target := Vector3.INF
	var best := 12.0 * 12.0
	for item: Dictionary in chunk.items:
		if not n.eco.web.kinds.has(item.species) or n.eco.web.kinds[item.species].group != "flowers": continue
		for xf: Transform3D in item.xf:
			var bloom: Vector3 = chunk.node.position + xf.origin + xf.basis.y * item.size * 0.81
			var d := p.distance_squared_to(bloom)
			if d <= 1.6 or d >= best or bloom.y < 0.12: continue
			best = d
			target = bloom
	if target == Vector3.INF: return target
	var nose := Vector3(p.x - target.x, 0.0, p.z - target.z).normalized()
	return target + nose * n.body.length * 0.54

static func _canopy(w: World, n, food: String) -> Vector3:
	var best := 17.0 * 17.0
	var target := Vector3.INF
	for tree: Dictionary in w.trees_near(n.pos, 15.0):
		if food == "treefruit" and n.eco.web.kinds[tree.species].group != food: continue
		for q: Vector3 in tree.perches:
			var at: Vector3 = q + tree.off
			var d: float = n.pos.distance_squared_to(at)
			if d <= 1.6 or d >= best or at.y < 0.9: continue
			best = d
			target = at
	return target

static func _below(w: World, n, fishing: bool) -> Vector3:
	# Kingfishers make short dives from a lookout, then fly straight back.
	# Ground-feeding birds pick through the litter before returning to cover.
	var heading: float = n.yaw
	for i in 15:
		var direction := Vector3(-sin(heading), 0.0, -cos(heading))
		var at: Vector3 = n.pos + direction * (1.7 + i * (0.68 if fishing else 0.28))
		heading += 2.40
		var floor_y := w.ground(at)
		if (fishing and floor_y > -0.30) or (not fishing and floor_y < 0.12): continue
		at.y = -0.035 if fishing else floor_y
		if w.clear_view(n.pos, at): return at
	return Vector3.INF

static func arrive(n) -> void:
	n.deed = ""
	if n.brain.state == AnimalBrain.CALM and n.eco.eat_pool(n.id, n.crop, 0.38):
		n.cool = 4.0 + n.a.coat * 3.5
		n.feeding = 0.85 + n.a.coat * 0.9
		n.rest = n.feeding
		if n.a.species == "kingfisher": n.feeding = 0.20
		if n.a.species in ["hummingbird", "kingfisher"]: n.deed = "hover"
		elif n.a.species in ["antbird", "curassow"]: n.deed = "peck"
	n.crop = ""
