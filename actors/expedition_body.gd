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
var caste := ""
var joints: ShaderMaterial
var phase := 0.0
var form := ""
var offspring := []

func build(id: String) -> void:
	add_child(model)
	if TinyShapes.has(id):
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
		joints = TinyShapes.articulated(id, true)
		if joints != null:
			m.material_override = joints
			m.extra_cull_margin = extent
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
	child.scale *= 0.53
	child.rotation.y = 1.6 * offspring.size()
	child.top_level = true
	add_child(child)
	child.global_position = at
	offspring.append(child)
	if offspring.size() > 6: offspring.pop_front().queue_free()

func _ant_role(kind: String, role: String, cargo: bool) -> void:
	# Size from the unladen body. Picking up a leaf must never shrink the ant.
	if caste != role:
		caste = role
		var box := TinyShapes.caste(kind, role).get_aabb()
		extent = {"guard":0.055, "soldier":0.061, "queen":0.069, "reproductive":0.057}.get(role, 0.052)
		size = extent / maxf(0.001,box.get_longest_axis_size())
		height = box.size.y * size
		worker.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
		model.scale = Vector3.ONE * size
	loaded = cargo
	worker.mesh = TinyShapes.caste(kind, role, cargo)

func pose(run: Variant, dt: float, speed: float, lift: float, in_water: bool) -> void:
	phase += dt * clampf(speed / extent * 3.2, 0.0, 22.0)
	var striking := clampf(run.pulse * 4.0, 0, 1)
	if beast != null:
		beast.speed = speed
		beast.flying = run.style == "fly" and lift > 0.03
		beast.air = 0.0 if in_water else clampf(lift * (26.0 if beast.plan == AnimalBody.Plan.HOPPER else 4.0), 0.0, 1.0)
		beast.afloat = 1.0 if in_water else 0.0
		beast.reach = striking
		beast.feed = striking
		beast.crouch = 0.6 if run.shielding > 0.0 else 0.0
		beast.animate(dt)
	else:
		var cargo: bool = worker != null and run.carrying and (not run.inside_nest or run.kind.begins_with("atta_"))
		if worker != null and (loaded != cargo or caste != run.caste):
			_ant_role(run.kind, run.caste, cargo)
		var moving := minf(1.0, speed / extent)
		if joints != null:
			var air := smoothstep(0.001, 0.06, lift) if run.style == "fly" else 0.0
			joints.set_shader_parameter("lift",air)
			joints.set_shader_parameter("walk_phase", phase * 1.8)
			joints.set_shader_parameter("stride",moving * (1.0 - air))
			joints.set_shader_parameter("clock_s",run.elapsed)
		model.rotation.z = 0.036 * sin(phase) * moving
		model.rotation.x = 0.14 * striking + 0.035 * cos(phase * 2.0) * moving
		model.position.y = absf(sin(phase)) * moving * extent * 0.027
		if run.style == "fly" and lift > 0.06: model.position.y += extent * sin(run.elapsed * 16.0) * 0.06
