extends RefCounted
## The food web you can move around in, and the field guide.
var g: Game

func run(t) -> void:
	g = Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	_web(t)
	_notes(t)
	_guide(t)
	g.free()

func _click(v: Control, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		v._gui_input(e)

func _move(v: Control, at: Vector2, by := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = by
	v._gui_input(e)

func _web(t) -> void:
	var v := WebView.new()
	t.root.add_child(v)
	var clock := Time.get_ticks_msec()
	v.setup(g.web, g.eco(), "ocelot")
	t.check(Time.get_ticks_msec() - clock < 250, "the food web opens without a wait (%d ms)" % (Time.get_ticks_msec() - clock))
	v.set_anchors_preset(Control.PRESET_TOP_LEFT)
	v.size = Vector2(1280, 720)
	v.journal = {"panthera_onca": {"eaten": 0}}
	v.visible = true
	t.check(v._pos.size() == 86, "all 86 groups have a place")
	# zoom keeps what is under the pointer
	var p := v._at("deer")
	v.zoom_at(p, 2.0)
	t.check(v.zoom > 1.9 and v._at("deer").distance_to(p) < 1.0, "the wheel zooms to where you point")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(400, 300)
	v._gui_input(e)
	_move(v, Vector2(440, 320), Vector2(40, 20))
	var after := v._at("deer") - p
	t.check(after.distance_to(Vector2(40, 20)) < 1.0, "you can pull the web around %s" % after)
	t.check(v.selected == "ocelot", "pulling it chooses nothing")
	e.pressed = false
	v._gui_input(e)
	for i in 50: v.zoom_at(Vector2(500, 300), 1.15)
	t.check(v.zoom <= 5.0, "zoom has an end")
	v.pan = Vector2(1e6, 0)
	v._keep()
	t.check(absf(v.pan.x) < 5000.0, "the web cannot be lost")
	v.reset()
	t.check(v.zoom == 1.0 and v.pan == Vector2.ZERO and v.selected == "ocelot", "Reset view brings everything back")
	# in a small window nothing touches, nothing is cut off and nothing hides under the buttons
	for s: Vector2 in [Vector2(1067, 667), Vector2(1280, 720), Vector2(1600, 900)]:
		v.size = s
		for i in 2: v._legend()
		v._spread()
		var touch := 0
		var out := 0
		for a: String in v._fit:
			var q := v._at(a, v._fit)
			if q.y - v._radius(a) < 112.0 or q.x < 10.0 or q.x > s.x - v.side_w() - 20.0: out += 1
			for b: String in v._fit: if a < b and q.distance_to(v._at(b, v._fit)) < 20.0 * v._roomy(): touch += 1
		t.check(touch == 0 and out == 0 and v._marks.size() == WebView.NAMES.size(), "the web fits a window of %s (%d dots touch, %d outside, %d colours explained)" % [s, touch, out, v._marks.size()])
	v.size = Vector2(1280, 720)
	v._spread()
	for i in 60: v._process(0.03)
	# choosing
	_move(v, v._at("deer"))
	_click(v, v._at("deer"))
	t.check(v.selected == "deer", "a click chooses (%s)" % v.selected)
	var ties: Dictionary = v.ties("deer")
	t.check(ties.get("jaguar", "") == "hunter" and ties.values().has("food"), "its food and its hunters are told apart")
	# search
	t.check(v.find("jaguar").any(func(r: Array) -> bool: return r[0] == "jaguar"), "search finds a group")
	t.check(v.find("leopardus").any(func(r: Array) -> bool: return r[0] == "ocelot"), "and a scientific name")
	t.check(v.find("zzzz").is_empty() and v.find("").is_empty(), "and says when there is nothing")
	# close-up
	for who: String in g.web.species:
		var near: Dictionary = v.near_places(who)
		var bad := 0
		for a: String in near:
			if near[a].x < 0.0 or near[a].x > 1.0 or near[a].y < 0.0 or near[a].y > 1.03: bad += 1
			for b: String in near: if a < b and near[a].distance_to(near[b]) < 0.03: bad += 1
		if bad > 0 or near.size() != v.ties(who).size() + 1: t.check(false, "close-up of %s: %d dots out of place, %d of %d shown" % [who, bad, near.size(), v.ties(who).size() + 1])
	v.set_close(true)
	for i in 60: v._process(0.03)
	t.check(v._seen_part["jaguar"] == 1.0 and v._seen_part["piranha"] == 0.0, "a close-up shows only what is tied to it")
	v.set_close(false)
	v.switched_off["bird"] = true
	for i in 60: v._process(0.03)
	t.check(v._seen_part["macaw"] == 0.0 and v._seen_part["deer"] == 1.0, "a kind of life can be hidden")
	v.reset()
	t.check(v.met("jaguar")[0] == 1 and v.met("deer")[0] == 0, "it knows which species you have met")
	v.free()

func _notes(t) -> void:
	g.journal = {}
	g.meet("panthera_onca")
	g.meet("panthera_onca")
	g.meet("cuniculus_paca" if g.web.kinds.has("cuniculus_paca") else "sylvilagus_brasiliensis", true)
	t.check(g.journal["panthera_onca"].get("seen", 0) == 2 and g.journal["panthera_onca"].eaten == 0, "the guide counts how often you met it")

func _guide(t) -> void:
	var v: Control = load("res://ui/guide.gd").new()
	t.root.add_child(v)
	v.setup(g.web)
	g.journal = {"panthera_onca": {"eaten": 0, "seen": 3}, "sylvilagus_brasiliensis": {"eaten": 5, "seen": 2}, "euterpe_precatoria": {"eaten": 1, "seen": 1}}
	v.open(g.journal)
	t.check(v.rows().size() == 411, "every species has a line, met or not (%d)" % v.rows().size())
	t.check(v.progress_text().contains("3 of 411"), "it tells how far you are: %s" % v.progress_text())
	v.group = "mammal"
	t.check(v.rows().size() < 200 and v.rows().all(func(k: Dictionary) -> bool: return g.web.species[k.group].group == "mammal"), "you can look at mammals only")
	v.group = ""
	v.only = "met"
	t.check(v.rows().size() == 3, "or at what you met")
	v.only = "eaten"
	t.check(v.rows().size() == 2, "or at what you ate")
	v.sort = "eaten"
	t.check(v.rows()[0].id == "sylvilagus_brasiliensis", "the most eaten first")
	v.only = "all"
	v.sort = "name"
	v.query = "onca"
	t.check(v.rows().any(func(k: Dictionary) -> bool: return k.id == "panthera_onca"), "search finds a scientific name you know")
	v.query = "harpia"
	t.check(v.rows().is_empty(), "but does not give away a species you have not met")
	v.query = ""
	v.choose("panthera_onca")
	var words: String = v.text_of("panthera_onca")
	t.check(words.contains("Panthera onca") and words.contains("3") and words.contains("Hunts") or words.contains("Eats"), "a page tells its name, how often you met it and what it eats")
	var secret: String = v.text_of("harpia_harpyja")
	t.check(not secret.contains("Harpia") and secret != "", "an unmet species stays a secret, with a hint")
	v.free()
