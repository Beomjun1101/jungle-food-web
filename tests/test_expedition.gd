extends RefCounted
## Exercise all models in a loaded habitat. Reuse two spawn points to keep
## a pass over 302 players independent of chunk generation time.
const Expedition := preload("res://actors/expedition.gd")
const CFG := "user://test_expedition.cfg"
const SAVE := "user://test_expedition.sav"

func run(t) -> void:
	SaveFile.remove(CFG)
	SaveFile.remove(SAVE)
	var g := Game.new()
	Engine.get_main_loop().root.add_child(g)
	g.setup(7,0,519)
	g.wildlife.limit = 0
	var s := Session.new(g, Settings.new(CFG), SAVE)
	s.open()
	var x := Expedition.new()
	g.add_child(x)
	x.setup(g)
	x.run.rng.seed = 27
	var chosen := {}
	for rank in range(1, 7):
		var pool: Array = x.run.draws[rank - 1]
		for k: String in pool:
			t.check(not chosen.has(k) and x.run.weight(g.web.kinds[k]) > 0.0, "one weighted rank for " + k)
			chosen[k] = true
		for i in 200: t.check(x.run.draw(rank) in pool, "random birth at rank %d" % rank)
	t.check(chosen.size() == 302 and g.web.kinds.size() == 411, "the whole web stays in the guide")
	for k: Dictionary in g.web.kinds.values():
		var mobile: bool = g.web.species[k.group].group != "plant" and k.group != "fungi"
		t.check(chosen.has(k.id) == mobile, "only mobile species can be drawn: " + k.id)
		if not mobile:
			t.check(x._prepare(k.id) == "" and x.run.kind == "" and x.run.weight(k) == 0.0, k.id + " cannot enter by direct selection")
	s.practise(x._prepare("atta_cephalotes"))
	x.start()
	t.check(s.save() and SaveFile.read(SAVE).data.is_empty(), "a new player cannot save the title animal")
	x.release()
	s.home()
	s.live_as("frog")
	var original := g.player.id
	g.player.animal().health = 0.48
	var tested := {}
	var reserves := {}
	for water in [false,true]:
		s.practise("piranha" if water else "frog")
		var spawn := g.player.pos
		for k: String in chosen:
			x._prepare(k)
			if x.run.aquatic() != water: continue
			g.player.pos = spawn
			g.player.pitch = -0.45
			g.player.yaw = 0.0
			x.start()
			var at := g.player.pos
			var reserve := x.run.stamina
			t.check(reserve == x.p.stamina and reserve.value == 1.0 and reserve.capacity > 1.0 and reserve.capacity < 2.0, k + " begins with a species-specific full reserve")
			reserves[k] = reserve.capacity
			var camera := g.player.camera
			var eyes := camera.position
			var before_fov := camera.fov
			t.check(camera.current and not x.body.model.is_visible_in_tree() and not x.p.body.visible and not x.p.face.visible, k + " has no third-person or borrowed body")
			if x.body.tiny:
				t.check(absf(x.body.extent - TinyShapes.size_of(k)) < 0.0000001, k + " shares the size of its wild peers")
			if x.run.style in ["walk", "colony"]:
				var height := eyes.y - g.world.ground(eyes)
				t.check(absf(height - x.body.eyes().y) < 0.00001, k + " stands at the eye height of its head on a slope")
			if x.body.tiny and x.run.style in ["walk", "colony", "climb"]:
				t.check(x._stride() <= x.body.extent * 5.16 and x._radius() < x.body.extent * 0.15, k + " walks and fits at its own scale")
			t.check((-camera.basis.z).dot(x.p.aim()) > 0.9999 and (eyes - at).dot(x.p.fwd()) >= -0.001, k + " starts facing forward at its head")
			x.zoom(0.8)
			x.p.pitch = 1.10
			x._pose(0.0,0.0)
			t.check(eyes.distance_to(camera.position) < 0.00001 and camera.fov < before_fov and (-camera.basis.z).dot(x.p.aim()) > 0.9999, k + " pitches and zooms in place")
			x.p.pitch = -0.12
			x.zoom(1.25)
			x._pose(0.0,0.0)
			if x.run.style == "colony":
				var mound := g.bugs.nearest_nest(at,0.181)
				t.check(not mound.is_empty() and mound.kind == k and x._landing != Vector3.ZERO, k + " has its own working entrance")
				t.check(at.distance_to(x.home) < 0.18 and at.distance_to(x.home) > 0.07, k + " starts on the trail near the shaft")
				x.nest_action()
				t.check(x.underground(), k + " can enter from the surface")
				t.check(x._feelers._layer == x.Burrow.LAYER and x.body.position.distance_to(x.burrow.to_global(x.burrow.pos)) < 0.0001, k + " enters without separating from its eyes")
				x.switch_ant()
				t.check(x.run.caste == ("soldier" if k in ["atta_cephalotes","atta_sexdens","pheidole_biconstricta"] else "guard"), k + " defends the entrance")
				x.switch_ant()
				t.check(x.run.caste == ("reproductive" if k == "dinoponera_gigantea" else "queen"), k + " has the correct reproductive")
				x.switch_ant()
				x.nest_action()
				t.check(not x.underground() and at.distance_to(g.player.pos) < 0.005, k + " emerges on the same path")
				t.check(x._feelers._layer == 1 and not x.body.model.visible, k + " restores the surface view")
				var eye := g.player.camera.position
				var visible := true
				for i in range(1,16):
					var ray := (at + Vector3.UP * 0.012).lerp(eye, i / 16.0)
					if ray.y <= g.world.ground(ray): visible = false
				t.check(visible, k + " is visible above the soil on exit")
			x.step(0.04, Vector2(0,1), 0, false)
			t.check(x.body.model.get_child_count() > 0 and g.player.camera.position.is_finite() and g.player.pos.is_finite(), k + " has a model and camera")
			t.check(x.run.kind == k and x.run.goal > 0 and x.run.TITLES.has(x.run.task), k + " has a playable task")
			t.check(g.player.pos.distance_to(at) > 0.0001, k + " moves with directional input")
			if x.run.style == "colony":
				var grounded := true
				for j in 12:
					x._move(0.035, Vector2.DOWN, 0, false)
					x._pose(0.035, x._stride())
					var head := x.p.camera.position
					var altitude := (head.y - g.world.ground(head)) / x.body.eyes().y
					if x.lift > 0.0 or not (altitude > 0.78 and altitude < 1.22): grounded = false
				t.check(grounded, k + " keeps its feet on the trail without phantom jumps")
			if k == Roles.ALL.frog.kind:
				x.attack()
				x.step(0.1,Vector2.ZERO,0,false)
				t.check(x.p._lick.visible and x.p.tongue.long > 0.0, "a dart frog visibly flicks its tongue in the expedition")
				for i in 5: x.step(0.1,Vector2.ZERO,0,false)
				t.check(not x.p._lick.visible and x.p.tongue.is_empty(), "the dart frog's tongue returns")
			elif Roles.ALL.has(x.run.group) and Roles.ALL[x.run.group].kind == k:
				t.check(x._muzzle != null and x._muzzle._body == x.body.beast, k + " uses its own jaws")
			else:
				t.check(x._muzzle == null, k + " never inherits a different animal's jaws")
			x.special()
			t.check(x.run.cd > 0, k + " can defend or reproduce")
			if x.run.style == "drift":
				x.run.cd = 0.0
				x.special()
				t.check(x.body.offspring.size() == 1 and x.body.offspring.front().visible, "turning or waiting cannot complete division")
				x.feed()
				var before: float = g.eco().pools.riverbed
				x.run.wait = 0.0
				x.feed()
				t.check(x.run.wait == 0.0 and g.eco().pools.riverbed == before, "swim to fresh nutrients")
				for i in 12: x.step(0.10,Vector2(0,1),0,false)
				x.special()
				x.feed()
				t.check(x.body.offspring.size() == 2 and x.run.wait > 0.0, k + " swims, divides and feeds again")
			tested[k] = true
			var old := x.body
			x.release()
			old.free()
	t.check(reserves.atta_cephalotes != reserves.atta_sexdens, "even the two leafcutters have distinct reserves")
	t.check(reserves.ara_macao > reserves.caiman_crocodilus, "sustained flight and ambush have different reserves")
	t.check(tested.size() == 302, "all expedition bodies were exercised")
	t.check(s.save() and SaveFile.read(SAVE).data.progress.role == "frog", "saving while away saves the story")
	s.home()
	t.check(g.player.id == original and is_equal_approx(g.player.animal().health, 0.48) and not g.using_field_body, "return to same animal and health")
	g.free()
	SaveFile.remove(CFG)
	SaveFile.remove(SAVE)
