extends RefCounted
## Every species must be reachable through a weighted draw at its own stage.
const Expedition := preload("res://sim/expedition.gd")

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var life := Expedition.new(web, 123)
	var replay := RandomNumberGenerator.new()
	replay.seed = 123
	var reached := {}
	for stage in range(1, Roles.MAX_RANK + 1):
		var pool: Array = life.draws[stage - 1]
		var odds := PackedFloat32Array()
		for id: String in pool:
			odds.append(life.weight(web.kinds[id]))
		t.check(odds == life.weights[stage - 1] and odds.count(odds[0]) < odds.size(), "distinct species odds for stage %d" % stage)
		var matched := true
		for i in 10000:
			var id := life.draw(stage)
			if id != pool[replay.rand_weighted(odds)]: matched = false
			reached[id] = stage
		t.check(matched, "weighted birth sequence at stage %d" % stage)
	t.check(reached.size() == 302, "all playable species occur in a seeded sequence of draws")
	for id: String in web.kinds:
		var group: String = web.kinds[id].group
		var eligible: bool = web.species[group].group != "plant" and group != "fungi"
		t.check(reached.get(id, 0) == (life.ranks[group] if eligible else 0), "draw eligibility and rank for " + id)
	for stage in range(1, Roles.MAX_RANK + 1):
		var kind: String = life.draw(stage)
		life.start(kind, "", "")
		t.check(life.next_stage() == 0, "no redraw before finishing the task")
		life.score = life.goal
		t.check(life.next_stage() == stage % Roles.MAX_RANK + 1, "advance once or restart after the final stage")
		life.health = 0
		t.check(life.next_stage() == 1, "death returns to the first stage even if the goal was just met")
	_hud(t, web)

func _hud(t, web: FoodWeb) -> void:
	var hud := preload("res://ui/expedition_hud.gd").new()
	var life := preload("res://sim/expedition.gd").new(web, 2)
	hud.setup(load(Hud.FONT))
	Say.speak("ko")
	var missing := []
	for id: String in web.kinds:
		if not life.playable(web, id): continue
		var tiny := TinyShapes.has(id)
		life.start(id, TinyShapes.place_of(id) if tiny else "", TinyShapes.KINDS[id][0] if tiny else "")
		hud.refresh(life, INF, "", true)
		if not Say._done(hud._title) or not Say._done(hud._goal) or not hud._tips.all(func(tip: Array) -> bool: return Say._done(tip[1])):
			missing.append(id)
	t.check(missing.is_empty(), "every expedition has Korean instructions and a goal: %s" % [missing])
	life.start("atta_cephalotes", "soil", "ant")
	life.carrying = true
	hud.refresh(life, PI / 2, "", true)
	t.check(hud._tips.any(func(tip: Array) -> bool: return tip[0] == "E" and tip[1] == Say.t("Deliver")), "carrying an ant's meal changes the E hint")
	life.start("gyretes", "top", "whirligig")
	for roll in 30:
		life.start("gyretes","top","whirligig")
		t.check(life.task != "dive", "surface insects only draw achievable goals")
		if life.task == "skim": break
	t.check(life.task == "skim", "surface insects can draw a skimming mission")
	hud.refresh(life, INF, "", true)
	t.check(hud._goal == Say.t("Skim the surface") and not hud._tips.any(func(tip: Array) -> bool: return tip[1] == Say.t("Descend")), "a surface swimmer is never asked to dive")
	hud.free()
	Say.speak("en")
