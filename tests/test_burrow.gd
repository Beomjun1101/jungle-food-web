extends RefCounted
## Exercise the real expedition interaction code with a single region.
const Ant := preload("res://actors/expedition.gd")
const Tunnel := preload("res://world/ant_burrow.gd")

class Mound extends Game:
	var region: Ecosystem
	func eco() -> Ecosystem: return region

func run(t) -> void:
	var g := Mound.new()
	Engine.get_main_loop().root.add_child(g)
	g.add_child(g.trails)
	g.add_child(g.dangers)
	g.web = FoodWeb.load_file("res://data/food_web.json")
	g.region = Ecosystem.new(g.web,7)
	g.player = Player.new()
	g.add_child(g.player)
	g.player.add_child(g.player.camera)
	var x := Ant.new()
	g.add_child(x)
	x.setup(g)
	x.choose("atta_cephalotes")
	x._small = true
	x.body = Ant.Body.new()
	x.add_child(x.body)
	x.body.build(x.run.kind)
	x.run.task = "deliver"
	x.run.goal = 1.0
	x.home = Vector3.ZERO
	x.p.pos = Vector3.RIGHT
	x.nest_action()
	t.check(not x.underground(), "cannot enter from the far end of the trail")
	x.feed()
	x.run.tick(1.0)
	t.check(x.run.carrying, "the worker brings a cutting")
	x.p.pos = x.home
	var camera := x.p.camera
	var mask := camera.cull_mask
	var far := camera.far
	var terrain := camera.environment
	x.feed()
	t.check(x.underground() and x.burrow.room() == Tunnel.Room.SHAFT and camera.cull_mask == Tunnel.LAYER, "enter through the shaft")
	t.check(not x.run.finished() and x.run.carrying, "the entrance is not the food chamber")
	var other := x.burrow._party[0].position
	for j in 115: x._walk_nest(0.04,Vector2(0,1),false)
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
	x.nest_action()
	t.check(x.underground() and x.p.fwd().z > 0.99, "the exit key points back towards the shaft")
	for j in 244: x._walk_nest(0.04,Vector2(0,1),false)
	t.check(x.burrow.room() == Tunnel.Room.SHAFT,"the lit shaft can be reached again")
	var errors := 0
	for i in 45:
		x.burrow.pos = Tunnel.ground(-1.0 if i % 2 else 1.0, lerpf(0.075, Tunnel.END-0.1, i/44.0))
		for j in 12:
			x.p.pitch = [-1.36,-0.2,0.36][j % 3]
			x.p.yaw = TAU*j/12.0
			x.burrow.view(x.p.aim(), 2.6)
			if not Tunnel.safe_eye(camera.position - x.burrow.position): errors += 1
	t.check(errors == 0,"camera inside tunnel at both walls, %d failures" % errors)
	x.burrow.leave()
	t.check(camera.cull_mask == mask and camera.environment == terrain and camera.far == far and x.body.worker.layers == 1, "restore the forest camera, environment and ant")
	g.free()
