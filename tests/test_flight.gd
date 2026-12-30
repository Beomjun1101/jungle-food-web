extends RefCounted
## Flight controls and feeding trips use the same trees as the rendered forest.
const Expedition := preload("res://actors/expedition.gd")
const Feeding := preload("res://actors/bird_foraging.gd")

func run(t) -> void:
	var g := Game.new()
	t.root.add_child(g)
	g.setup(7, 0, 519)
	g.progress = g.practise("frog")
	g.begin()
	g.wildlife.leave_all()
	g.wildlife.limit = 0
	var x := Expedition.new()
	g.add_child(x)
	x.setup(g)
	var base := g.player.pos
	x._prepare("ara_macao")
	x.start()
	var f := x._flight
	var p := g.player
	var start := p.pos
	if x._site != null:
		var side: Vector3 = x._site.shell.basis.z.normalized()
		t.check(p.aim().dot(side) > 0.8 and (p.camera.position - p.pos).dot(side) > 0, "a cavity nester looks out over the rim")
		p.yaw += PI
		x._pose(0.0,0.0)
		t.check((p.camera.position - p.pos).dot(side) >= -0.001, "looking into the hollow keeps the head outside the trunk")
		p.yaw -= PI
	for i in 20: x._move(0.04,Vector2(0,1),1.0,false)
	t.check(p.pos.y > start.y + 1.0 and not x._placed, "a macaw takes off and gains height")
	for i in 4: x._move(0.04,Vector2(1,0),0.0,false)
	t.check(absf(f.bank) > 0.12 and absf(f.bank) < 0.8, "a turn banks the bird without flipping it")
	for i in 14: x._move(0.04,Vector2.ZERO,0.0,false)
	t.check(f.glide > 0.9 and p.vel.y < 0.0, "a macaw glides and loses height on release")
	if x._site != null:
		p.pos = x._site.rim() + Vector3.UP * 0.45
		for i in 30: x._move(0.04,Vector2.ZERO,-1.0,false)
		t.check(x._placed and f.at_nest and p.pos.distance_to(x._site.rim()) < 0.001, "a macaw lands back on its own rim")
	x.release()
	p.pos = base
	x._prepare("thalurania_furcata")
	x.start()
	x._placed = false
	f.at_nest = false
	x.lift = 3.0
	p.pos = base + Vector3.UP * 3.0
	start = p.pos
	for i in 12: x._move(0.04,Vector2.ZERO,0.0,false)
	t.check(p.pos.distance_to(start) < 0.01 and f.glide == 0.0, "a hummingbird can hold position with powered strokes")
	x.release()
	p.pos = base
	x._prepare("myrmothera_campanisona")
	x.start()
	if x._site != null:
		g.world.nests.advance(float(12 - x._site.offset) * 24.0)
		var energy := x.run.energy
		x.feed()
		t.check(x.run.energy == energy, "a bird cannot feed chicks without first finding food")
		f.provision = true
		x.feed()
		t.check(x.run.energy < energy and not f.provision, "one feeding uses up the carried meal")
	x.release()
	var w := g.wildlife
	var e := g.eco()
	var a := e.add_animal("curassow")
	a.kind = "mitu_tuberosum"
	a.energy = 0.45
	e.hold(a.id)
	var n := Wildlife.Actor.new()
	w.enter(n, e, a, base + Vector3.UP * 3.0, Wildlife.Life.PERCH)
	var destination := Feeding.choose(g.world, n)
	t.check(destination != Vector3.INF and n.deed == "forage", "a hungry curassow heads for the litter")
	if destination != Vector3.INF:
		var before: float = e.pools[n.crop]
		var food := n.crop
		w._set_off(n,destination,"forage")
		for i in 130:
			w._in_trees(n,0.04)
			if n.goal == Vector3.INF: break
		t.check(e.pools[food] < before and n.feeding > 0.0, "a bird takes a real meal only at touchdown")
		for i in 60:
			if n.goal != Vector3.INF: break
			n.feeding -= 0.04
			w._in_trees(n,0.04)
		t.check(n.goal.distance_to(base + Vector3.UP * 3.0) < 0.01, "after feeding the bird returns to cover")
	w.leave_all()
	g.free()
