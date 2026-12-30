extends RefCounted

const Expedition := preload("res://actors/expedition.gd")
const Life := preload("res://sim/expedition.gd")

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var life := Life.new(web, 11)
	for id: String in ["arapaima_gigas","inia_geoffrensis","electrophorus_voltai","trichechus_inunguis","pipa_pipa"]:
		life.start(id,"","")
		life.breathe(6.0,false,false)
		var slow: float = 1.0 - life.air
		life.breathe(6.0,false,true)
		t.check(slow > 0.0 and 1.0 - life.air > 2.0 * slow, id + " uses more air on a burst")
		life.breathe(2.0,true,false)
		t.check(life.air == 1.0, id + " recovers at the water line")
		life.breathe(65.0,false,false)
		t.check(life.air == 0.0 and life.health < 1.0, id + " needs air")
	life.start("pygocentrus_nattereri","","")
	life.breathe(100.0,false,true)
	t.check(life.air == 1.0 and life.health == 1.0, "ordinary fish stay submerged")
	for id: String in ["atta_cephalotes","theraphosa_blondi","dynastes_hercules","euglossa_imperialis","haemagogus_janthinomys"]:
		var tags: PackedVector2Array = TinyShapes.of(id,true).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var hinges := {}
		for pair in tags: hinges[roundi(pair.y)] = true
		t.check(hinges.has(0),id + " keeps its thorax rigid")
		if TinyShapes.place_of(id) == "air":
			t.check(hinges.has(3),id + " has articulated wings")
		else:
			t.check(hinges.has(-1) and hinges.has(1),id + " alternates feet")
	var g := Game.new()
	t.root.add_child(g)
	g.setup(7,0,519)
	g.progress = g.practise("piranha")
	g.begin()
	g.wildlife.limit = 0
	var x := Expedition.new()
	g.add_child(x)
	x.setup(g)
	x._prepare("arapaima_gigas")
	x.start()
	x.run.task = "dive"
	x.run.goal = 10.0
	for i in 15: x._move(0.05, Vector2.ZERO, 0.0, false)
	t.check(x.run.score == 0.0, "drifting downstream does not count as swimming")
	for i in 20: x._move(0.05, Vector2.ZERO, -1.0, true)
	t.check(x.run.score > 0.0 and x.p.pos.y > g.world.ground(x.p.pos), "a powered dive counts and stops above the river bed")
	x.run.air = 0.1
	for i in 150: x._move(0.05, Vector2.ZERO, 1.0, false)
	t.check(x.run.air == 1.0 and x.p.pos.y <= 0.0, "surfacing recovers breath without leaving the river")
	var submerged: float = x.run.score
	for i in 10: x._move(0.05, Vector2(0,1), 1.0, false)
	t.check(x.run.score == submerged, "a large swimmer breathing at the surface cannot score a dive")
	x.release()
	g.free()
