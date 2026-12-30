extends Node3D
## Third-person model. The smallest organisms are magnified together with
## their movement scale, so the player can steer them on a desktop display.
var beast: AnimalBody
var model := Node3D.new()
var extent := 1.0
var height := 1.0
var size := 1.0
var tiny := false
var worker: MeshInstance3D
var loaded := false
var phase := 0.0
var form := ""
var tip: MeshInstance3D
var offspring := []

func build(id: String, library: PlantLibrary) -> void:
	add_child(model)
	if library.looks.has(id):
		var plant := Node3D.new()
		model.add_child(plant)
		var box := Portrait.build_plant(plant, library, library.looks[id])
		extent = maxf(0.03, box.size[box.size.max_axis_index()])
		size = clampf(extent, 0.25, 5.0) / extent
		plant.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
		height = box.size.y * size
		extent *= size
		tip = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = extent * 0.037
		ring.outer_radius = extent * 0.050
		ring.rings = 24
		ring.ring_segments = 6
		tip.mesh = ring
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("bde879")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tip.material_override = mat
		add_child(tip)
	elif TinyShapes.has(id):
		tiny = true
		form = TinyShapes.KINDS[id][0]
		var m := MeshInstance3D.new()
		m.mesh = TinyShapes.worker(id, false) if form == "ant" else TinyShapes.of(id, true)
		var box := m.mesh.get_aabb()
		extent = clampf(TinyShapes.size_of(id), 0.052, 0.34)
		size = extent / maxf(0.001, box.size[box.size.max_axis_index()])
		m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
		height = box.size.y * size
		model.add_child(m)
		if form == "butterfly":
			var mat: ShaderMaterial = m.mesh.surface_get_material(0).duplicate()
			mat.set_shader_parameter("flying", true)
			m.material_override = mat
		if form == "ant": worker = m

	else:
		beast = AnimalBody.make(id, {"coat": 0.45, "size": 1.0})
		model.add_child(beast)
		extent = maxf(0.055, beast.length)
		height = maxf(0.012, beast._height * beast.size)
		beast.position.y = beast.stand
		beast.set_detail(0.0)
	model.scale = Vector3.ONE * size

func bud(at: Vector3) -> void:
	var child: Node3D = model.duplicate()
	child.scale *= 0.28 if not tiny else 0.53
	child.rotation.y = 1.6 * offspring.size()
	child.top_level = true
	add_child(child)
	child.global_position = at
	offspring.append(child)
	if offspring.size() > 6: offspring.pop_front().queue_free()

func pose(run: Variant, dt: float, speed: float, lift: float, in_water: bool, shoot: Vector3) -> void:
	phase += dt * clampf(speed / extent * 3.2, 0.0, 22.0)
	var striking := clampf(run.pulse * 4.0, 0, 1)
	if run.root():
		model.scale = Vector3.ONE * size * run.growth
		tip.position = shoot
		model.rotation.z = lerpf(model.rotation.z, -shoot.x / extent * 0.12, dt * 4.0)
	elif beast != null:
		beast.speed = speed
		beast.flying = run.style == "fly" and lift > 0.03
		beast.air = 0.0 if in_water else clampf(lift * 4.0, 0.0, 1.0)
		beast.afloat = 1.0 if in_water else 0.0
		beast.reach = striking
		beast.feed = striking
		beast.crouch = 0.6 if run.shielding > 0.0 else 0.0
		beast.animate(dt)
	else:
		if worker != null and loaded != run.carrying:
			loaded = run.carrying
			worker.mesh = TinyShapes.worker(run.kind, loaded)
		var moving := minf(1.0, speed / extent)
		model.rotation.z = 0.055 * sin(phase) * moving
		model.rotation.x = 0.14 * striking + 0.035 * cos(phase * 2.0) * moving
		model.position.y = absf(sin(phase)) * moving * extent * 0.027
		if run.style == "fly": model.position.y += extent * sin(run.elapsed * 16.0) * 0.06
