extends RefCounted
## Exercise the real expedition interaction code with a single region.
const Ant := preload("res://actors/expedition.gd")
const Tunnel := preload("res://world/ant_burrow.gd")

func run(t) -> void:
	var g := Game.new()
	Engine.get_main_loop().root.add_child(g)
	g.setup(7,0,1)
	g.progress = g.practise("frog")
	g.begin()
	var x := Ant.new()
	g.add_child(x)
	x.setup(g)
	x._prepare("atta_cephalotes")
	x.start()
	var n := g.bugs.nearest_nest(x.p.pos,0.181)
	t.check(not n.is_empty() and n.kind == x.run.kind, "a real matching entrance at birth")
	if n.is_empty():
		g.free()
		return
	var rejected := 0
	var others := 0
	for group: Array in x.run.draws:
		for id: String in group:
			if id == n.kind: continue
			x._prepare(id)
			if x.run.style == "colony":
				x.home = n.p
				x.run.carrying = true
				x.feed()
				if not x.underground() and x.run.carrying: others += 1
			x.nest_action()
			if not x.underground(): rejected += 1
	t.check(rejected == 301, "F rejects all 301 other playable species, including termites")
	t.check(others == 5, "E rejects all five other soil ants even with food, keeping their cargo")
	x._prepare(n.kind)
	x.run.task = "deliver"
	x.run.goal = 1.0
	var here := x.p.pos
	_mound(t, n)
	g.bugs.colonies._shape(n, true)
	_mound(t, n)
	x._enter_nest(n)
	t.check(not x.underground(), "a raided mound cannot open")
	g.bugs.colonies._shape(n, false)
	g.world.ant_hills.erase(n.cell)
	x.nest_action()
	t.check(not x.underground(), "home alone cannot open a missing entrance")
	g.world.ant_hills[n.cell] = n
	x.p.pos = here + Vector3.RIGHT
	x.nest_action()
	t.check(not x.underground(), "cannot enter from the far end of the trail")
	x.feed()
	x.run.tick(1.0)
	t.check(x.run.carrying, "the worker brings a cutting")
	x.p.pos = here
	var camera := x.p.camera
	var mask := camera.cull_mask
	var near := camera.near
	var far := camera.far
	var terrain := camera.environment
	x.feed()
	t.check(x.underground() and x.burrow.room() == Tunnel.Room.SHAFT and camera.cull_mask == Tunnel.LAYER, "enter through the shaft")
	var grains: Texture2D = g.world._ground.get_shader_parameter("sediment")
	var hill: ShaderMaterial = n.node.mesh.surface_get_material(0)
	t.check(grains != null and hill.get_shader_parameter("sediment") == grains and x.burrow._earth.get_shader_parameter("sediment") == grains, "one soil texture serves the forest, entrance and chambers")
	t.check(x.body.worker.layers & camera.cull_mask == 0, "the full body is hidden from the worker's eyes")
	t.check(is_equal_approx(x.burrow._party[0].global_basis.get_scale().x, TinyShapes.caste_scale(x.run.kind,"worker")), "foragers retain their surface size inside")
	t.check(not x.run.finished() and x.run.carrying, "the entrance is not the food chamber")
	x.switch_ant()
	t.check(x.run.caste == "worker" and x.run.carrying, "switching cannot drop the cutting")
	var other := x.burrow._party[0].position
	var start := x.burrow.pos
	var before_walk := x.travel
	for j in 115: x._walk_nest(0.04,Vector2(0,1),false)
	var displacement := start.distance_to(x.burrow.pos) * x.burrow.scale.x
	t.check(absf(x.travel - before_walk - displacement) < x.body.extent, "tunnel progress counts metres on the trail")
	t.check(absf(displacement / 4.6 - x._stride()) < 0.002, "the same worker keeps its pace indoors")
	t.check(other.distance_to(x.burrow._party[0].position) > 0.05, "other workers commute between chambers")
	t.check(x.burrow.room() == Tunnel.Room.FOOD, "the first chamber contains the food store")
	x.feed()
	t.check(x.run.finished() and not x.run.carrying and x.burrow.stores == 2, "one cutting goes into storage")
	x.run.tick(1.0)
	x.feed()
	t.check(x.burrow.ration and x.burrow.stores == 1, "take a portion for the nursery")
	for j in 133: x._walk_nest(0.04,Vector2(0,1),false)
	x.run.tick(1.0)
	x.feed()
	x.run.tick(1.0)
	x.feed()
	t.check(x.burrow.visits == 1 and not x.burrow.ration, "a portion feeds the larvae exactly once")
	_members(t, x)
	x.nest_action()
	t.check(x.underground() and x.p.fwd().z > 0.99, "the exit key points back towards the shaft")
	for j in 244: x._walk_nest(0.04,Vector2(0,1),false)
	t.check(x.burrow.room() == Tunnel.Room.SHAFT,"the lit shaft can be reached again")
	var shaft := x.burrow.pos
	var errors := 0
	var eyes := TinyShapes.eye_of(x.run.kind,"worker")
	for i in 45:
		x.burrow.pos = Tunnel.ground(-1.0 if i % 2 else 1.0, lerpf(0.075, Tunnel.END-0.1, i/44.0))
		for j in 12:
			x.p.pitch = [-1.36,-0.2,0.36][j % 3]
			x.p.yaw = TAU*j/12.0
			x.burrow.view(x.p.aim(), 2.6)
			var at := camera.global_position
			var eye := x.burrow.to_local(at)
			var head := x.burrow.to_global(x.burrow.pos) - x.p.fwd() * eyes.z
			head.y = at.y
			if not Tunnel.safe_eye(eye) or head.distance_to(at) > 0.00012: errors += 1
			if -camera.global_basis.z.dot(x.p.aim()) < 0.99999: errors += 1
			x.burrow.view(x.p.aim(), 0.62)
			if camera.global_position != at: errors += 1
	t.check(errors == 0,"camera inside tunnel at both walls, %d failures" % errors)
	x.burrow.pos = shaft
	x.nest_action()
	t.check(not x.underground() and camera.cull_mask == mask and camera.environment == terrain and camera.near == near and camera.far == far and x.body.worker.layers == 1, "restore the forest camera, environment and ant")
	x.nest_action()
	t.check(x.underground() and x.burrow.eggs == 1 and x.burrow.stores == 0, "reentry preserves the colony's food and brood")
	x.switch_ant()
	x.feed()
	x.nest_action()
	t.check(x.run.finished(), "a completed objective does not grant immunity")
	x._invulnerable = 0.0
	var hp := x.run.health
	x.hit(0.20)
	t.check(not x.underground() and x.run.caste == "soldier" and is_equal_approx(hp - x.run.health, 0.10), "the guard can patrol the mound with reinforcements")
	x.nest_action()
	x.switch_ant()
	x.switch_ant()
	t.check(x.run.caste == "worker", "a returning guard can hand control back to a worker")
	_checkpoint(t, x)
	_survive(t, x)
	g.free()


func _checkpoint(t, x: Ant) -> void:
	x.switch_ant()
	x.switch_ant()
	x.run.task = "roam"
	x.run.goal = 3.0
	x.run.health = 0.6
	x.run.energy = 0.46
	x.run.score = 1.2
	x.run.stamina.value = 0.10
	x.run.stamina.exhausted = true
	x.run.nest_wait = 8.2
	x.zoom(0.8)
	var eye := x.p.camera.global_position
	var dice := x.run.rng.state
	var time := x.g.cycle.hour
	var snap: Dictionary = bytes_to_var(var_to_bytes(x.snapshot()))
	x.nest_action()
	x.release()
	x.g.bugs.forget()
	t.check(x.restore(snap) and x.underground(), "resume at the saved colony after rebuilding the mound")
	if not x.underground(): return
	t.check(x.run.caste == "queen" and x.burrow.eggs == 1 and x.burrow.visits == 1 and x.burrow.stores == 0, "the same queen, brood and stores")
	t.check(x.run.task == "roam" and x.run.score == 1.2 and x.run.health == 0.6 and x.run.energy == 0.46, "the same objective and condition")
	t.check(x.run.nest_wait == 8.2 and x.run.stamina.exhausted and x.run.stamina.value == 0.10 and x.run.stamina == x.p.stamina, "keep exhaustion and cooldowns")
	t.check(x.g.cycle.hour == time and x.run.rng.state == dice and x.p.camera.global_position.distance_to(eye) < 0.00001, "no clock, camera or random draw jump on return")
	x.switch_ant()
	t.check(x.run.caste == "worker" and x.burrow.room() == Tunnel.Room.SHAFT, "the worker still guards the exit")
	x.nest_action()
	t.check(not x.underground() and x.p.camera.cull_mask != Tunnel.LAYER, "return to the surface after a saved visit")
	snap.kind = "trametes_versicolor"
	t.check(not x.restore(snap) and x.run.kind == "atta_cephalotes", "inactive species cannot be loaded into play")

func _survive(t, x: Ant) -> void:
	var g := x.g
	x.release()
	g.wildlife.limit = 0
	x._prepare(g.web.kinds_of("viper")[0].id)
	x.start()
	x.run.task = "hunt"
	x.run.goal = 1.0
	x.run.energy = 0.4
	var hours := g.lived
	x.step(0.04, Vector2.ZERO, 0.0, false)
	t.check(g.lived > hours and g.journal.has(x.run.kind), "the new life joins the journal and survival clock")
	var rat := g.eco().add_animal("rat")
	rat.kind = Roles.ALL.rat.kind
	var prey := g.wildlife.add(g.eco(), rat, x.p.pos + x.p.fwd() * 0.10)
	t.check(prey != null, "a living rat within reach of the viper")
	if prey == null: return
	var energy := x.run.energy
	x.feed()
	t.check(prey in g.wildlife.actors and not x.run.finished(), "eating cannot kill a live animal")
	x.attack()
	t.check(x.run.finished() and energy == x.run.energy and not g.wildlife.carcasses.is_empty(), "a strike earns the kill and leaves an intact body")
	if g.wildlife.carcasses.is_empty(): return
	var c: Dictionary = g.wildlife.carcasses.back()
	t.check(c.kg == c.full and c.own and g.journal[rat.kind].eaten == 0, "the guide distinguishes a catch from a meal")
	x.run.tick(0.4)
	x.feed()
	t.check(x.run.energy > energy and c.kg < c.full and g.journal[rat.kind].eaten == 1, "a separate bite nourishes and identifies the actual species")
	x.run.energy = 0.0
	x.run.tick(1.0)
	t.check(x.run.health < 1.0, "a finished hunt cannot suspend hunger")
	x._prepare("arapaima_gigas")
	x.run.score = x.run.goal
	x.run.breathe(40.0, false, false)
	t.check(x.run.health < 1.0, "a completed task does not allow infinite breath")
	x.release()

func _members(t, x) -> void:
	var worker := x.burrow.pos as Vector3
	var mesh := x.body.worker.mesh as Mesh
	var id: String = x.run.kind
	var goal: float = x.run.score
	x.run.tick(1.0)
	x.switch_ant()
	t.check(x.run.caste == "soldier" and x.burrow.room() == Tunnel.Room.SHAFT and x.body.worker.mesh != mesh, "control the soldier guarding the shaft")
	t.check(not x.burrow._guards[0].visible and is_equal_approx(x.burrow._guards[1].global_basis.get_scale().x, TinyShapes.caste_scale(id,"soldier")), "no duplicate soldier and the other guard matches its caste")
	x.feed()
	t.check(x.run.patrol > 0 and x.burrow._alarm > 0, "summon the other guards")
	x.switch_ant()
	t.check(x.run.caste == "queen" and x.burrow.room() == Tunnel.Room.NURSERY, "control the queen in the nursery")
	t.check(not x.burrow._mother.visible and is_equal_approx(x.burrow._mother.global_basis.get_scale().x, TinyShapes.caste_scale(id,"queen")), "the queen keeps her size and cannot see her own body")
	x.nest_action()
	t.check(x.underground(), "the queen cannot emerge as a forager")
	x.feed()
	x.feed()
	t.check(x.burrow.eggs == 1 and x.burrow.stores == 0 and x.run.nest_wait > 0, "one clutch consumes one portion")
	x.run.tick(16.0)
	x.feed()
	t.check(x.burrow.eggs == 1, "no egg production without food")
	x.switch_ant()
	t.check(x.run.caste == "worker" and x.body.worker.mesh == mesh and x.burrow.pos.is_equal_approx(worker), "return to the same worker at its last position")
	t.check(x.run.kind == id and x.run.score == goal, "switching does not roll a species or progress the quest")

## Compare the collision height to vertical rays against actual mesh vertices,
## including the loose grains and the flattened entrance after a raid.
func _mound(t, n: Dictionary) -> void:
	var node: MeshInstance3D = n.node
	var arrays := node.mesh.surface_get_arrays(0)
	var points := node.mesh.get_faces()
	t.check(points.size() > 9000 and arrays[Mesh.ARRAY_VERTEX].size() < 3100, "rounded clods share their rim vertices")
	var mapped := 0
	for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
		if uv.length_squared() > 1e-8: mapped += 1
	t.check(mapped > 1800, "the grain follows the sides of the clods")
	var worst := 0.0
	for i in range(0, points.size(), 129):
		var at := (points[i] + points[i+1] + points[i+2]) / 3.0
		at.y = 1.0
		var top := -INF
		for j in range(0, points.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(at, Vector3.DOWN, points[j], points[j+1], points[j+2])
			if hit != null: top = maxf(top, hit.y)
		at.y = top
		var point := node.transform * at
		worst = maxf(worst, absf(World.AntHill.surface(n, point, -INF) - point.y))
	t.check(worst < 0.00008, "mound and pellets support an ant's feet (raided %s, error %.6f m)" % [n.raided, worst])
