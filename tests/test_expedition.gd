extends RefCounted
## Exercise all models in a loaded habitat. Reuse two spawn points to keep
## a pass over 411 players independent of chunk generation time.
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
	t.check(chosen.size() == 411, "every species has a chance")
	s.practise(x.choose("atta_cephalotes"))
	x.start()
	t.check(s.save() and SaveFile.read(SAVE).data.is_empty(), "a new player cannot save the title animal")
	x.release()
	s.home()
	s.live_as("frog")
	var original := g.player.id
	g.player.animal().health = 0.48
	var tested := {}
	for water in [false,true]:
		s.practise("piranha" if water else "frog")
		var spawn := g.player.pos
		for k: String in g.web.kinds:
			x.choose(k)
			if x.run.aquatic() != water: continue
			g.player.pos = spawn
			g.player.pitch = -0.45
			g.player.yaw = 0.0
			x.start()
			var at := g.player.pos
			var tip := x.shoot
			x.step(0.04, Vector2(0,1), 0, false)
			t.check(x.body.model.get_child_count() > 0 and g.player.camera.position.is_finite() and g.player.pos.is_finite(), k + " has a model and camera")
			t.check(x.run.kind == k and x.run.goal > 0 and x.run.TITLES.has(x.run.task), k + " has a playable task")
			if x.run.root():
				t.check(x.shoot != tip and g.player.pos.distance_to(at) < 0.02, "growth aim for " + k)
				x.attack()
				t.check(x.run.growth > 0.3, k + " grows")
			else:
				t.check(g.player.pos != at, k + " moves")
				x.special()
				t.check(x.run.cd > 0, k + " can defend or reproduce")
			tested[k] = true
			var old := x.body
			x.release()
			old.free()
	t.check(tested.size() == 411, "all expedition bodies were exercised")
	t.check(s.save() and SaveFile.read(SAVE).data.progress.role == "frog", "saving while away saves the story")
	s.home()
	t.check(g.player.id == original and is_equal_approx(g.player.animal().health, 0.48) and not g.exploring, "return to same animal and health")
	g.free()
	SaveFile.remove(CFG)
	SaveFile.remove(SAVE)
