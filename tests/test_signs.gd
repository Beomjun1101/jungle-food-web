extends RefCounted
## You are warned of what comes near: in words, by a sign on the side it comes from, and by sound.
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

func _put(species: String, way: Vector3) -> Wildlife.Actor:
	var a := g.eco().add_animal(species)
	a.age = g.web.species[species].lifespan_days * 0.4
	var n := Wildlife.Actor.new()
	g.eco().hold(a.id)
	g.wildlife.enter(n, g.eco(), a, g.player.pos + way, Wildlife.Life.GROUND)
	n.pos = g.player.pos + way
	n.asleep = false
	n.hunting = false
	n.other = null
	return n

func _look() -> Array:
	g.dangers._watch()
	return g.dangers.around

func run(t) -> void:
	_grades(t)
	_harmless(t)
	_side(t)
	_heard(t)
	g.free()

func _grades(t) -> void:
	_start(t, "tapeti")
	var n := _put("ocelot", Vector3(9, 0, 0))
	_look()
	t.check(_look().is_empty(), "a cat that stands still at some distance is no alarm %s" % [g.dangers.around])
	for i in 8:
		n.pos.x -= 0.25
		_look()
	t.check(g.dangers.around.size() == 1 and g.dangers.around[0].level == Dangers.NEAR, "a cat that comes closer is a warning %s" % [g.dangers.around])
	n.hunting = true
	n.other = "player"
	n.brain.state = AnimalBrain.STALK
	t.check(_look()[0].level == Dangers.STALKS, "one that stalks you is a graver one")
	n.brain.state = AnimalBrain.CHARGE
	t.check(_look()[0].level == Dangers.ATTACKS, "and the gravest is the attack")
	_put("jaguar", Vector3(0, 0, 3))
	_look()
	t.check(_look()[0].id == n.id, "the attacker comes first, also when another is nearer")
	Say.speak("ko")
	for d: Dictionary in g.dangers.around: t.check(Say.t(d.words) != d.words, "it is said in Korean too: %s" % Say.t(d.words))
	Say.speak("en")
	n.asleep = true
	n.hunting = false
	t.check(not _look().any(func(d: Dictionary) -> bool: return d.id == n.id), "a sleeping cat is no danger")
	g.dangers.clear()
	t.check(g.dangers.around.is_empty(), "a new life begins without old warnings")

func _harmless(t) -> void:
	_start(t, "jaguar")
	var n := _put("deer", Vector3(5, 0, 0))
	for i in 6:
		n.pos.x -= 0.3
		_look()
	t.check(g.dangers.around.is_empty(), "a deer does not frighten a jaguar")
	_put("viper", Vector3(1.6, 0, 0))
	t.check(_look().size() == 1 and "do not go closer" in _look()[0].words, "a viper at your feet does %s" % [g.dangers.around])

func _side(t) -> void:
	var p := _start(t, "tapeti")
	var h := Hud.new()
	h.game = g
	for yaw: float in [0.0, 1.2, -2.4]:
		p.yaw = yaw
		t.check(h._way(p.pos + p.fwd() * 5.0).dot(Vector2.UP) > 0.99, "what is ahead is shown above")
		t.check(h._way(p.pos - p.fwd() * 5.0).dot(Vector2.DOWN) > 0.99, "what is behind you below")
		t.check(h._way(p.pos + p.fwd().cross(Vector3.UP) * 5.0).dot(Vector2.RIGHT) > 0.99, "and what is right of you on the right")
	h.free()

func _heard(t) -> void:
	_start(t, "tapeti")
	var s := Soundscape.new()
	g.add_child(s)
	s.setup(g)
	var n := _put("puma", Vector3(6, 0, 0))
	n.hunting = true
	n.other = "player"
	n.brain.state = AnimalBrain.STALK
	_look()
	s._peril(g.dangers.around[0].level)
	t.check(s.heard == "danger", "danger is heard as well")
	var silent := []
	var lost := []
	for v: String in Soundscape.VOICES.values() + Soundscape.OWN.values(): if not ResourceLoader.exists("res://assets/sounds/%s.ogg" % v): silent.append(v)
	for f: Array in Soundscape.FAR: for v: String in f[2]: if not ResourceLoader.exists("res://assets/sounds/%s.ogg" % v): silent.append(v)
	for v: String in ["flap", "buzz", "rustle", "crack", "crash", "zap", "danger", "wind"]: if not ResourceLoader.exists("res://assets/sounds/%s.ogg" % v): silent.append(v)
	for k: String in Soundscape.OWN: if not g.web.kinds.has(k): lost.append(k)
	t.check(silent.is_empty(), "every voice has a sound %s" % [silent])
	t.check(lost.is_empty(), "and belongs to an animal of the game %s" % [lost])
	t.check(Soundscape.voice_of({"species": "antbird", "kind": "lipaugus_vociferans"}) == "piha", "a screaming piha screams like one")
	var had := {}
	for i in 60: had[s._take("macaw")] = true
	t.check(had.size() == 3, "a macaw has more than one call %s" % [had.keys()])
