extends RefCounted
## A species can be selected without a story sighting, even with the other language in use.
const Menu := preload("res://ui/expedition_menu.gd")

func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var menu := Menu.new()
	var events := []
	menu.selected.connect(func(kind: String) -> void: events.append(kind))
	menu.closed.connect(func() -> void: events.append("closed"))
	Say.speak("en")
	menu.setup(web, null)
	menu.open()
	t.check(menu._ids.size() == 302 and not menu._chips.has("plant"), "the catalogue only offers mobile species")
	for id: String in web.kinds:
		var group: String = web.kinds[id].group
		t.check((id in menu._ids) == (web.species[group].group != "plant" and group != "fungi"), "playable filter: " + id)
	for old: String in ["victoria_amazonica","spirogyra","trametes_versicolor"]:
		menu.open(old)
		t.check(menu._chosen != old and not menu._index.has(old), "no stale selection for " + old)
		menu._search.text = web.kinds[old].sci
		menu._search.text_changed.emit(menu._search.text)
		t.check(menu._ids.is_empty() and menu._play.disabled, "search cannot expose " + old)
	menu.open()
	var rows := {}
	for key: String in menu._chips:
		if key == "": continue
		menu._chips[key].pressed.emit()
		t.check(not menu._ids.is_empty() and menu._ids.all(func(id: String) -> bool: return web.species[web.kinds[id].group].group == key), key + " selects only this group")
		for id: String in menu._ids: rows[id] = true
	t.check(rows.size() == 302, "all species are in the category filters")
	menu._reset.pressed.emit()
	for lang: String in ["en", "ko"]:
		Say.speak(lang)
		menu.open("polynucleobacter")
		menu._search.text = "물속 미생물"
		menu._search.text_changed.emit(menu._search.text)
		t.check(menu._ids.size() == 5 and menu._type.text == "Water microbes", "only swimming microbes remain in this category")
		menu.open("atta_cephalotes")
		t.check(menu._chosen == "atta_cephalotes" and not menu._play.disabled, "opening the menu restores the previous species")
		for query: String in ["잎꾼개미", "  aTtA CEPHALOTES ", "leafcutter ant"]:
			menu._search.text = query
			menu._search.text_changed.emit(query)
			t.check("atta_cephalotes" in menu._ids, "%s accepts %s" % [lang, query])
		menu._chips["bird"].pressed.emit()
		t.check(menu._ids.is_empty() and menu._chosen == "" and menu._play.disabled, "an empty result has no stale play action")
		menu._reset.pressed.emit()
		t.check(menu._ids.size() == 302 and menu._search.text == "" and menu._group == "", "reset clears search and group")
		var missing := []
		for id: String in menu._ids:
			menu._choose(id)
			if menu._name.text.is_empty() or menu._where.text.is_empty() or menu._food.text.is_empty() or menu._fact.text.is_empty(): missing.append(id)
		t.check(missing.is_empty(), "%s describes food and habitat for all 302 species" % lang)
	menu._list.item_selected.emit(menu._ids.find("ara_macao"))
	menu._play.pressed.emit()
	menu._list.item_activated.emit(menu._ids.find("atta_cephalotes"))
	menu._random.pressed.emit()
	menu._back.pressed.emit()
	t.check(events == ["ara_macao", "atta_cephalotes", "", "closed"], "only explicit Play, activation, random and back dispatch events")
	menu.free()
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
