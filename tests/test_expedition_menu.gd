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
	t.check(menu._ids.size() == 411 and web.kinds.keys().all(func(id: String) -> bool: return id in menu._ids), "the catalogue starts with every species")
	var rows := {}
	for key: String in menu._chips:
		if key == "": continue
		menu._chips[key].pressed.emit()
		t.check(not menu._ids.is_empty() and menu._ids.all(func(id: String) -> bool: return web.species[web.kinds[id].group].group == key), key + " selects only this group")
		for id: String in menu._ids: rows[id] = true
	t.check(rows.size() == 411, "all species are in the category filters")
	menu._reset.pressed.emit()
	for lang: String in ["en", "ko"]:
		Say.speak(lang)
		menu.open("atta_cephalotes")
		t.check(menu._chosen == "atta_cephalotes" and not menu._play.disabled, "opening the menu restores the previous species")
		for query: String in ["잎꾼개미", "  aTtA CEPHALOTES ", "leafcutter ant"]:
			menu._search.text = query
			menu._search.text_changed.emit(query)
			t.check("atta_cephalotes" in menu._ids, "%s accepts %s" % [lang, query])
		menu._chips["bird"].pressed.emit()
		t.check(menu._ids.is_empty() and menu._chosen == "" and menu._play.disabled, "an empty result has no stale play action")
		menu._reset.pressed.emit()
		t.check(menu._ids.size() == 411 and menu._search.text == "" and menu._group == "", "reset clears search and group")
		var missing := []
		for id: String in menu._ids:
			menu._choose(id)
			if menu._name.text.is_empty() or menu._where.text.is_empty() or menu._food.text.is_empty() or menu._fact.text.is_empty(): missing.append(id)
		t.check(missing.is_empty(), "%s describes food and habitat for all 411 species" % lang)
	menu._list.item_selected.emit(menu._ids.find("ara_macao"))
	menu._play.pressed.emit()
	menu._list.item_activated.emit(menu._ids.find("atta_cephalotes"))
	menu._random.pressed.emit()
	menu._back.pressed.emit()
	t.check(events == ["ara_macao", "atta_cephalotes", "", "closed"], "only explicit Play, activation, random and back dispatch events")
	menu.free()
	Say.speak("en")
