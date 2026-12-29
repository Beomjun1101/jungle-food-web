extends RefCounted
## Every word of the game in Korean, with letters to write it and the right endings.

func run(t) -> void:
	Say.speak("en")
	t.check(Say.t("Paused") == "Paused", "in English nothing is changed")
	Say.speak("ko")
	Say.missing.clear()
	_data(t)
	_code(t)
	_joins(t)
	_letters(t)
	_buttons(t)
	Say.speak("en")
	t.check(Say.t("Paused") == "Paused", "and back again")

func _data(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var none := []
	for k: Dictionary in web.kinds.values():
		for s: String in [k.name, k.difference]: if not Say._done(Say.t(s)): none.append(s)
		if Say.t(k.difference + ".") != Say.t(k.difference) + "." and not k.difference.ends_with("."): none.append(k.difference + ".")
	for id: String in web.species:
		for s: String in [web.species[id].name, web.species[id].fact, WebView.MANY.get(id, web.species[id].name)]: if not Say._done(Say.t(s)): none.append(s)
		for l: Dictionary in web.eats(id): if l.note != "" and not Say._done(Say.t(l.note)): none.append(l.note)
	t.check(none.is_empty(), "every animal, plant and fact is told in Korean %s" % [none.slice(0, 6)])
	var names := {}
	for k: Dictionary in web.kinds.values(): names[Say.t(k.name)] = true
	t.check(names.size() > web.kinds.size() - 4, "and different kinds keep different names: %d of %d" % [names.size(), web.kinds.size()])
	for r: String in Roles.ALL:
		var d: Dictionary = Roles.ALL[r]
		var all: Array = [d.name, d.text] + d.skill + d.strike + d.leap + d.sense
		t.check(all.all(func(s: String) -> bool: return Say._done(Say.t(s))), "the %s is told in Korean" % r)

## Every sentence written in the rules and screens.
func _code(t) -> void:
	var files: Array = ["main.gd", "game.gd"]
	for d: String in ["ui", "actors", "sim"]:
		for n: String in DirAccess.get_files_at("res://" + d): if n.ends_with(".gd") and n not in ["say.gd", "probe.gd", "speed_check.gd"]: files.append(d + "/" + n)
	var words := RegEx.create_from_string("\"([A-Z][a-z]+(?: [^\"\\\\/{}<>\\[\\]=;]+)[.!?a-z ])\"")
	var hole := RegEx.create_from_string("%(?:\\.\\d)?([sdf])")
	var none := []
	for n: String in files:
		for line: String in FileAccess.get_file_as_string("res://" + n).split("\n"):
			if line.strip_edges().begins_with("#") or "push_" in line or ".replace(" in line or "for cut" in line: continue
			for m: RegExMatch in words.search_all(line):
				var s := m.get_string(1)
				if s.ends_with(" "): continue          # half a sentence, joined with the rest
				for h: RegExMatch in hole.search_all(s): s = s.replace(h.get_string(), "Ocelot" if h.get_string(1) == "s" else "3")
				s = s.replace("%%", "%")
				if not Say._done(Say.t(s)): none.append("%s: %s" % [n, s])
	t.check(none.is_empty(), "every sentence in the game has Korean:\n  " + "\n  ".join(none))

func _joins(t) -> void:
	for a: Array in [["A jaguar attacks you! Get away!", "재규어가 공격합니다! 달아나세요!"], ["The tayra is still fighting.", "타이라가 아직 버팁니다."], ["You kick the ocelot. It lets go.", "오셀롯을 걷어찼습니다. 당신을 놓습니다."],
			["You are born: poison dart frog.", "독화살개구리로 태어났습니다."], ["Continue as an ocelot", "오셀롯으로 계속하기"], ["You were killed by an owl.", ""], ["Hunt 4 different species: 2 of 4", "서로 다른 4종 사냥하기: 2/4"],
			["1 day and 3 hours", "1일 3시간"], ["Medium: 55 frames per second, slowest 40", "보통: 초당 55장, 가장 느릴 때 40장"], ["Hold one stretch of water for 8 hours: 3 of 8 h", "한 물가를 8시간 차지하기: 3/8 시간"], ["Ocelot, 40% left", "오셀롯, 40% 남음"], ["Watch for owls, boas and toads.", "조심하세요: 올빼미, 보아, 두꺼비."],
			["[b]Growth 30%[/b]\n[color=#fff]Paused[/color]", "[b]성장 30%[/b]\n[color=#fff]일시정지[/color]"]]:
		if a[1] != "": t.check(Say.t(a[0]) == a[1], "%s -> %s" % [a[0], Say.t(a[0])])

func _letters(t) -> void:
	var f: Font = load(Hud.FONT)
	var none := {}
	for s: String in Say._words.values(): for c: String in s: if c.unicode_at(0) > 32 and not f.has_char(c.unicode_at(0)) and not f.fallbacks.any(func(x: Font) -> bool: return x.has_char(c.unicode_at(0))): none[c] = s
	t.check(none.is_empty(), "each Korean letter has a shape %s" % none)

func _buttons(t) -> void:
	SaveFile.remove("user://tongue_test.cfg")
	var s := Settings.new("user://tongue_test.cfg")
	t.check(s.language == "", "at first the game speaks what the computer speaks")
	s.language = "ko"
	s.save()
	t.check(Settings.new("user://tongue_test.cfg").language == "ko", "the language you chose is kept")
	SaveFile.remove("user://tongue_test.cfg")
	var v := WebView.new()
	var web := FoodWeb.load_file("res://data/food_web.json")
	v.setup(web, Ecosystem.new(web, 3), "frog")
	t.check(v.find("재규어").any(func(o: Array) -> bool: return o[0] == "jaguar"), "the search knows Korean names")
	t.check(v.find("jaguar").any(func(o: Array) -> bool: return o[0] == "jaguar"), "and English ones")
	v.free()
