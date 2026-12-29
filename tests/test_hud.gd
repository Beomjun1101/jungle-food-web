extends RefCounted
## What the screen tells you: warnings, skills, hits, and signs that every computer can draw.
var g: Game

func _start(t, role: String) -> Player:
	if g != null: g.free()
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	g.progress = g.practise(role)
	g.begin()
	g.wildlife.leave_all()
	return g.player

func _ids() -> Array: return Hud.effects(g).map(func(e: Dictionary) -> String: return e.id)

func run(t) -> void:
	_letters(t)
	_warnings(t)
	_skills(t)
	_marks(t)
	g.free()

func _letters(t) -> void:
	var f: Font = load(Hud.FONT)
	t.check(f != null, "the game brings its own letters")
	if f == null: return
	var missing := {}
	var files: Array = ["main.gd", "game.gd"]
	for d: String in ["ui", "actors", "sim"]:
		for n: String in DirAccess.get_files_at("res://" + d): if n.ends_with(".gd") and n != "say.gd": files.append(d + "/" + n)
	for n: String in files:
		for line: String in FileAccess.get_file_as_string("res://" + n).split("\n"):
			if line.strip_edges().begins_with("#"): continue
			for c: String in line.c_unescape(): if c.unicode_at(0) > 32 and not f.has_char(c.unicode_at(0)): missing[c] = n
	for k: Dictionary in FoodWeb.load_file("res://data/food_web.json").kinds.values():
		for c: String in str(k.name) + str(k.sci) + str(k.difference): if c.unicode_at(0) > 32 and not f.has_char(c.unicode_at(0)): missing[c] = k.id
	t.check(missing.is_empty(), "and has a shape for each letter it writes %s" % missing)

func _warnings(t) -> void:
	var p := _start(t, "ocelot")
	p.animal().energy = 0.8; p.water = 0.8
	t.check(_ids().is_empty(), "a healthy animal is told nothing %s" % [_ids()])
	p.poison = 0.2
	p.bleeding = 0.1
	p.animal().energy = 0.05
	p.water = 0.2
	p.stamina.value = 0.05
	var all := Hud.effects(g)
	t.check(["poison", "bleeding", "hunger", "thirst", "tired"].all(func(x: String) -> bool: return x in _ids()), "poison, wounds, hunger, thirst and tiredness are shown %s" % [_ids()])
	t.check(all.all(func(e: Dictionary) -> bool: return Icons.SHAPES.has(e.icon) and e.text != ""), "each with a sign and a word, not only a colour")
	var calm := false
	var sorted := true
	for e: Dictionary in all:
		if not e.urgent: calm = true
		elif calm: sorted = false
	t.check(sorted, "what can kill you now comes first")
	p.animal().health = 0.2
	t.check(Hud.effects(g)[0].id == "health" and Hud.effects(g)[0].urgent, "bad wounds come before everything")
	p = _start(t, "tapeti")
	p.crouched = 1.0
	p._still = 9.0
	p.frozen = true
	t.check("hidden" in _ids(), "a frozen rabbit is told that it is hidden")
	p.frozen = false
	p._still = 0.5
	t.check("still" in _ids(), "and before that, that it must keep still")
	p = _start(t, "piranha")
	p.frenzy = 4.0
	var f: Array = Hud.effects(g).filter(func(e: Dictionary) -> bool: return e.id == "frenzy")
	t.check(f.size() == 1 and f[0].part > 0.2 and f[0].part < 1.0, "a frenzy shows how long it lasts")

func _skills(t) -> void:
	var p := _start(t, "jaguar")
	var s := Hud.skill(g)
	t.check(s.ready == 1.0 and s.key == "Q" and Icons.SHAPES.has(s.icon), "one skill, on Q, and ready")
	p.stamina.value = 1.0
	p.special()
	t.check(Hud.skill(g).ready < 0.05, "after a roar it is empty")
	var before: float = Hud.skill(g).ready
	for i in 100: g.step(0.05)
	t.check(Hud.skill(g).ready > before + 0.1, "and fills again")
	p.stamina.value = 1.0
	p = _start(t, "frog")
	p.special()
	t.check(Hud.skill(g).on and "slick" in _ids(), "poison on your skin is shown while it lasts")
	for r: String in Roles.ALL: t.check(Hud.SKILLS.has(r) and Roles.ALL[r].skill.size() == 2 and not Roles.ALL[r].has("skill2"), r + " has exactly one skill")

func _marks(t) -> void:
	var p := _start(t, "jaguar")
	var h := Hud.new()
	h.setup(g, load(Hud.FONT))
	p.struck.emit("miss", null)
	t.check(h.mark == "miss", "a miss is marked")
	p.struck.emit("hit", null)
	t.check(h.mark == "hit", "a hit looks different")
	p.struck.emit("kill", null)
	t.check(h.mark == "kill", "and a kill too")
	p.stamina.value = 1.0
	p.special()
	p.special()
	t.check(h.shake > 0.0, "a Q that comes too soon shakes the sign of that skill")
	h.free()
